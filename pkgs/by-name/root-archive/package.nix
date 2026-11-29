{
  lib,
  rustPlatform,
}:
rustPlatform.buildRustPackage {
  pname = "root-archive";
  inherit ((lib.importTOML ./Cargo.toml).package) version;
  src = lib.cleanSource ./.;
  cargoLock.lockFile = ./Cargo.lock;

  meta = {
    description = "Archive unkept root filesystem paths at boot";
    license = lib.licenses.mit;
    mainProgram = "root-archive";
    platforms = lib.platforms.linux;
  };
}
