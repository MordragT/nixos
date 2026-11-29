{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.mordrag.state;
  keep = lib.unique (
    cfg.keep
    ++ lib.filter (path: path != "/") (lib.mapAttrsToList (_: fs: fs.mountPoint) config.fileSystems)
  );
in
{
  options.mordrag.state = {
    enable = lib.mkEnableOption "archiving root filesystem changes in the initrd";

    keep = lib.mkOption {
      description = "Absolute paths to keep in place across boots.";
      type = lib.types.listOf lib.types.externalPath;
      default = [ ];
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = (config.fileSystems."/".fsType or null) == "btrfs";
        message = "mordrag.state requires a Btrfs root filesystem.";
      }
    ];

    mordrag.state.keep = [
      "/boot"
      "/etc/NIXOS"
      "/etc/group"
      "/etc/machine-id"
      "/etc/nixos"
      "/etc/passwd"
      "/etc/shadow"
      "/etc/subgid"
      "/etc/subuid"
      "/nix"
      "/run"
      "/var/empty"
      "/var/lib/nixos"
      "/var/log"
    ];

    boot.initrd.systemd = {
      storePaths = [ pkgs.root-archive ];
      services.root-archive = {
        description = "Archive unkept paths on the root filesystem";
        after = [
          "sysroot.mount"
          "initrd-fs.target"
          "local-fs-pre.target"
        ];
        before = [
          "initrd-nixos-activation.service"
          "initrd-switch-root.service"
        ];
        requiredBy = [
          "initrd-nixos-activation.service"
          "initrd-switch-root.service"
        ];
        requires = [ "sysroot.mount" ];
        unitConfig = {
          DefaultDependencies = false;
          ConditionKernelCommandLine = "!mordrag.state=off";
        };
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          TimeoutStartSec = "infinity";
        };
        script = ''
          exec ${lib.getExe pkgs.root-archive} /sysroot ${lib.escapeShellArgs keep}
        '';
      };
    };
  };
}
