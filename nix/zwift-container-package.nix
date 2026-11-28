{
  pkgs,
  image ? "",
  tag ? "",
  deferredUpdate ? "",
  dontUpdate ? "",
  dontClean ? "",
  dryRun ? "",
  interactive ? "",
  containerTool ? "",
  containerExtraArgs ? "",
  zwiftUsername ? "",
  zwiftPassword ? "",
  zwiftWorkoutDir ? "",
  zwiftActivityDir ? "",
  zwiftLogDir ? "",
  zwiftScreenshotsDir ? "",
  zwiftOverrideGraphics ? "",
  zwiftOverrideResolution ? "",
  zwiftFg ? "",
  zwiftNoGameMode ? "",
  zwiftNoVideoCapture ? "",
  wineExperimentalWayland ? "",
  wineDisableEgl ? "",
  networking ? "",
  vgaDeviceFlag ? "",
  debug ? "",
  verbosity ? "",
  privilegedContainer ? "",
  disableBluetooth ? "",
}:
let
  common = import ./zwift-common.nix { inherit pkgs; };
  nixosRun = pkgs.writeShellScript "zwift-nixos.sh" ''
    ${pkgs.lib.optionalString (image != "") "export IMAGE='${image}'"}
    ${pkgs.lib.optionalString (tag != "") "export VERSION='${tag}'"}
    ${pkgs.lib.optionalString (deferredUpdate != "") "export DEFERRED_UPDATE=${deferredUpdate}"}
    ${pkgs.lib.optionalString (dontUpdate != "") "export DONT_UPDATE=${dontUpdate}"}
    ${pkgs.lib.optionalString (dontClean != "") "export DONT_CLEAN=${dontClean}"}
    ${pkgs.lib.optionalString (dryRun != "") "export DRYRUN=${dryRun}"}
    ${pkgs.lib.optionalString (interactive != "") "export INTERACTIVE=${interactive}"}
    ${pkgs.lib.optionalString (containerTool != "") "export CONTAINER_TOOL='${containerTool}'"}
    ${pkgs.lib.optionalString (
      containerExtraArgs != ""
    ) "export CONTAINER_EXTRA_ARGS='${containerExtraArgs}'"}
    ${pkgs.lib.optionalString (zwiftUsername != "") "export ZWIFT_USERNAME='${zwiftUsername}'"}
    ${pkgs.lib.optionalString (zwiftPassword != "") "export ZWIFT_PASSWORD='${zwiftPassword}'"}
    ${pkgs.lib.optionalString (zwiftWorkoutDir != "") "export ZWIFT_WORKOUT_DIR='${zwiftWorkoutDir}'"}
    ${pkgs.lib.optionalString (
      zwiftActivityDir != ""
    ) "export ZWIFT_ACTIVITY_DIR='${zwiftActivityDir}'"}
    ${pkgs.lib.optionalString (zwiftLogDir != "") "export ZWIFT_LOG_DIR='${zwiftLogDir}'"}
    ${pkgs.lib.optionalString (
      zwiftScreenshotsDir != ""
    ) "export ZWIFT_SCREENSHOTS_DIR='${zwiftScreenshotsDir}'"}
    ${pkgs.lib.optionalString (
      zwiftOverrideGraphics != ""
    ) "export ZWIFT_OVERRIDE_GRAPHICS=${zwiftOverrideGraphics}"}
    ${pkgs.lib.optionalString (
      zwiftOverrideResolution != ""
    ) "export ZWIFT_OVERRIDE_RESOLUTION='${zwiftOverrideResolution}'"}
    ${pkgs.lib.optionalString (zwiftFg != "") "export ZWIFT_FG=${zwiftFg}"}
    ${pkgs.lib.optionalString (zwiftNoGameMode != "") "export ZWIFT_NO_GAMEMODE=${zwiftNoGameMode}"}
    ${pkgs.lib.optionalString (
      zwiftNoVideoCapture != ""
    ) "export ZWIFT_NO_VIDEO_CAPTURE=${zwiftNoVideoCapture}"}
    ${pkgs.lib.optionalString (
      wineExperimentalWayland != ""
    ) "export WINE_EXPERIMENTAL_WAYLAND=${wineExperimentalWayland}"}
    ${pkgs.lib.optionalString (wineDisableEgl != "") "export WINE_DISABLE_EGL=${wineDisableEgl}"}
    ${pkgs.lib.optionalString (networking != "") "export NETWORKING='${networking}'"}
    ${pkgs.lib.optionalString (debug != "") "export DEBUG=${debug}"}
    ${pkgs.lib.optionalString (verbosity != "") "export VERBOSITY='${verbosity}'"}
    ${pkgs.lib.optionalString (vgaDeviceFlag != "") "export VGA_DEVICE_FLAG='${vgaDeviceFlag}'"}
    ${pkgs.lib.optionalString (
      privilegedContainer != ""
    ) "export PRIVILEGED_CONTAINER=${privilegedContainer}"}
    ${pkgs.lib.optionalString (disableBluetooth != "") "export DISABLE_BLUETOOTH=${disableBluetooth}"}

    ${../src/zwift.sh}
  '';
in
pkgs.stdenv.mkDerivation {
  pname = "zwift";
  version = "0-unstable";

  dontUnpack = true;

  nativeBuildInputs = [ pkgs.copyDesktopItems ];

  installPhase = ''
    runHook preInstall
    install -Dm755 ${nixosRun} -T $out/bin/zwift
    install -Dm644 ${../bin/Zwift.svg} -T $out/share/icons/hicolor/scalable/apps/zwift.svg
    runHook postInstall
  '';

  desktopItems = [ common.desktopItem ];

  meta = common.makeMeta "Run Zwift on Linux using Docker/Podman containers";
}
