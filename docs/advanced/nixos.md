---
title: NixOS
parent: Advanced
nav_order: 2
---

# NixOS

## Installation

To use the NixOS module, configure your flake.nix:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    zwift.url = "github:netbrain/zwift";
  };

  outputs = { nixpkgs, zwift, ... }: {
    nixosConfigurations."«hostname»" = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [ zwift.nixosModules.zwift ./configuration.nix ];
    };
  };
}
```

## Configuration

Then enable and configure the module in your NixOS configuration. The configuration options are written analog to the
environment variables in camelCase.

The `backend` option selects the backend: `container` (default) runs Zwift in a container, `fhs` runs Zwift
natively with Wine in an FHS environment. For the container backend, the `containerTool` option selects the
container runtime: `podman` (default) or `docker`.

### Container backend

```nix
{
  programs.zwift = {
    # Enable the zwift module and install required dependencies
    enable = true;
    # Backend to run zwift: "container" or "fhs"
    backend = "container";
    # Container tool to run zwift (e.g., "podman" or "docker")
    containerTool = "podman";
    # The Docker image to use for zwift
    image = "docker.io/netbrain/zwift";
    # The zwift game version to run
    version = "1.67.0";
    # If true, update after launching Zwift
    deferredUpdate = false;
    # If true, skip new version check
    dontUpdate = false;
    # If true, don't clean up previous images after pulling
    dontClean = false;
    # If true, print the container run command and exit
    dryRun = false;
    # If set, launch container with "-it --entrypoint bash" for debugging
    interactive = false;
    # Extra args passed to docker/podman (e.g. "--cpus=1.5")
    containerExtraArgs = "";
    # Zwift account username (email address)
    zwiftUsername = "user@example.com";
    # Zwift account password
    zwiftPassword = "xxxx";
    # Directory to store zwift workout files
    zwiftWorkoutDir = "/var/lib/zwift/workouts";
    # Directory to store zwift activity files
    zwiftActivityDir = "/var/lib/zwift/activities";
    # Directory to store zwift log files
    zwiftLogDir = "/var/lib/zwift/logs";
    # Directory to store zwift screenshots
    zwiftScreenshotsDir = "/var/lib/zwift/screenshots";
    # Use custom graphics profiles if true
    zwiftOverrideGraphics = false;
    # Override the game resolution (e.g. "1920x1080")
    zwiftOverrideResolution = "";
    # Run zwift in the foreground (set true for foreground mode)
    zwiftFg = false;
    # Disable Linux GameMode if true
    zwiftNoGameMode = false;
    # Enable Wine's experimental Wayland support if using Wayland
    wineExperimentalWayland = false;
    # Use GLX instead of EGL for OpenGL in Wine
    wineDisableEgl = true;
    # Networking mode for the container ("bridge" is default)
    networking = "bridge";
    # GPU/device flags override (Docker: "--gpus=all", Podman/CDI: "--device=nvidia.com/gpu=all")
    vgaDeviceFlag = "--device=nvidia.com/gpu=all";
    # Enable debug output and verbose logging if true
    debug = false;
    # Verbosity level
    verbosity = "1";
    # If set, run container in privileged mode ("--privileged --security-opt label=disable")
    privilegedContainer = false;
    # If set to false, allow the container access to host bluetooth
    disableBluetooth = false;
  };
}
```

### FHS backend

```nix
{
  programs.zwift = {
    # Enable the zwift module and install required dependencies
    enable = true;
    # Run zwift natively with Wine in an FHS environment
    backend = "fhs";
    # Custom Wine prefix, defaults to ~/.wine-zwift
    winePrefix = "/home/example/.wine-zwift";
    # Enable debug output if true
    debug = false;
    # Verbosity level
    verbosity = "1";
  };
}
```

## Firewall

You may need to adjust your firewall settings to allow multicast traffic for device (needed to communicate to the
companion app as well as to access the Wahoo trainer and Zwift click devices).

```nix
networking = {
  firewall = {
    allowedUDPPorts = [3022 3024];
    allowedTCPPorts = [21587 21588];
  };
};
```

## `xhost`

If `programs.zwift.wineExperimentalWayland` is `false`, the program invokes the `xhost` command. It can be installed system-wide
with:

```nix
environment.systemPackages = with pkgs; [ xhost ];
```

or per user:

```nix
users.users.<username>.packages = with pkgs; [ xhost ];
```

## Nvidia Graphics Card

As mentioned in [Prerequisites](../../getting-started/prerequisites#additional-dependencies-for-nvidia-graphics-cards),
`nvidia-container-toolkit` is required to render Zwift with Nvidia GPU. Enable it with:

```nix
hardware.nvidia-container-toolkit.enable = true;
```

Your mileage may vary with Wine's experimental Wayland support. If the GPU render doesn't work under Wayland, set
`wineExperimentalWayland` to `false`.
