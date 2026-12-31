#!/usr/bin/env bash
set -uo pipefail

########################
##### Script setup #####

readonly DEBUG="${DEBUG:-0}"
if [[ ${DEBUG} -eq 1 ]]; then set -x; fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null 2>&1 && pwd)"
readonly SCRIPT_DIR

source "${SCRIPT_DIR}/lib-msgbox.sh"
source "${SCRIPT_DIR}/lib-utils.sh"

print_header "Preparing to build Zwift image"

################################
##### Initialize variables #####

# Initialize system environment variables
readonly DISPLAY="${DISPLAY:-}"
readonly XAUTHORITY="${XAUTHORITY:-}"

# Initialize script constants
readonly SOURCE_DIR="${SCRIPT_DIR}/../src"
readonly LAUNCHER_DIR="${SCRIPT_DIR}/../target/x86_64-pc-windows-gnu/release"
readonly LAUNCHER_EXE="${LAUNCHER_DIR}/ZwiftLauncher.exe"

# Initialize CONTAINER_TOOL
msgbox info "Looking for container tool"
CONTAINER_TOOL="${CONTAINER_TOOL:-}"
if container_tool="$(find_container_tool "${CONTAINER_TOOL}")"; then
    report_container_tool_found "${container_tool}"
    CONTAINER_TOOL="${container_tool}"
else
    report_container_tool_not_found "${CONTAINER_TOOL}"
    exit 1
fi
readonly CONTAINER_TOOL

# Container and image names
readonly TEMP_CONTAINER_NAME="zwift-build"
if [[ ${CONTAINER_TOOL} == "podman" ]]; then
    readonly BUILD_NAME="zwift"
    readonly IMAGE="localhost/zwift"
else
    readonly BUILD_NAME="netbrain/zwift"
    readonly IMAGE="netbrain/zwift"
fi
msgbox info "Image will be called ${IMAGE}"

# Check if ZwiftLauncher.exe has been built
if [[ -f ${LAUNCHER_EXE} ]]; then
    msgbox debug "Found ZwiftLauncher.exe at ${LAUNCHER_EXE}"
else
    msgbox error "ZwiftLauncher.exe not found, run ${SCRIPT_DIR}/build-launcher.sh to build it"
    exit 1
fi

###############################
##### Basic configuration #####

# Create array for build arguments
declare -a build_args=(
    --tag "${BUILD_NAME}"
    --build-context "launcher=${LAUNCHER_DIR}"
)

# Create array for container arguments
declare -a container_args=(
    -it
    --network bridge
    --name "${TEMP_CONTAINER_NAME}"
    --security-opt label=type:container_runtime_t
    --hostname "${HOSTNAME}"

    -e DEBUG="${DEBUG}"
    -e VERBOSITY="${VERBOSITY}"
    -e COLORED_OUTPUT="${COLORED_OUTPUT_SUPPORTED}"
    -e CONTAINER_TOOL="${CONTAINER_TOOL}"
    -e ZWIFT_PERMISSIVE_UPDATE=1
)

# Initialize user ids
if [[ ${CONTAINER_TOOL} == "podman" ]]; then
    container_args+=(--userns "keep-id:uid=1000,gid=1000")
else
    build_args+=(
        --build-arg USER_UID="${UID}"
        --build-arg USER_GID="$(id -g)"
    )
fi

# Configure window manager
msgbox info "Using X11 window manager"
# DISPLAY is [host]:displaynumber[.screennumber] but the X11 socket is named
# by the display number alone, so strip the host prefix and screen suffix.
x11_display="${DISPLAY#*:}"
x11_display="${x11_display%.*}"
if [[ -z ${DISPLAY} ]] || [[ ! -S /tmp/.X11-unix/X${x11_display} ]]; then
    msgbox error "X11 is not running!"
    exit 1
fi
container_args+=(
    -e DISPLAY="${DISPLAY}"
    -v /tmp/.X11-unix:/tmp/.X11-unix
)
if [[ -n ${XAUTHORITY} ]]; then
    container_args+=(
        -e XAUTHORITY="/tmp/.Xauthority"
        -v "${XAUTHORITY}:/tmp/.Xauthority"
    )
elif command_exists xhost && xhost +local: > /dev/null; then
    msgbox ok "Container X11 access provided through xhost"
else
    msgbox error "Container requires X11 access, but invoking xhost failed"
    exit 1
fi

# Check for proprietary nvidia driver and set correct device to use
if nvidia_proprietary_driver; then
    if [[ ${CONTAINER_TOOL} == "podman" ]]; then
        container_args+=(--device="nvidia.com/gpu=all")
    else
        container_args+=(--runtime=nvidia --gpus=all)
    fi
else
    container_args+=(--device="/dev/dri")
fi

#############################################
##### Build container and install Zwift #####

cleanup() {
    trap - EXIT
    msgbox info "Checking for temporary container"
    if ${CONTAINER_TOOL} container rm "${TEMP_CONTAINER_NAME}" > /dev/null 2>&1; then
        msgbox ok "Removed temporary container"
    else
        msgbox info "No temporary container to remove"
    fi
}
trap cleanup EXIT

msgbox info "Building image ${IMAGE}"
if ${CONTAINER_TOOL} build "${build_args[@]}" "${SOURCE_DIR}/container/"; then
    msgbox ok "Successfully built image ${IMAGE}"
else
    msgbox error "Failed to build image! 😭"
    exit 1
fi

msgbox info "Launching temporary container to install Zwift"
if ${CONTAINER_TOOL} run "${container_args[@]}" "${IMAGE}:latest" --install; then
    msgbox ok "Successfully installed Zwift in container"
else
    msgbox error "Failed to install Zwift in container! 😭"
    exit 1
fi

msgbox info "Updating image with changes from temporary container"
# Note: --change='ENTRYPOINT ["entrypoint"]' is needed because podman incorrectly clears the entrypoint when doing --change='CMD [""]'
if ${CONTAINER_TOOL} commit --change='CMD [""]' --change='ENTRYPOINT ["entrypoint"]' "${TEMP_CONTAINER_NAME}" "${BUILD_NAME}:latest"; then
    msgbox ok "Tagged ${TEMP_CONTAINER_NAME} container as ${IMAGE}:latest"
else
    msgbox error "Failed to commit container changes to image! 😭"
    exit 1
fi

cleanup

msgbox ok "Successfully created Zwift container image ${IMAGE}:latest! 🥳"

########################
##### Launch Zwift #####

export IMAGE
export DONT_UPDATE=1
export ZWIFT_FG=1

"${SOURCE_DIR}/zwift.sh" "${@}"
