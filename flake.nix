{
  description = "T3 Code pour NixOS, repackagé depuis le .deb officiel (github.com/pingdotgg/t3code)";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      packages.${system}.default = pkgs.callPackage ./package.nix { };
      overlays.default = final: _: { t3code = final.callPackage ./package.nix { }; };

      # Outils de scripts/update.sh.
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [ curl jq ];
      };
    };
}
