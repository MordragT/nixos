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
      sgdb-api-key.file = ./secrets/sgdb-api-key.age;
      steam-user-id.file = ./secrets/steam-user-id.age;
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

        apps =
          let
            legendaryWrapper = pkgs.writeScriptBin "legendary-wrapper" ''
              #!${pkgs.python3}/bin/python3
              import json
              import os
              import subprocess
              import sys

              app_id = sys.argv[1]
              steam_command = sys.argv[2:]

              if not steam_command:
                  sys.exit("Missing Steam command")

              result = subprocess.run(
                  [
                      "${pkgs.legendary-gl}/bin/legendary",
                      "launch", app_id,
                      "--json",
                      "--no-wine",
                      "--skip-version-check",
                  ],
                  check=True,
                  capture_output=True,
                  text=True,
              )

              launch = json.loads(result.stdout)

              args = (
                  launch["game_parameters"]
                  + launch["user_parameters"]
                  + launch["egl_parameters"]
              )

              env = os.environ.copy()
              env.update({
                  k: v
                  for k, v in launch["environment"].items()
                  if k not in {
                      "WINEPREFIX",
                      "STEAM_COMPAT_DATA_PATH",
                      "STEAM_COMPAT_CLIENT_INSTALL_PATH",
                  }
              })

              os.chdir(launch["working_directory"])

              os.execvpe(
                  steam_command[0],
                  steam_command + args,
                  env,
              )
            '';
          in
          [
            {
              title = "Jellyfin Desktop";
              shortcut.exe = lib.getExe pkgs.jellyfin-mpv-shim;
            }
            {
              title = "Foundation";
              shortcut.exe = "/run/media/media/Games/Windows/Foundation/Game/foundation.exe";
            }
            {
              title = "Grand Theft Auto: San Andreas";
              shortcut = {
                exe = "/run/media/media/Games/Windows/GTA San Andreas/Game/gta_sa.exe";
                launch_options = [
                  "WINEDLLOVERRIDES=vorbisFile=n,b"
                  "%command%"
                ];
              };
            }
            {
              title = "Grand Theft Auto: Vice City";
              shortcut.exe = "/run/media/media/Games/Windows/GTA Vice City/Game/gta-vc.exe";
            }
            {
              title = "Hogwarts Legacy";
              shortcut = {
                exe = "/run/media/media/Games/Epic Games/HogwartsLegacy/HogwartsLegacy.exe";
                launch_options = [
                  "${legendaryWrapper}/bin/legendary-wrapper"
                  "fa4240e57a3c46b39f169041b7811293" # Hogwarts Legacy
                  "%command%"
                ];
              };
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
      directories = [
        config.mordrag.services.storm.stateDir
        config.services.jellyfin.dataDir
        config.services.jellyfin.cacheDir
      ];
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
  services.jellyfin = {
    enable = true;
    # default port is 8096
    openFirewall = true;
  };

  environment.systemPackages = with pkgs; [
    loupe
    showtime
    papers
    gogdl # gog downloader cli
    legendary-gl # epic games store cli
    protontricks

    # Emulators
    azahar
    melonds
    mgba
    dolphin-emu
    rpcs3
    cemu
    cdecrypt # decrypt wii u nus content
    sdl-jstest # controller test for sdl
  ];
}
