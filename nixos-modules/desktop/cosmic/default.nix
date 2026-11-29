{
  pkgs,
  config,
  lib,
  ...
}:
let
  cfg = config.mordrag.desktop.cosmic;
in
{
  options.mordrag.desktop.cosmic = {
    enable = lib.mkEnableOption "Cosmic";
    greeter = lib.mkEnableOption "Cosmic Greeter";
  };

  config = lib.mkIf cfg.enable {
    mordrag.users.main.state.keep = [
      ".config/cosmic"
      ".local/share/keyrings"
      ".local/state/cosmic"
      ".local/state/cosmic-comp"
      ".local/state/pop-launcher"
    ];

    # mordrag.services.cosmic-bg-theme.enable = true;

    services = {
      accounts-daemon.enable = true;
      desktopManager.cosmic.enable = true;
      displayManager.cosmic-greeter.enable = cfg.greeter;
      oo7.enable = true;
      gnome = {
        gnome-keyring.enable = false;
        gnome-online-accounts.enable = true;
      };
    };

    environment.sessionVariables = {
      NIXOS_OZONE_WL = "1";
      COSMIC_DATA_CONTROL_ENABLED = "1"; # needed for cosmic-ext-applet-clipboard-manager
      # broken somehow QT_QPA_PLATFORMTHEME = "cosmic"; # utilizes cutecosmic
    };

    environment.systemPackages = with pkgs; [
      cosmic-ext-applet-caffeine
      # cosmic-ext-applet-clipboard-manager
      # cosmic-ext-applet-kdeconnect
      # cosmic-ext-applet-external-monitor-brightness
      # cosmic-ext-applet-emoji-selector
      # cosmic-ext-applet-gamemode-status
      # cosmic-ext-applet-git-work
      # cosmic-ext-applet-logomenu
      # cosmic-ext-applet-minimon
      # cosmic-ext-applet-music-player
      cosmic-ext-applet-privacy-indicator
      # cosmic-ext-applet-system-monitor
      # broken cosmic-ext-applet-tailscale
      # broken cosmic-ext-applet-weather

      # cosmic-ext-accounts
      # cosmic-ext-calendar
      cosmic-ext-calculator
      cosmic-ext-tweaks

      cosmic-player
      cosmic-reader
      cosmic-monitor

      # andromeda
      # chronos
      cutecosmic
      examine
      # broken fan-control
      forecast
      lswt # list wayland top-levels (windows)
      oboete
      quick-webapps
      # starrydex
      # stellarshot
      tasks

      xrdp # fixes some warnings for cosmic
    ];
  };
}
