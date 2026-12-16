{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    zwift.url = "path:../..";
  };

  outputs =
    {
      self,
      nixpkgs,
      zwift,
      ...
    }:
    let
      system = "x86_64-linux";

      mkSystem =
        configuration:
        nixpkgs.lib.nixosSystem {
          inherit system;
          modules = [
            zwift.nixosModules.zwift
            configuration
          ];
        };

      containerSystem = mkSystem ./configuration.nix;
      fhsSystem = mkSystem ./configuration-fhs.nix;
    in
    {
      packages.${system} = {
        default = containerSystem.config.system.build.toplevel;
        fhs = fhsSystem.config.system.build.toplevel;
      };
    };
}
