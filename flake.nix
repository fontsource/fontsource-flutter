{
  description = "Flutter development environment";
  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    flake-utils.url = "github:numtide/flake-utils";
  };
  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      with import nixpkgs {
        inherit system;
      }; {
        devShells.default = mkShell {
          nativeBuildInputs = [
            pkg-config
          ];
          buildInputs = [
            flutter350
            wayland
          ];
        };
      }
    );
}
