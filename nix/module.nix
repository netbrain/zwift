{
  config,
  lib,
  options,
  pkgs,
  ...
}:
let
  cfg = config.programs.zwift;
  inherit (lib)
    mkEnableOption
    mkOption
    types
    mkIf
    ;

  wrapContainerPackage = args: import ./zwift-container-package.nix ({ inherit pkgs; } // args);
  wrapFhsPackage = args: import ./zwift-fhs-package.nix ({ inherit pkgs; } // args);

  isFhs = cfg.backend == "fhs";
  isUnset = name: options.programs.zwift.${name}.highestPrio == (lib.mkOptionDefault null).priority;

  containerOnly = [
    "containerTool"
    "image"
    "version"
    "deferredUpdate"
    "dontUpdate"
    "dontClean"
    "dryRun"
    "interactive"
    "containerExtraArgs"
    "networking"
    "vgaDeviceFlag"
    "privilegedContainer"
    "disableBluetooth"
    "zwiftUsername"
    "zwiftPassword"
    "zwiftWorkoutDir"
    "zwiftActivityDir"
    "zwiftLogDir"
    "zwiftScreenshotsDir"
    "zwiftOverrideGraphics"
    "zwiftOverrideResolution"
    "zwiftFg"
    "zwiftNoGameMode"
    "wineExperimentalWayland"
    "wineDisableEgl"
  ];

  fhsOnly = [ "winePrefix" ];
in
{
  options.programs.zwift = {
    enable = mkEnableOption "Zwift on Linux";

    backend = mkOption {
      type = types.enum [
        "container"
        "fhs"
      ];
      default = "container";
      description = ''
        How to run Zwift: "container" runs Zwift in a container, "fhs" runs
        Zwift natively with Wine in an FHS environment.
      '';
    };

    containerTool = mkOption {
      type = types.enum [
        "podman"
        "docker"
      ];
      default = "podman";
      description = ''How to run Zwift: "podman" or "docker".'';
    };

    image = mkOption {
      type = types.str;
      default = "";
      description = "Container image to use.";
    };

    version = mkOption {
      type = types.str;
      default = "";
      description = "Container image tag/version.";
    };

    deferredUpdate = mkOption {
      type = types.bool;
      default = false;
      description = "Update after launching Zwift.";
    };

    dontUpdate = mkOption {
      type = types.bool;
      default = false;
      description = "Skip version check.";
    };

    dontClean = mkOption {
      type = types.bool;
      default = false;
      description = "Skip cleaning up the container after exit.";
    };

    dryRun = mkOption {
      type = types.bool;
      default = false;
      description = "Perform a dry run without actually starting Zwift.";
    };

    interactive = mkOption {
      type = types.bool;
      default = false;
      description = "Run the container interactively.";
    };

    containerExtraArgs = mkOption {
      type = types.str;
      default = "";
      description = "Extra arguments passed to the container runtime.";
    };

    networking = mkOption {
      type = types.str;
      default = "";
      description = "Container networking mode.";
    };

    vgaDeviceFlag = mkOption {
      type = types.str;
      default = "";
      description = "VGA device flag for container GPU passthrough.";
    };

    privilegedContainer = mkOption {
      type = types.bool;
      default = false;
      description = "Run the container in privileged mode.";
    };

    disableBluetooth = mkOption {
      type = types.bool;
      default = true;
      description = "Do not allow the container to access host bluetooth.";
    };

    zwiftUsername = mkOption {
      type = types.str;
      default = "";
      description = "Zwift account email for automatic login.";
    };

    zwiftPassword = mkOption {
      type = types.str;
      default = "";
      description = ''
        Zwift account password for automatic login.
        Consider using a secrets management solution instead of storing passwords in your config.
      '';
    };

    zwiftWorkoutDir = mkOption {
      type = types.str;
      default = "";
      description = "Custom directory for Zwift workouts.";
    };

    zwiftActivityDir = mkOption {
      type = types.str;
      default = "";
      description = "Custom directory for Zwift activities.";
    };

    zwiftLogDir = mkOption {
      type = types.str;
      default = "";
      description = "Custom directory for Zwift logs.";
    };

    zwiftScreenshotsDir = mkOption {
      type = types.str;
      default = "";
      description = "Custom directory for Zwift screenshots.";
    };

    zwiftOverrideGraphics = mkOption {
      type = types.bool;
      default = false;
      description = "Use custom graphics configuration.";
    };

    zwiftOverrideResolution = mkOption {
      type = types.str;
      default = "";
      example = "1920x1080";
      description = "Override the Zwift display resolution.";
    };

    zwiftFg = mkOption {
      type = types.bool;
      default = false;
      description = "Run Zwift in foreground mode.";
    };

    zwiftNoGameMode = mkOption {
      type = types.bool;
      default = false;
      description = ''
        Disable GameMode integration.
        Note that GameMode is currently not supported with backend = "fhs".
      '';
    };

    wineExperimentalWayland = mkOption {
      type = types.bool;
      default = false;
      description = "Enable experimental Wayland support in Wine.";
    };

    wineDisableEgl = mkOption {
      type = types.bool;
      default = false;
      description = "Use GLX instead of EGL in Wine.";
    };

    winePrefix = mkOption {
      type = types.str;
      default = "";
      description = ''
        Custom Wine prefix directory. Defaults to ~/.wine-zwift if not specified.
      '';
    };

    debug = mkOption {
      type = types.bool;
      default = false;
      description = "Enable debug output.";
    };

    verbosity = mkOption {
      type = types.enum [
        "0"
        "1"
        "2"
        "3"
      ];
      default = "1";
      description = "Verbosity level.";
    };
  };

  config = mkIf cfg.enable {
    assertions =
      map (name: {
        assertion = !isFhs || isUnset name;
        message = "programs.zwift.${name} is not supported with backend = \"fhs\".";
      }) containerOnly
      ++ map (name: {
        assertion = isFhs || isUnset name;
        message = "programs.zwift.${name} is only supported with backend = \"fhs\".";
      }) fhsOnly;

    virtualisation.podman.enable = lib.mkDefault (cfg.backend == "container" && cfg.containerTool == "podman");
    virtualisation.docker.enable = lib.mkDefault (cfg.backend == "container" && cfg.containerTool == "docker");

    environment.systemPackages =
      if isFhs then
        [
          (wrapFhsPackage {
            inherit (cfg) winePrefix;
            debug = if cfg.debug then "1" else "";
            verbosity = cfg.verbosity;
          })
        ]
      else
        [
          (wrapContainerPackage {
            inherit (cfg)
              image
              containerTool
              containerExtraArgs
              zwiftUsername
              zwiftPassword
              zwiftWorkoutDir
              zwiftActivityDir
              zwiftLogDir
              zwiftScreenshotsDir
              zwiftOverrideResolution
              networking
              vgaDeviceFlag
              verbosity
              ;
            tag = cfg.version;
            deferredUpdate = if cfg.deferredUpdate then "1" else "";
            dontUpdate = if cfg.dontUpdate then "1" else "";
            dontClean = if cfg.dontClean then "1" else "";
            dryRun = if cfg.dryRun then "1" else "";
            interactive = if cfg.interactive then "1" else "";
            zwiftOverrideGraphics = if cfg.zwiftOverrideGraphics then "1" else "";
            zwiftFg = if cfg.zwiftFg then "1" else "";
            zwiftNoGameMode = if cfg.zwiftNoGameMode then "1" else "";
            wineExperimentalWayland = if cfg.wineExperimentalWayland then "1" else "";
            wineDisableEgl = if cfg.wineDisableEgl then "1" else "";
            debug = if cfg.debug then "1" else "";
            privilegedContainer = if cfg.privilegedContainer then "1" else "";
            disableBluetooth = if cfg.disableBluetooth then "1" else "";
          })
        ];
  };
}
