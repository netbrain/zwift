---
title: Development Environment
parent: Contributing
nav_order: 1
---

# Development Environment

This project provides two options for setting up a development environment with
all the linting and development tools used in CI.

## Option 1: Nix Flakes (Recommended)

[Nix flakes](https://nixos.wiki/wiki/Flakes) provide a reproducible development
environment that works on any Linux distribution.

### Prerequisites

- [Nix](https://nixos.org/download.html) with flakes enabled
- Optionally [direnv](https://direnv.net/) for automatic shell activation

#### Enabling Flakes

If you haven't enabled flakes, add this to `~/.config/nix/nix.conf`:

```ini
experimental-features = nix-command flakes
```

### Entering the Development Shell

#### With direnv (recommended)

```console
foo@bar:~$ direnv allow
```

#### One-time use (alternative)

```console
foo@bar:~$ nix develop
```

### Available Tools

The development shell includes all tools used in CI:

| Tool                | Purpose                         |
|---------------------|---------------------------------|
| `cargo`             | Rust compilation and linting    |
| `cspell`            | Spell checking                  |
| `dependabot`        | Dependabot CLI                  |
| `gh`                | GitHub CLI                      |
| `hadolint`          | Dockerfile linting              |
| `jactionlint`       | GitHub Actions workflow linting |
| `markdownlint-cli2` | Markdown linting                |
| `nil`               | Nix language diagnostics        |
| `nixfmt`            | Nix code formatting             |
| `podman`            | Container runtime               |
| `shellcheck`        | Bash script linting             |
| `shfmt`             | Bash script formatting          |
| `yamllint`          | YAML linting                    |

## Option 2: VS Code Devcontainer

If you use VS Code and prefer containers over Nix, a
[devcontainer](https://containers.dev/) configuration is included.

### Requirements

- [VS Code](https://code.visualstudio.com/)
- [Dev Containers extension](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers)
- Docker or Podman

### Getting Started

1. Open the project in VS Code
2. When prompted, click "Reopen in Container"
3. Or use the command palette: `Dev Containers: Reopen in Container`

The devcontainer includes:

- All tools provided by the nix flake [development shell](#available-tools)
- Docker-in-docker for building images
- VS Code extensions for real-time linting feedback

{: .note }
> When rebuilding the container, the old nix store volume needs to be removed first. Use `docker volume ls` to get the exact
> name and `docker volume rm` to remove it.
