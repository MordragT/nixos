{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.mordrag.users;
in
{
  options.mordrag.users = {
    enable = lib.mkEnableOption "Users";

    main = lib.mkOption {
      description = "Options for the main user of the system.";
      type = lib.types.submodule (
        { config, ... }:
        {
          options = {
            name = lib.mkOption {
              description = "The name of the main user to create on the system.";
              type = lib.types.str;
              default = "tom";
            };

            packages = lib.mkOption {
              description = "List of packages to install for the main user.";
              type = with lib.types; listOf package;
              default = [ ];
            };

            xdg = lib.mkOption {
              description = ''
                Options for the XDG Base Directory specification.
                Unlike home-manager, the files are not cleaned up on deactivation,
                therefore this assumes the home directory is rebuilt on boot.
              '';
              default = { };
              type =
                let
                  mainName = config.name;
                in
                lib.types.submodule (
                  { config, ... }:
                  {
                    options = {
                      enable = lib.mkEnableOption "XDG Base Directory";

                      configHome = lib.mkOption {
                        description = "Path to the XDG config home directory.";
                        type = lib.types.nonEmptyStr;
                        default = "/home/${mainName}/.config";
                      };

                      dataHome = lib.mkOption {
                        description = "Path to the XDG data home directory.";
                        type = lib.types.nonEmptyStr;
                        default = "/home/${mainName}/.local/share";
                      };

                      stateHome = lib.mkOption {
                        description = "Path to the XDG state home directory.";
                        type = lib.types.nonEmptyStr;
                        default = "/home/${mainName}/.local/state";
                      };

                      cacheHome = lib.mkOption {
                        description = "Path to the XDG cache home directory.";
                        type = lib.types.nonEmptyStr;
                        default = "/home/${mainName}/.cache";
                      };

                      configFile = lib.mkOption {
                        description = "Attribute set of config files to create in the XDG config home directory.";
                        default = { };
                        type = lib.types.attrsOf (
                          lib.types.submodule (
                            { name, ... }:
                            {
                              options = {
                                text = lib.mkOption {
                                  description = "Content of the config file.";
                                  type = with lib.types; nullOr str;
                                  default = null;
                                };

                                source = lib.mkOption {
                                  description = "Path to the source of the config file. Takes precedence over `text`.";
                                  type = with lib.types; nullOr path;
                                  default = null;
                                };

                                name = lib.mkOption {
                                  description = "Name of the config file. This is also used as the name of the systemd tmpfiles rule.";
                                  type = lib.types.str;
                                  readOnly = true;
                                  default = name;
                                };

                                target = lib.mkOption {
                                  description = "Path to the target of the config file.";
                                  type = lib.types.str;
                                  readOnly = true;
                                  default = "${config.configHome}/${name}";
                                };
                              };
                            }
                          )
                        );
                      };

                      dataFile = lib.mkOption {
                        description = "Attribute set of data files to create in the XDG data home directory.";
                        default = { };
                        type = lib.types.attrsOf (
                          lib.types.submodule (
                            { name, ... }:
                            {
                              options = {
                                text = lib.mkOption {
                                  description = "Content of the data file.";
                                  type = with lib.types; nullOr str;
                                  default = null;
                                };

                                source = lib.mkOption {
                                  description = "Path to the source of the data file. Takes precedence over `text`.";
                                  type = with lib.types; nullOr path;
                                  default = null;
                                };

                                name = lib.mkOption {
                                  description = "Name of the data file.";
                                  type = lib.types.str;
                                  readOnly = true;
                                  default = name;
                                };

                                target = lib.mkOption {
                                  description = "Path to the target of the data file.";
                                  type = lib.types.str;
                                  readOnly = true;
                                  default = "${config.dataHome}/${name}";
                                };
                              };
                            }
                          )
                        );
                      };

                      stateFile = lib.mkOption {
                        description = "Attribute set of state files to create in the XDG state home directory.";
                        default = { };
                        type = lib.types.attrsOf (
                          lib.types.submodule (
                            { name, ... }:
                            {
                              options = {
                                text = lib.mkOption {
                                  description = "Content of the state file.";
                                  type = with lib.types; nullOr str;
                                  default = null;
                                };

                                source = lib.mkOption {
                                  description = "Path to the source of the state file. Takes precedence over `text`.";
                                  type = with lib.types; nullOr path;
                                  default = null;
                                };

                                name = lib.mkOption {
                                  description = "Name of the state file.";
                                  type = lib.types.str;
                                  readOnly = true;
                                  default = name;
                                };

                                target = lib.mkOption {
                                  description = "Path to the target of the state file.";
                                  type = lib.types.str;
                                  readOnly = true;
                                  default = "${config.stateHome}/${name}";
                                };
                              };
                            }
                          )
                        );
                      };

                      cacheFile = lib.mkOption {
                        description = "Attribute set of cache files to create in the XDG cache home directory.";
                        default = { };
                        type = lib.types.attrsOf (
                          lib.types.submodule (
                            { name, ... }:
                            {
                              options = {
                                text = lib.mkOption {
                                  description = "Content of the cache file.";
                                  type = with lib.types; nullOr str;
                                  default = null;
                                };

                                source = lib.mkOption {
                                  description = "Path to the source of the cache file. Takes precedence over `text`.";
                                  type = with lib.types; nullOr path;
                                  default = null;
                                };

                                name = lib.mkOption {
                                  description = "Name of the cache file.";
                                  type = lib.types.str;
                                  readOnly = true;
                                  default = name;
                                };

                                target = lib.mkOption {
                                  description = "Path to the target of the cache file.";
                                  type = lib.types.str;
                                  readOnly = true;
                                  default = "${config.cacheHome}/${name}";
                                };
                              };
                            }
                          )
                        );
                      };
                    };
                  }
                );
            };

            extraGroups = lib.mkOption {
              description = "List of extra groups to add the main user to.";
              type = with lib.types; listOf str;
              default = [ ];
            };

            state = lib.mkOption {
              description = "Options for the state of the main user.";
              type = lib.types.submodule {
                options = {
                  keep = lib.mkOption {
                    description = "Home-relative paths to keep across boots.";
                    type = lib.types.listOf (
                      lib.types.addCheck (lib.types.pathWith {
                        absolute = false;
                        inStore = false;
                      }) (path: path != "")
                    );
                    default = [ ];
                  };
                };
              };
            };
          };
        }
      );
    };
  };

  config = lib.mkIf cfg.enable {
    mordrag.users.main.state.keep = [
      ".cache"
      "Desktop"
      "Documents"
      "Downloads"
      "Music"
      "Pictures"
      "Videos"
    ];

    mordrag.state.keep = [
      "/var/lib/userborn"
    ]
    ++ map (path: "${config.users.users.${cfg.main.name}.home}/${path}") cfg.main.state.keep;

    services.userborn.enable = true;

    systemd = {
      user.tmpfiles.users.${cfg.main.name}.rules =
        lib.optionals cfg.main.xdg.enable [
          "d ${cfg.main.xdg.configHome} 0700 ${cfg.main.name} users - -"
          "d ${cfg.main.xdg.dataHome} 0700 ${cfg.main.name} users - -"
          "d ${cfg.main.xdg.stateHome} 0700 ${cfg.main.name} users - -"
          "d ${cfg.main.xdg.cacheHome} 0700 ${cfg.main.name} users - -"
        ]
        ++ (lib.concatMap
          (
            cfg:
            let
              source =
                if cfg.source != null then
                  cfg.source
                else if cfg.text != null then
                  pkgs.writeText cfg.name cfg.text
                else
                  null;
            in
            lib.optionals (source != null) [
              "L+ ${cfg.target} - - - - ${source}"
            ]
          )
          (
            lib.attrValues cfg.main.xdg.configFile
            ++ lib.attrValues cfg.main.xdg.dataFile
            ++ lib.attrValues cfg.main.xdg.stateFile
            ++ lib.attrValues cfg.main.xdg.cacheFile
          )
        );
    };

    users = {
      mutableUsers = true;

      # To generate a hash to put in initialHashedPassword
      # you can do this:
      # $ nix-shell --run 'mkpasswd -m SHA-512 -s' -p mkpasswd

      users.root = {
        initialHashedPassword = "$6$bMyXd7NPiO./sD/f$enBP8XmgvHDiJh35ObyRVCPOrsScFI/AZL/mcIhACbqNAHKOkQLSjhlAvRanjNj9buWwB4uQxSLtqLRhBY5x/.";
        extraGroups = [ "root" ];
      };

      users.${cfg.main.name} = {
        inherit (cfg.main) packages;

        isNormalUser = true;
        initialHashedPassword = "$6$bMyXd7NPiO./sD/f$enBP8XmgvHDiJh35ObyRVCPOrsScFI/AZL/mcIhACbqNAHKOkQLSjhlAvRanjNj9buWwB4uQxSLtqLRhBY5x/.";
        extraGroups = [
          "wheel"
          "input" # check if this helps cemu controller, otherwise remove
          # TODO The following should be factored out in their respective modules.
          "docker"
          "vboxusers"
          "wireshark"
        ]
        ++ cfg.main.extraGroups;
        # shell = pkgs.nushell; # seems to break login to cosmic
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIm/oTrV+ISStJ7Gb3ES7lZdCfya2TdEtkFZ/A1rqYEv tom@tom-pc"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPpKEHRFw2kYxJpf1m7Tud2mGoXjaUlPGe/YACBgoQIx tom@tom-laptop"
        ];
      };
    };
  };
}
