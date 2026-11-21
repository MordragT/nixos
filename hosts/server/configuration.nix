{
  config,
  lib,
  pkgs,
  ...
}:
{
  vaultix = {
    settings.hostPubkey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDHTi7nTItLiF50lo6f//XFB6c1BsuUngRHVC1pMRIFl root@tom-server";
    secrets = {
      sgdb-api-key = {
        file = ./secrets/sgdb-api-key.age;
        owner = config.mordrag.users.main.name;
        group = "users";
      };
      steam-user-id = {
        file = ./secrets/steam-user-id.age;
        owner = config.mordrag.users.main.name;
        group = "users";
      };
    };
  };

  # This interface seems to make problems at the moment.
  networking.networkmanager.unmanaged = [
    "interface-name:wlan"
  ];

  fileSystems."/run/media/media" = {
    device = "/dev/disk/by-label/media";
    fsType = "btrfs";
    options = [
      "noatime"
      "compress=zstd"
      "nofail"
    ];
    neededForBoot = false;
  };

  mordrag = {
    boot = {
      enable = true;
      # TODO: this doesn't seem to work for first nixos-anywhere install
      # secureBoot = true;
      thp = true;
    };
    desktop = {
      cosmic.enable = true;
      steamos.enable = true;
    };
    disks = {
      enable = true;
      zram = true;
      swapSize = "12G";
      swapWritebackSize = "4G";
      mainPool.devices.main = "/dev/disk/by-id/nvme-WDC_PC_SN520_SDAPNUW-256G-1006_19321B800783";
      pools.scratch = {
        devices.main = "/dev/disk/by-id/ata-ST1000LM035-1RK172_WL16JC6M";
        subvolumes.games = {
          type = "filesystem";
          mountpoint = "/run/media/games";
          mountOptions = [
            "noatime"
            "compress=zstd"
          ];
        };
      };
    };
    hardware.amd-r5-2400g = true;
    networking = {
      enable = true;
      primary = {
        name = "lan";
        mac = "9c:7b:ef:ae:e5:6d";
      };
      secondary = {
        name = "wlan";
        mac = "54:8c:a0:b1:5b:df";
      };
    };
    platform.enable = true;
    programs = {
      git.enable = true;
      gnome-disks.enable = true;
      steam = {
        enable = true;
        compatPackages = [ pkgs.proton-ge-bin ];
      };
    };
    services = {
      qpad = {
        enable = true;
        port = 3000;
        openFirewall = true;
      };

      storm = {
        enable = true;

        user = config.mordrag.users.main.name;
        steam = {
          userIdFile = config.vaultix.secrets.steam-user-id.path;
          gridDbApiKeyFile = config.vaultix.secrets.sgdb-api-key.path;
        };

        parsers = [
          {
            name = "Nintendo 3DS";
            dirs = [ "/run/media/media/Games/3DS" ];
            globs = [
              "*.cci"
              "*.3ds"
            ];
            shortcut = {
              exe = lib.getExe pkgs.azahar;
              launch_options = [
                "--fullscreen"
                "\"\${file_path}\""
              ];
            };
          }

          {
            name = "Nintendo DS";
            dirs = [ "/run/media/media/Games/DS" ];
            globs = [ "*.nds" ];
            shortcut = {
              exe = lib.getExe pkgs.melonds;
              launch_options = [
                "--fullscreen"
                "\"\${file_path}\""
              ];
            };
          }

          {
            name = "Game Boy Advance";
            dirs = [ "/run/media/media/Games/GBA" ];
            globs = [ "*.gba" ];
            shortcut = {
              exe = lib.getExe pkgs.mgba;
              launch_options = [
                "-f"
                "\"\${file_path}\""
              ];
            };
          }

          {
            name = "Nintendo 64";
            dirs = [ "/run/media/media/Games/N64" ];
            globs = [
              "*.z64"
              "*.n64"
              "*.v64"
            ];
            shortcut = {
              exe = lib.getExe pkgs.mupen64plus;
              launch_options = [
                "--fullscreen"
                "\"\${file_path}\""
              ];
            };
          }

          {
            name = "Wii";
            dirs = [ "/run/media/media/Games/Wii" ];
            globs = [ "*.wbfs" ];
            shortcut = {
              exe = lib.getExe pkgs.dolphin-emu;
              launch_options = [
                "-b"
                "-e"
                "\"\${file_path}\""
              ];
            };
          }

          {
            name = "WiiU";
            dirs = [ "/run/media/media/Games/WiiU" ];
            globs = [ "*.rpx" ];
            shortcut = {
              exe = "/usr/bin/env";
              launch_options = [
                "SDL_GAMECONTROLLER_ALLOW_STEAM_VIRTUAL_GAMEPAD=0"
                "SDL_GAMECONTROLLER_IGNORE_DEVICES="
                (lib.getExe pkgs.cemu)
                "--fullscreen"
                "--game"
                "\"\${file_path}\""
              ];
            };
          }

          {
            name = "Playstation 3";
            dirs = [ "/run/media/media/Games/PS3" ];
            globs = [ "EBOOT.BIN" ];
            shortcut = {
              exe = lib.getExe pkgs.rpcs3;
              launch_options = [ "\"\${file_path}\"" ];
            };
          }
        ];

        apps = [
          {
            title = "Azahar";
            shortcut.exe = lib.getExe pkgs.azahar;
          }
          {
            title = "melonDS";
            shortcut.exe = lib.getExe pkgs.melonds;
          }
          {
            title = "mGBA";
            shortcut.exe = lib.getExe pkgs.mgba;
          }
          {
            title = "Dolphin";
            shortcut.exe = lib.getExe pkgs.dolphin-emu;
          }
          {
            title = "Cemu";
            shortcut = {
              exe = "/usr/bin/env";
              launch_options = [
                "SDL_GAMECONTROLLER_ALLOW_STEAM_VIRTUAL_GAMEPAD=0"
                "SDL_GAMECONTROLLER_IGNORE_DEVICES="
                (lib.getExe pkgs.cemu)
              ];
            };
          }
          {
            title = "RPCS3";
            shortcut.exe = lib.getExe pkgs.rpcs3;
          }
          {
            title = "Foundation";
            shortcut.exe = "/run/media/media/Games/Windows/Foundation/Game/foundation.exe";
          }
          {
            title = "Grand Theft Auto: San Andreas";
            shortcut.exe = "/run/media/media/Games/Windows/GTA San Andreas/Game/gta_sa.exe";
          }
          {
            title = "Grand Theft Auto: Vice City";
            shortcut.exe = "/run/media/media/Games/Windows/GTA Vice City/Game/gta-vc.exe";
          }
          {
            title = "Need for Speed Underground";
            shortcut.exe = "/run/media/media/Games/Windows/Need for Speed Underground/Game/Speed1.3.1.exe";
          }
        ];
      };
    };
    state = {
      enable = true;
    };
    users = {
      enable = true;
      main = {
        name = "tom";
        state.enable = true;
        xdg.enable = true;
      };
    };
  };

  programs.chromium.enable = true;

  environment.systemPackages = with pkgs; [
    loupe
    showtime
    papers
    cemu
    cdecrypt # decrypt wii u nus content
    sdl-jstest # controller test for sdl
  ];
}
