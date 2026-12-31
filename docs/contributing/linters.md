---
title: Running Linters
parent: Development Environment
nav_order: 2
---

# Linters

Run these before submitting a PR to catch issues early.

## Automatically run all Linters

To automatically run all the linters, use

```console
foo@bar:~$ ./scripts/run-linters.sh
```

## Running a specific Linter

### Bash scripts

```console
foo@bar:~$ find . -path ./.git -prune -o -name "*.sh" -exec shellcheck {} +
foo@bar:~$ shfmt -d .
```

### Dockerfile

```console
foo@bar:~$ hadolint src/container/Dockerfile
foo@bar:~$ docker buildx build --build-context launcher=. --call check src/container/
```

### GitHub Actions

```console
foo@bar:~$ jactionlint
```

### Markdown

```console
foo@bar:~$ markdownlint-cli2
foo@bar:~$ cspell
```

### Nix files

```console
foo@bar:~$ nil diagnostics -- *.nix
foo@bar:~$ treefmt -f nixfmt --ci
```

### Rust

```console
foo@bar:~$ cargo check --profile dev
foo@bar:~$ cargo check --profile release
```

### YAML

```console
foo@bar:~$ yamllint .
```
