
<div align=center>

# ❄️ Nixos Config

 [![NixOS](https://img.shields.io/badge/Flakes-Nix-informational.svg?logo=nixos&style=for-the-badge)](https://nixos.org) ![License](https://img.shields.io/github/license/mordragt/nixos?style=for-the-badge)

System and home-manager configuration for my linux machines.

</div>

## 📦 Contents

- `hosts/`: Machine specific configurations
- `nixos-modules/`: Nixos modules
- `home-modules/`: Home-Manager modules
- `pkgs/`: Overlays for various packages

## 🚀 How to use ?

You probably want to use flakes to use the overlay and modules defined in this repo.

TODO: Show some basic examples on how to use the overlay/modules

### Install on new system

1. Create partitions as per your requirements (e.g., using disko or parted).
2. Mount the partitions, excluding any tmpfs partitions.
3. Run the nixos-install command.

```bash
nix-shell -p git
sudo nixos-install --flake uri#system
```

## ✨ Features

### 🤫 Impermanence

The [state module](nixos-modules/state/default.nix) runs [`root-archive`](pkgs/by-name/root-archive) in the initrd after mounting the Btrfs root and before NixOS activation. The disks module mounts the `@root` subvolume at `/`.

Files and directories on the keep list stay at their normal paths. The service moves other entries into a UTC-timestamped directory under `/oldroot`, preserving their relative paths for recovery. Mountpoints and nested Btrfs subvolumes are skipped. Archives are retained until you remove them.

Use `mordrag.state.keep` for absolute system paths and `mordrag.users.main.state.keep` for paths relative to the main user's home. The state module already keeps essentials such as `/nix` and `/etc/machine-id`. Enabled modules can contribute their own keep paths.

```nix
{
  mordrag.state = {
    enable = true;
    keep = [ "/var/lib/flatpak" ];
  };

  mordrag.users.main.state.keep = [
    ".minecraft"
    ".config/rclone"
  ];
}
```

To preview a sweep on a staged root, run `root-archive --dry-run /mnt/new-root` followed by the full keep list, including any declared mountpoints that are currently unmounted. Add `mordrag.state=off` to the kernel command line to skip the sweep for one boot.

When migrating from the old `/state` layout, copy the data you want to keep into its normal system or home paths before enabling the first sweep. For example, copy the contents of `/state/users/tom/home/Documents@` into the new root's `/home/tom/Documents`.

### 🦊 Firefox Addons

Under `pkgs/by-attr/firefox-addons` are a bunch of firefox addons defined. But instead of manually creating derivations for each addon,
the addons are generated via the `pkgs/by-attr/firefox-addons/mod.nu` nushell script. The resulting `default.lock` is then used to create
the respective derivations.

Now to add addons you can just add the slugs into the `pkgs/by-attr/firefox-addons/mod.nu` script and recreate the `default.lock` file
by running `just update`

*Disclaimer*: Due to some limitations of nushell, at the moment the path of `default.lock` is hardcoded into `pkgs/by-attr/firefox-addons/mod.nu`.
    You ~~might~~ probably want to change that

### 💻 Vscode Extensions

The vscode extensions are very similar to the firefox addons and are defined under `pkgs/by-attr/vscode-extensions`.
The **disclaimer** also applies!

### 🚧 WIP Intel OneAPI

In an effort to make the *Intel Extension for Pytorch* work, I created a multitude of packages.
Under `pkgs/by-scope` and `pkgs/by-name` are lying the intel oneapi packages like *dpcpp* or *mkl*.

To use the dpcpp compiler you may want to use `dpcppStdenv`, which is currently somewhat functional.

### 🛑 Other packages

There exist some packages in this repository which are not functional at the moment. I still keep them in here as documentation for future packaging efforts.
I try to mark them as broken but I might have forgotten some. If you encounter any broken packages please create an issue.

## ❔ FAQ

... Waiting for questions ... (raise an issue in case of doubts)

## ❤️ Support

Consider starring the repo ⭐❄️
