{
  perSystem =
    {
      config,
      pkgs,
      inputs',
      ...
    }:
    {
      devShells.default = pkgs.mkShell {
        shellHook = config.pre-commit.installationScript;
        packages = with pkgs; [
          cargo
          prek
          nixfmt
          statix
          unzip
          nixos-rebuild
          ssh-to-age
          rage
          nushell
          inputs'.disko.packages.default
          inputs'.nixos-anywhere.packages.default
        ];
      };
    };
}
