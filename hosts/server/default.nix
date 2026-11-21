{ inputs, ... }:
{
  mordrag.hosts."tom-server" = {
    system = "x86_64-linux";
    stateVersion = "26.05";
    modules = [
      inputs.vaultix.nixosModules.default
      inputs.qpad.nixosModules.default
      inputs.storm.nixosModules.default
      ./configuration.nix
    ];

    homes.tom = ./homes/tom.nix;
  };
}
