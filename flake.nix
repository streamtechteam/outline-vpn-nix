{
  description = "Outline VPN client for NixOS from the official Debian packages";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs = { self, nixpkgs }: {
    packages = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (system:
      let
        outline-client = nixpkgs.legacyPackages.${system}.callPackage ./package.nix { };
      in {
        inherit outline-client;
        default = outline-client;
      });

    nixosModules.default = import ./module.nix;
  };
}
