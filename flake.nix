{
  description = "A terminal UI for the just command runner, written in Blood";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      forEachSystem = f: nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ]
        (system: f (import nixpkgs { inherit system; overlays = [ self.overlays.default ]; }));
    in
    {
      overlays.default = final: _: {
        lazyjust = final.callPackage ./nix/package.nix {
          blood = final.callPackage ./nix/blood.nix { };
          bloodClang = final.callPackage ./nix/clang.nix { };
        };
      };

      packages = forEachSystem (pkgs: {
        default = pkgs.lazyjust;
        inherit (pkgs) lazyjust;
      });

      # Building it runs the tests too.
      checks = forEachSystem (pkgs: { inherit (pkgs) lazyjust; });

      devShells = forEachSystem (pkgs: {
        default = pkgs.mkShellNoCC {
          packages = [
            (pkgs.callPackage ./nix/blood.nix { })
            pkgs.just
            pkgs.lld
            pkgs.python3
          ];
          BLOOD_CC = "${pkgs.callPackage ./nix/clang.nix { }}/bin/clang";
        };
      });
    };
}
