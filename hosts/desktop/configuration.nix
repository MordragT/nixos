{ pkgs, ... }:
{
  vaultix = {
    settings.hostPubkey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICS5VqBeNWhTolWxS01+dpg3zcw5OMRaSF5Ylwk1fn1v root@tom-desktop";
  };

  boot.supportedFilesystems = [ "ntfs" ];

  mordrag = {
    boot = {
      enable = true;
      secureBoot = true;
      thp = true;
      v4l2loopback = true;
      tmpSize = "50%";
    };
    disks = {
      enable = true;
      zram = true;
      bootSize = "1G";
      swapSize = "32G";
      swapWritebackSize = "16G";
      mainPool.devices.main = "/dev/disk/by-id/nvme-eui.e8238fa6bf530001001b444a4986a99b";
    };
    desktop = {
      cosmic = {
        enable = true;
        greeter = true;
      };
      # gnome.enable = true;
      # niri.enable = true;
    };
    hardware = {
      amd-r9-3900x = true;
      intel-arc-a750 = true;
      nitrokey = true;
    };
    networking = {
      enable = true;
      primary = {
        name = "lan";
        mac = "b4:2e:99:ef:63:97";
      };
      secondary = {
        name = "wlan";
        mac = "14:f6:d8:b3:fd:f3";
      };
    };
    platform.enable = true;
    state = {
      enable = true;
      keep = [ "/var/lib/flatpak" ];
    };
    users = {
      enable = true;
      main = {
        name = "tom";
        state.keep = [
          ".agents"
          ".cargo"
          ".codex"
          ".commandcode"
          ".gemini"
          ".minecraft"
          ".paradoxlauncher"
          ".thunderbird"
          ".config/AusweisApp"
          ".config/age"
          ".config/blender"
          ".config/chromium"
          ".config/dconf"
          ".config/discord"
          ".config/easyeffects"
          ".config/gh"
          ".config/github-copilot"
          ".config/gnome-boxes"
          ".config/gnome-control-center"
          ".config/goa-1.0"
          ".config/gtk-3.0"
          ".config/mozilla"
          ".config/nushell"
          ".config/rclone"
          ".local/share/Paradox Interactive"
          ".local/share/PrismLauncher"
          ".local/share/Zomboid"
          ".local/share/prefixes"
          ".local/share/zed"
          ".local/state/home-manager"
          ".config/mimeapps.list"
          ".config/monitors.xml"
        ];
        xdg.enable = true;
        packages = with pkgs; [
          # Artcraft
          # photocraft
          # pdfcraft
          # deckcraft
          # soundcraft
          # wordcraft
          # gridcraft
          # lightcraft
          # vectorcraft
          # cadcraft

          audacity
          beekeeper-studio # sql client
          bitwarden-desktop
          blender # 3d modeling
          blockbench # 3d modeling for games
          cemu # wii u emulator
          command-code
          discord
          gather
          gh # github cli
          gimp3 # image editor
          github-copilot-cli
          # glaxnimate # 2d/3d vector animation software
          drawio # diagram editor
          inkscape # vector graphics editor
          krita # digital painting
          material-maker # procedural texture generator
          neural-pixel # sd.cpp image generation
          # onlyoffice-desktopeditors # office suite
          ookla-speedtest
          pixelorama # 2d sprite editor
          prismlauncher # minecraft launcher
          proton-vpn # VPN client
          qbittorrent # download torrents
          slack
          spotify
          teamfight-tactics
          teams-for-linux # microsoft teams
          unrar
        ];
      };
    };
  };

  programs = {
    chromium.enable = true;
  };
}
