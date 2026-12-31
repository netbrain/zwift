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
        toml-cli

        # Rust
        rustup
        pkgsCross.mingw-msvcrt-x86_64.stdenv.cc
      ];

      devToolsEnv = pkgs.buildEnv {
        name = "netbrain-zwift-dev-tools";
        paths = devTools;
      };

      zwift-container = import ./src/nix/zwift-container-package.nix { inherit pkgs; };
      nixosModule = import ./src/nix/module.nix;
    in
    {
      nixosModules = {
        zwift = nixosModule;
        default = nixosModule;
      };

      devShells.${system}.default = pkgs.mkShell {
        packages = devTools;
        CARGO_TARGET_X86_64_PC_WINDOWS_GNU_RUSTFLAGS = "-L native=${pkgs.pkgsCross.mingw-msvcrt-x86_64.windows.pthreads}/lib";
      };

      packages.${system} = {
        inherit zwift-container;
        devtools = devToolsEnv;
        default = zwift-container;
      };
    };
}
