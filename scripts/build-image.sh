#!/usr/bin/env bash
set -uo pipefail

readonly DEBUG="${DEBUG:-0}"
if [[ ${DEBUG} -eq 1 ]]; then set -x; fi

if [[ -t 1 ]]; then
    readonly COLORED_OUTPUT_SUPPORTED="1"
    readonly COLOR_WHITE="\033[0;37m"
    readonly COLOR_RED="\033[0;31m"
    readonly COLOR_GREEN="\033[0;32m"
    readonly COLOR_BLUE="\033[0;34m"
    readonly COLOR_YELLOW="\033[0;33m"
    readonly STYLE_BOLD="\033[1m"
    readonly STYLE_UNDERLINE="\033[4m"
    readonly RESET_STYLE="\033[0m"
else
    readonly COLORED_OUTPUT_SUPPORTED="0"
    readonly COLOR_WHITE=""
    readonly COLOR_RED=""
    readonly COLOR_GREEN=""
    readonly COLOR_BLUE=""
    readonly COLOR_YELLOW=""
    readonly STYLE_BOLD=""
    readonly STYLE_UNDERLINE=""
    readonly RESET_STYLE=""
fi

readonly VERBOSITY="${VERBOSITY:-1}"

msgbox() {
    local type="${1:?}" # Type: info, ok, warning, error, debug
    local msg="${2:?}"  # Message: the message to display

    local timestamp=""
    [[ ${VERBOSITY} -ge 2 ]] && printf -v timestamp '%(%T)T|' -1

    case ${type} in
        info) [[ ${VERBOSITY} -ge 1 ]] && echo -e "${COLOR_BLUE}[${timestamp}*] ${msg}${RESET_STYLE}" ;;
        ok) echo -e "${COLOR_GREEN}[${timestamp}✓] ${msg}${RESET_STYLE}" ;;
        warning) echo -e "${COLOR_YELLOW}[${timestamp}!] ${msg}${RESET_STYLE}" ;;
        error) echo -e "${COLOR_RED}[${timestamp}✗] ${msg}${RESET_STYLE}" >&2 ;;
        debug) [[ ${VERBOSITY} -ge 3 ]] && echo -e "${COLOR_WHITE}[${timestamp}◉] ${msg}${RESET_STYLE}" ;;
        *) echo "msgbox - unknown type ${type}" >&2 && exit 1 ;;
    esac
}

command_exists() {
    local cmd="${1:?}"
    local cmd_path
    cmd_path="$(command -v "${cmd}" 2> /dev/null)" && [[ -x ${cmd_path} ]]
}

nvidia_proprietary_driver() {
    local nvidia_gpus
    command_exists nvidia-smi && nvidia_gpus="$(nvidia-smi -L)" && [[ -n ${nvidia_gpus} ]]
}

echo -e "${COLOR_YELLOW}[!] ${STYLE_BOLD}Easily Zwift on linux!${RESET_STYLE}"
echo -e "${COLOR_YELLOW}[!] ${STYLE_UNDERLINE}https://github.com/netbrain/zwift${RESET_STYLE}"

msgbox info "Preparing to build Zwift image"

################################
##### Initialize variables #####

# Initialize system environment variables
readonly DISPLAY="${DISPLAY:-}"
readonly XAUTHORITY="${XAUTHORITY:-}"

# Initialize script constants
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null 2>&1 && pwd)"
readonly SCRIPT_DIR
readonly SOURCE_DIR="${SCRIPT_DIR}/../src/container"
readonly LAUNCHER_DIR="${SCRIPT_DIR}/../target/x86_64-pc-windows-gnu/release"
readonly LAUNCHER_EXE="${LAUNCHER_DIR}/ZwiftLauncher.exe"

# Initialize CONTAINER_TOOL: Use podman if available
msgbox info "Looking for container tool"
CONTAINER_TOOL="${CONTAINER_TOOL:-}"
if [[ -z ${CONTAINER_TOOL} ]]; then
    if command_exists podman; then
        CONTAINER_TOOL="podman"
    else
        CONTAINER_TOOL="docker"
    fi
fi
readonly CONTAINER_TOOL
if command_exists "${CONTAINER_TOOL}"; then
    msgbox ok "Found container tool: ${CONTAINER_TOOL} ($(${CONTAINER_TOOL} --version || true))"
else
    msgbox error "Container tool ${CONTAINER_TOOL} not found"
    msgbox error "  To install podman, see: https://podman.io/docs/installation#installing-on-linux"
    msgbox error "  To install docker, see: https://docs.docker.com/engine/install/"
    exit 1
fi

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
    container_args+=(
        -e HOST_UID="${UID}"
        -e HOST_GID="$(id -g)"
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
if ${CONTAINER_TOOL} build --build-context "launcher=${LAUNCHER_DIR}" -t "${BUILD_NAME}" "${SOURCE_DIR}"; then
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
