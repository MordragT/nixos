{
  config,
  lib,
  ...
}:
{
  options.mordrag.hardware.amd-r9-3900x = lib.mkEnableOption "AMD R9 3900x";

  config = lib.mkIf config.mordrag.hardware.amd-r9-3900x {
    # Required by amd-pstate-epp
    powerManagement.cpuFreqGovernor = lib.mkDefault "powersave";

    hardware = {
      enableRedistributableFirmware = true;
      cpu.amd.updateMicrocode = true;
    };

    boot.kernelModules = [
      "kvm-amd"
    ];
  };
}
