final: prev:
let
  inherit (prev) callPackage;
  # pins = import ./pins.nix { inherit (prev.stdenv.hostPlatform) system; };
in
{
  invokeai = with final.intel-python.pkgs; toPythonApplication invokeai;
  marker-pdf = with final.intel-python.pkgs; toPythonApplication marker-pdf;
  steamtinkerlaunch = callPackage ./steamtinkerlaunch { };

  # 2026-10-21: Fix vmware ko.cer certificates https://github.com/NixOS/nixpkgs/issues/575192
  linuxPackages_latest = prev.linuxPackages_latest.extend (
    lfinal: lprev: {
      vmware = lprev.vmware.overrideAttrs (old: {
        postInstall = (old.postInstall or "") + ''
          if [ -d "$out/lib/modules" ]; then
            find "$out/lib/modules" -name "*.ko" -print0 | while IFS= read -r -d "" ko; do
              touch "$ko.cer"
              touch "$(dirname "$ko")/$(basename "$ko" .ko).ko.cer"
            done
          fi
        '';
      });
    }
  );
}
