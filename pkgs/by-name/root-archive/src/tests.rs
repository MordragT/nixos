use super::*;
use std::os::unix::fs::{PermissionsExt, symlink};
use std::sync::atomic::{AtomicUsize, Ordering};

struct TestTree(PathBuf);

impl TestTree {
    fn new() -> io::Result<Self> {
        static NEXT_ID: AtomicUsize = AtomicUsize::new(0);
        let path = env::temp_dir().join(format!(
            "root-archive-test-{}-{}",
            std::process::id(),
            NEXT_ID.fetch_add(1, Ordering::Relaxed)
        ));
        fs::DirBuilder::new().mode(0o700).create(&path)?;
        Ok(Self(path))
    }

    fn planner(&self, paths: &[&str]) -> io::Result<Planner> {
        let keep = paths
            .iter()
            .map(|path| keep_path(&self.0, Path::new(path)))
            .collect::<io::Result<_>>()?;
        Ok(Planner {
            keep: remove_redundant_paths(keep),
            root_device: fs::metadata(&self.0)?.dev(),
            btrfs: is_btrfs(&self.0)?,
            moves: Vec::new(),
        })
    }
}

impl Drop for TestTree {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.0);
    }
}

#[test]
fn normalizes_keep_paths_without_resolving_them() -> io::Result<()> {
    let root = Path::new("/sysroot");
    assert_eq!(
        keep_path(root, Path::new("//nix/./store/"))?,
        root.join("nix/store")
    );
    for path in ["", "/", "/./", "nix", "/nix/../etc", "/../etc"] {
        assert!(keep_path(root, Path::new(path)).is_err(), "{path}");
    }
    Ok(())
}

#[test]
fn removes_redundant_paths_and_matches_whole_components() -> io::Result<()> {
    let tree = TestTree::new()?;
    let planner = tree.planner(&["/nix", "/nix/store", "/nix/var/nix", "/var/log/journal"])?;
    assert_eq!(
        planner.keep,
        BTreeSet::from([tree.0.join("nix"), tree.0.join("var/log/journal")])
    );
    assert!(planner.contains_kept_descendant(&tree.0.join("var/log")));
    assert!(!planner.contains_kept_descendant(&tree.0.join("var/lo")));
    assert!(!planner.contains_kept_descendant(&tree.0.join("var/log/journal")));
    Ok(())
}

#[test]
fn plans_whole_directories_and_preserves_ancestors_of_missing_paths() -> io::Result<()> {
    let tree = TestTree::new()?;
    for path in ["var/lib/cache/deep", "var/log", "etc"] {
        fs::create_dir_all(tree.0.join(path))?;
    }
    fs::write(tree.0.join("var/log/current"), "keep")?;
    fs::write(tree.0.join("etc/hosts"), "archive")?;

    let mut planner = tree.planner(&["/var/log", "/etc/machine-id"])?;
    assert_eq!(planner.plan_directory(&tree.0)?, Disposition::Retained);
    planner.moves.sort();
    assert_eq!(
        planner.moves,
        [tree.0.join("etc/hosts"), tree.0.join("var/lib")]
    );
    assert!(tree.0.join("var/lib/cache/deep").is_dir());
    assert!(tree.0.join("etc/hosts").is_file());
    Ok(())
}

#[test]
fn archives_symlink_entries_without_traversing_their_targets() -> io::Result<()> {
    let tree = TestTree::new()?;
    let outside = TestTree::new()?;
    fs::write(outside.0.join("file"), "untouched")?;
    let link = tree.0.join("link");
    symlink(&outside.0, &link)?;

    let mut planner = tree.planner(&["/link/file"])?;
    assert!(planner.plan_directory(&tree.0).is_err());

    let target = tree.0.join("oldroot");
    let mut planner = tree.planner(&["/oldroot"])?;
    planner.plan_directory(&tree.0)?;
    assert_eq!(planner.moves, [link.clone()]);
    archive(&tree.0, &target, &planner.moves)?;
    let archive_dir = fs::read_dir(&target)?.next().unwrap()?.path();
    assert_eq!(fs::read_link(archive_dir.join("link"))?, outside.0);
    assert!(!link.is_symlink());
    assert_eq!(fs::read_to_string(outside.0.join("file"))?, "untouched");
    Ok(())
}

#[test]
fn rejects_symlinks_and_non_private_archive_directories() -> io::Result<()> {
    let tree = TestTree::new()?;
    let planner = tree.planner(&[])?;
    let target = tree.0.join("oldroot");
    assert!(validate_archive(&target, planner.root_device, planner.btrfs).is_ok());
    symlink(&tree.0, &target)?;
    assert!(validate_archive(&target, planner.root_device, planner.btrfs).is_err());
    fs::remove_file(&target)?;
    fs::create_dir(&target)?;
    fs::set_permissions(&target, fs::Permissions::from_mode(0o755))?;
    assert!(validate_archive(&target, planner.root_device, planner.btrfs).is_err());
    fs::set_permissions(&target, fs::Permissions::from_mode(0o700))?;
    assert!(validate_archive(&target, planner.root_device, planner.btrfs).is_ok());
    Ok(())
}

#[test]
fn retains_previous_archives_when_a_move_fails() -> io::Result<()> {
    let tree = TestTree::new()?;
    let target = tree.0.join("oldroot");
    let previous = target.join("previous");
    fs::create_dir_all(&previous)?;
    fs::write(previous.join("saved"), "old data")?;
    fs::write(tree.0.join("first"), "new data")?;

    let moves = [tree.0.join("first"), tree.0.join("missing")];
    assert!(archive(&tree.0, &target, &moves).is_err());
    assert_eq!(fs::read_to_string(previous.join("saved"))?, "old data");

    let partial = fs::read_dir(&target)?
        .collect::<io::Result<Vec<_>>>()?
        .into_iter()
        .find(|entry| entry.path() != previous)
        .unwrap();
    assert_eq!(
        fs::read_to_string(partial.path().join("first"))?,
        "new data"
    );
    Ok(())
}

#[test]
fn queries_the_filesystem_for_ordinary_directories() -> io::Result<()> {
    let tree = TestTree::new()?;
    let child = tree.0.join("ordinary");
    fs::create_dir(&child)?;
    assert_eq!(is_btrfs(&tree.0)?, is_btrfs(&child)?);
    assert!(!is_btrfs(Path::new("/proc"))?);
    assert!(is_btrfs(&child.join("missing")).is_err());
    Ok(())
}

#[test]
fn formats_archive_names_in_utc_with_nanosecond_precision() -> io::Result<()> {
    let before = archive_name(Duration::new(1_704_067_199, 999_999_999))?;
    let after = archive_name(Duration::new(1_704_067_200, 42))?;
    assert_eq!(before, "2023-12-31T23-59-59.999999999Z");
    assert_eq!(after, "2024-01-01T00-00-00.000000042Z");
    assert!(before < after);
    Ok(())
}
