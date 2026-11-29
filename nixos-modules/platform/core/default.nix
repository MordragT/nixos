{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.mordrag.platform.core;
in
{
  options.mordrag.platform.core = {
    enable = lib.mkEnableOption "Core";
  };

  config = lib.mkIf cfg.enable {
    environment = {
      sessionVariables = {
        VKD3D_SHADER_CACHE_PATH = "$HOME/.cache/vkd3d";
      };
      variables.EDITOR = "${pkgs.helix}/bin/hx";
      shells = [ pkgs.nushell ];

      # This module contains mostly alternatives to POSIX utilities
      # , aswell as core utilities
      systemPackages = with pkgs; [
        config.boot.kernelPackages.turbostat
        alsa-utils # configure audio devices
        asciinema # record terminals
        bintools
        btop
        clinfo # opencl info
        doggo # dig alternative
        dmidecode
        drm_info
        dua # print file size of directories
        fd # find replacement
        gptfdisk # utils for gpt disks
        helix # Kakoune style editor
        bottom # better top
        hwloc
        imagemagick
        inetutils
        just # make alike
        libva-utils
        lm_sensors
        lshw
        lsof # list open files
        macchina # neofetch alternative
        parted
        pax-utils
        pciutils
        psmisc
        powerstat
        smartmontools # smartctl disk health
        tealdeer # tldr
        tokei # count lines of code
        trash-cli # put files in trash
        usbutils
        vulkan-tools
        v4l-utils
        xdg-ninja
      ];
    };
  };
}
