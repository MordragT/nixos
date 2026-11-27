{
  config,
  lib,
  ...
}:
let
  cfg = config.mordrag.platform.update;
in
{
  options.mordrag.platform.update = {
    enable = lib.mkEnableOption "The basis that hosts built upon.";
  };

  config = lib.mkIf cfg.enable {
    system.autoUpgrade = {
      enable = true;

      flake = "github:mordragt/nixos/main#${config.networking.hostName}";

      upgrade = false;
      operation = "boot";

      dates = "daily";
      persistent = true;
      randomizedDelaySec = "1h";
      allowReboot = false;

      flags = [
        "--no-update-lock-file"
        "--option"
        "max-jobs"
        "2"
        "--option"
        "cores"
        "4"
      ];
    };
  };
}
