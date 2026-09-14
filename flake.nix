{
  description = "Easily zwift on linux";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { nixpkgs, self }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      devTools = with pkgs; [
        # Bash
        shellcheck
        shfmt

        # Nix
        nil
        nixfmt
        nixfmt-tree

        # Docker
        hadolint

        # Markdown
        markdownlint-cli2
        cspell

        # Documentation (Jekyll)
        ruby

        # Container runtime
        podman

        # GitHub
        dependabot-cli
        gh
        jactionlint

        # YAML
        yamllint

        # Utilities
        curl
        jq
      ];

      devToolsEnv = pkgs.buildEnv {
        name = "netbrain-zwift-dev-tools";
        paths = devTools;
      };

      zwift-fhs = import ./nix/zwift-fhs-package.nix { inherit pkgs; };

      zwift-container = import ./nix/zwift-container-package.nix { inherit pkgs; };
      nixosModule = import ./nix/module.nix;
    in
    {
      nixosModules = {
        zwift = nixosModule;
        default = nixosModule;
      };

      devShells.${system}.default = pkgs.mkShell {
        packages = devTools;
      };

      packages.${system} = {
        inherit
          zwift-fhs
          zwift-container
          ;
        devtools = devToolsEnv;
        default = zwift-container;
      };
    };
}
