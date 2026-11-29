//! Inspired by eyd by misuzu (https://github.com/misuzu/eyd).
//!
//! Archive unkept paths from an offline filesystem tree using renames.
//!
//! Usage: `root-archive [--dry-run] ROOT KEEP...`. Pass keep paths as absolute
//! paths within the cleanup root. For example,
//! `root-archive --dry-run /sysroot /nix /etc/machine-id` protects
//! `/sysroot/nix` and `/sysroot/etc/machine-id`. The NixOS initrd supplies the
//! full keep list, including declared mountpoints.
//!
//! The program reads mount boundaries, plans every move, then renames entries
//! into a timestamped directory under `ROOT/oldroot`. Dry runs stop after
//! printing the plan. The tree is expected to stay idle throughout the sweep
//! because planning and renaming use paths that are resolved separately.

use std::collections::BTreeSet;
use std::env;
use std::ffi::{CString, OsStr};
use std::fs;
use std::io;
use std::mem::MaybeUninit;
use std::ops::Bound::{Excluded, Unbounded};
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::{DirBuilderExt, MetadataExt};
use std::path::{Component, Path, PathBuf};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

fn invalid(message: impl Into<String>) -> io::Error {
    io::Error::new(io::ErrorKind::InvalidInput, message.into())
}

/// Read mount targets in this process's mount namespace, including bind
/// mounts whose device number can match the cleanup root.
fn mountpoints() -> io::Result<BTreeSet<PathBuf>> {
    let info = fs::read("/proc/self/mountinfo")?;
    let mut paths = BTreeSet::new();
    for line in info
        .split(|byte| *byte == b'\n')
        .filter(|line| !line.is_empty())
    {
        let field = line
            .split(|byte| *byte == b' ')
            .nth(4)
            .ok_or_else(|| invalid("invalid mountinfo record"))?;
        // Mountinfo encodes special bytes with octal escapes. Decode them
        // before constructing the path so non-UTF-8 names remain usable.
        let mut bytes = Vec::new();
        let mut input = field.iter().copied();
        while let Some(byte) = input.next() {
            if byte == b'\\' {
                let mut value = 0_u16;
                for _ in 0..3 {
                    let digit = input
                        .next()
                        .filter(|byte| matches!(byte, b'0'..=b'7'))
                        .ok_or_else(|| invalid("invalid mountinfo escape"))?;
                    value = value * 8 + u16::from(digit - b'0');
                }
                bytes.push(u8::try_from(value).map_err(|_| invalid("invalid mountinfo byte"))?);
            } else {
                bytes.push(byte);
            }
        }
        paths.insert(PathBuf::from(OsStr::from_bytes(&bytes)));
    }
    Ok(paths)
}

fn is_btrfs(path: &Path) -> io::Result<bool> {
    let path = CString::new(path.as_os_str().as_bytes())
        .map_err(|_| invalid("filesystem path contains a NUL byte"))?;
    let mut stats = MaybeUninit::<libc::statfs>::uninit();
    // SAFETY: The path is NUL-terminated and the output buffer fits statfs.
    if unsafe { libc::statfs(path.as_ptr(), stats.as_mut_ptr()) } != 0 {
        return Err(io::Error::last_os_error());
    }
    // SAFETY: A successful call initialized the output buffer.
    let stats = unsafe { stats.assume_init() };
    Ok(stats.f_type == libc::BTRFS_SUPER_MAGIC as _)
}

fn is_subvolume(metadata: &fs::Metadata, btrfs: bool) -> bool {
    // This inode number identifies a subvolume root on Btrfs only.
    btrfs && metadata.is_dir() && metadata.ino() == 256
}

fn keep_path(root: &Path, path: &Path) -> io::Result<PathBuf> {
    let invalid_path = || invalid(format!("invalid keep path {}", path.display()));
    let mut components = path.components();
    if components.next() != Some(Component::RootDir) {
        return Err(invalid_path());
    }

    // Normalize lexically so declared paths can be missing or symlinks.
    let mut normalized = root.to_path_buf();
    for component in components {
        match component {
            Component::Normal(name) => normalized.push(name),
            Component::CurDir => (),
            _ => return Err(invalid_path()),
        }
    }
    if normalized == root {
        return Err(invalid_path());
    }
    Ok(normalized)
}

fn remove_redundant_paths(keep: BTreeSet<PathBuf>) -> BTreeSet<PathBuf> {
    keep.iter()
        .filter(|path| !path.ancestors().skip(1).any(|parent| keep.contains(parent)))
        .cloned()
        .collect()
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Disposition {
    Movable,
    Retained,
}

struct Planner {
    keep: BTreeSet<PathBuf>,
    root_device: u64,
    btrfs: bool,
    moves: Vec<PathBuf>,
}

impl Planner {
    fn contains_kept_descendant(&self, path: &Path) -> bool {
        // In component order, all descendants follow the path as one range.
        self.keep
            .range::<Path, _>((Excluded(path), Unbounded))
            .next()
            .is_some_and(|kept| kept.starts_with(path))
    }

    /// Append child moves and report whether the caller can replace them
    /// with a single rename of this directory.
    fn plan_directory(&mut self, directory: &Path) -> io::Result<Disposition> {
        let mut disposition = Disposition::Movable;
        for entry in fs::read_dir(directory)? {
            if self.plan_entry(&entry?.path())? == Disposition::Retained {
                disposition = Disposition::Retained;
            }
        }
        Ok(disposition)
    }

    fn plan_entry(&mut self, path: &Path) -> io::Result<Disposition> {
        if self.keep.contains(path) {
            return Ok(Disposition::Retained);
        }

        // Inspect the entry itself so traversal never follows symlinks.
        let metadata = fs::symlink_metadata(path)?;
        if metadata.dev() != self.root_device || is_subvolume(&metadata, self.btrfs) {
            eprintln!("Keeping filesystem boundary {}", path.display());
            return Ok(Disposition::Retained);
        }

        let contains_keep = self.contains_kept_descendant(path);
        if metadata.is_dir() {
            // Discover boundaries below the entry before collapsing child
            // moves. Keep ancestors of declared paths that are still missing.
            let start = self.moves.len();
            if self.plan_directory(path)? == Disposition::Retained || contains_keep {
                return Ok(Disposition::Retained);
            }
            self.moves.truncate(start);
        } else if contains_keep {
            return Err(invalid(format!("keep path traverses {}", path.display())));
        }

        self.moves.push(path.to_path_buf());
        Ok(Disposition::Movable)
    }
}

fn validate_archive(target: &Path, root_device: u64, btrfs: bool) -> io::Result<()> {
    let metadata = match fs::symlink_metadata(target) {
        Ok(metadata) => metadata,
        Err(error) if error.kind() == io::ErrorKind::NotFound => return Ok(()),
        Err(error) => return Err(error),
    };
    if is_subvolume(&metadata, btrfs) {
        return Err(invalid("archive must not be a Btrfs subvolume"));
    }

    // SAFETY: geteuid takes no arguments and has no preconditions.
    let effective_uid = unsafe { libc::geteuid() };
    if !metadata.is_dir()
        || metadata.dev() != root_device
        || metadata.uid() != effective_uid
        || metadata.mode() & 0o077 != 0
    {
        return Err(invalid(format!(
            "unsafe archive directory {}",
            target.display()
        )));
    }
    Ok(())
}

fn archive_name(timestamp: Duration) -> io::Result<String> {
    let seconds = libc::time_t::try_from(timestamp.as_secs()).map_err(io::Error::other)?;
    let mut utc = MaybeUninit::<libc::tm>::uninit();
    // SAFETY: Both pointers refer to valid storage for the duration of the call.
    if unsafe { libc::gmtime_r(&seconds, utc.as_mut_ptr()) }.is_null() {
        return Err(io::Error::last_os_error());
    }
    // SAFETY: gmtime_r initialized the output on success.
    let utc = unsafe { utc.assume_init() };
    Ok(format!(
        "{:04}-{:02}-{:02}T{:02}-{:02}-{:02}.{:09}Z",
        i64::from(utc.tm_year) + 1900,
        utc.tm_mon + 1,
        utc.tm_mday,
        utc.tm_hour,
        utc.tm_min,
        utc.tm_sec,
        timestamp.subsec_nanos(),
    ))
}

/// Execute the plan using only renames. A failed move leaves earlier moves in
/// the new archive for recovery. Each run keeps all previous archives.
fn archive(root: &Path, target: &Path, moves: &[PathBuf]) -> io::Result<()> {
    if moves.is_empty() {
        return Ok(());
    }

    match fs::DirBuilder::new().mode(0o700).create(target) {
        Ok(()) => (),
        Err(error) if error.kind() == io::ErrorKind::AlreadyExists => (),
        Err(error) => return Err(error),
    }
    let timestamp = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_err(io::Error::other)?;
    let target = target.join(archive_name(timestamp)?);
    fs::DirBuilder::new().mode(0o700).create(&target)?;
    for path in moves {
        let destination = target.join(path.strip_prefix(root).unwrap());
        // Renamed entries retain their metadata. These newly constructed
        // parents only reproduce the directory layout of the live tree.
        fs::create_dir_all(destination.parent().unwrap())?;
        fs::rename(path, &destination).map_err(|error| {
            io::Error::new(
                error.kind(),
                format!("cannot archive {}: {error}", path.display()),
            )
        })?;
        println!("Archived {} to {}", path.display(), destination.display());
    }
    Ok(())
}

fn run() -> io::Result<()> {
    let mut args = env::args_os().skip(1).peekable();
    let dry_run = args.next_if_eq(&OsStr::new("--dry-run")).is_some();
    let root = args
        .next()
        .ok_or_else(|| invalid("usage: root-archive [--dry-run] ROOT KEEP..."))?;
    let root = fs::canonicalize(root)?;
    if !dry_run && root == Path::new("/") {
        return Err(invalid("run root-archive against an offline root mount"));
    }

    let mut keep = args
        .map(|path| keep_path(&root, Path::new(&path)))
        .collect::<io::Result<BTreeSet<_>>>()?;

    let mounts = mountpoints()?;
    let target = root.join("oldroot");
    if mounts.iter().any(|path| path.starts_with(&target)) {
        return Err(invalid("archive directory contains a mountpoint"));
    }
    keep.insert(target.clone());
    keep.extend(
        mounts
            .into_iter()
            .filter(|path| path != &root && path.starts_with(&root)),
    );

    let root_device = fs::metadata(&root)?.dev();
    let btrfs = is_btrfs(&root)?;
    validate_archive(&target, root_device, btrfs)?;

    let mut planner = Planner {
        keep: remove_redundant_paths(keep),
        root_device,
        btrfs,
        moves: Vec::new(),
    };
    planner.plan_directory(&root)?;
    planner.moves.sort();
    if dry_run {
        for path in &planner.moves {
            println!("Would archive {}", path.display());
        }
        return Ok(());
    }

    archive(&root, &target, &planner.moves)
}

fn main() -> std::process::ExitCode {
    match run() {
        Ok(()) => std::process::ExitCode::SUCCESS,
        Err(error) => {
            eprintln!("root-archive: {error}");
            std::process::ExitCode::FAILURE
        }
    }
}

#[cfg(test)]
mod tests;
