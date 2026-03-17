#!/usr/bin/env bash
set -uo pipefail

readonly DEBUG="${DEBUG:-0}"
if [[ ${DEBUG} -eq 1 ]]; then set -x; fi

# Verbosity levels:
# - VERBOSITY=0 (ok, warning, error messages)
# - VERBOSITY=1 (default, also info messages)
# - VERBOSITY=2 (add timestamp to all messages)
# - VERBOSITY=3 (also debug messages)
VERBOSITY="${VERBOSITY:-1}" # updated after loading user config files

readonly USER_CONFIG_DIR="${HOME}/.config/zwift"
readonly WINE_USER_HOME="/home/user/.wine/drive_c/users/user"
readonly ZWIFT_VOLUME="/tmp/zwift-data" # WORKAROUND issue 366 (change to WINE_USER_HOME/AppData/Local/Zwift when fixed)
readonly ZWIFT_INSTALL_DIR="/home/user/.wine/drive_c/Program Files (x86)/Zwift"

if [[ -t 1 ]]; then
    readonly INTERACTIVE_TERMINAL="1"
    readonly COLOR_WHITE="\033[0;37m"
    readonly COLOR_RED="\033[0;31m"
    readonly COLOR_GREEN="\033[0;32m"
    readonly COLOR_BLUE="\033[0;34m"
    readonly COLOR_YELLOW="\033[0;33m"
    readonly STYLE_BOLD="\033[1m"
    readonly STYLE_UNDERLINE="\033[4m"
    readonly RESET_STYLE="\033[0m"
    readonly OVERWRITE_PREV_LINE="\033[1A\033[K"
else
    readonly INTERACTIVE_TERMINAL="0"
    readonly COLOR_WHITE=""
    readonly COLOR_RED=""
    readonly COLOR_GREEN=""
    readonly COLOR_BLUE=""
    readonly COLOR_YELLOW=""
    readonly STYLE_BOLD=""
    readonly STYLE_UNDERLINE=""
    readonly RESET_STYLE=""
    readonly OVERWRITE_PREV_LINE=""
fi

msgbox() {
    local type="${1:?}"    # Type: info, ok, warning, error, debug
    local msg="${2:?}"     # Message: the message to display
    local timeout="${3:-}" # Optional timeout: if explicitly set to 0, wait for user input to continue

    local timestamp=""
    update_timestamp() { [[ ${VERBOSITY} -ge 2 ]] && printf -v timestamp '%(%T)T|' -1; }
    update_timestamp

    case ${type} in
        info) [[ ${VERBOSITY} -ge 1 ]] && echo -e "${COLOR_BLUE}[${timestamp}*] ${msg}${RESET_STYLE}" ;;
        ok) echo -e "${COLOR_GREEN}[${timestamp}✓] ${msg}${RESET_STYLE}" ;;
        warning) echo -e "${COLOR_YELLOW}[${timestamp}!] ${msg}${RESET_STYLE}" ;;
        error) echo -e "${COLOR_RED}[${timestamp}✗] ${msg}${RESET_STYLE}" >&2 ;;
        debug) [[ ${VERBOSITY} -ge 3 ]] && echo -e "${COLOR_WHITE}[${timestamp}◉] ${msg}${RESET_STYLE}" ;;
        *) echo "msgbox - unknown type ${type}" >&2 && exit 1 ;;
    esac

    if [[ -n ${timeout} ]] && [[ ${INTERACTIVE_TERMINAL} -eq 1 ]]; then
        if [[ ${timeout} -gt 0 ]]; then
            while [[ ${timeout} -gt 0 ]]; do
                update_timestamp
                echo -e "${COLOR_BLUE}[${timestamp}*] Continuing in ${timeout} seconds...${RESET_STYLE}"
                sleep 1
                ((timeout--))
                [[ ${timeout} -gt 0 ]] && echo -ne "${OVERWRITE_PREV_LINE}"
            done
        else
            echo -ne "${COLOR_YELLOW}[${timestamp}*] ${STYLE_BOLD}${STYLE_UNDERLINE}Press any key to continue...${RESET_STYLE}"
            read -rsn1
            echo
        fi
    fi
}

is_array() {
    local variable_name="${1:?}"
    local array_regex="^declare -a"
    [[ "$(declare -p "${variable_name}")" =~ ${array_regex} ]]
}

command_exists() {
    local cmd="${1:?}"
    local cmd_path
    cmd_path="$(command -v "${cmd}" 2> /dev/null)" && [[ -x ${cmd_path} ]]
}

invoked_as_root() {
    [[ ${EUID} -eq 0 ]]
}

echo -e "${COLOR_YELLOW}[!] ${STYLE_BOLD}Easily Zwift on linux!${RESET_STYLE}"
echo -e "${COLOR_YELLOW}[!] ${STYLE_UNDERLINE}https://github.com/netbrain/zwift${RESET_STYLE}"

if invoked_as_root; then
    msgbox error "It is not supported to run the zwift script as root."
    exit 1
fi

msgbox info "Preparing to launch Zwift"

##################################################################
##### Load user configuration files and initialize variables #####

# Check for zwift configuration, sourced here
load_config_file() {
    local config_file="${1:?}"
    msgbox info "Looking for config file ${config_file}"
    if [[ -f ${config_file} ]]; then
        # shellcheck source=/dev/null
        if source "${config_file}"; then
            msgbox ok "Loaded ${config_file}"
        else
            msgbox error "Failed to load ${config_file}"
        fi
    fi
}
mkdir -p "${USER_CONFIG_DIR}"

# Rider profile selector, defaults to the login user. Unlike overriding USER,
# this keeps $USER intact, which rootless podman/crun need to resolve to a real
# account. Resolved before loading config files as it selects the rider config.
readonly ZWIFT_RIDER="${ZWIFT_RIDER:-${USER}}"

load_config_file "${USER_CONFIG_DIR}/config"
load_config_file "${USER_CONFIG_DIR}/${ZWIFT_RIDER}-config"

# Initialize system environment variables
readonly DBUS_SYSTEM_BUS_ADDRESS="${DBUS_SYSTEM_BUS_ADDRESS:-"unix:path=/var/run/dbus/system_bus_socket"}"
readonly DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-}"
readonly DISPLAY="${DISPLAY:-}"
readonly WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-}"
readonly XAUTHORITY="${XAUTHORITY:-}"
readonly XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/${UID}}"

# Initialize user configuration environment variables
readonly VERBOSITY="${VERBOSITY:-1}"
readonly IMAGE="${IMAGE:-docker.io/netbrain/zwift}"
readonly VERSION="${VERSION:-latest}"
readonly LATEST_SCRIPT_VERSION="master"
readonly SCRIPT_VERSION="${SCRIPT_VERSION:-${LATEST_SCRIPT_VERSION}}"
readonly DEFERRED_UPDATE="${DEFERRED_UPDATE:-0}"
readonly DONT_UPDATE="${DONT_UPDATE:-0}"
readonly DONT_CLEAN="${DONT_CLEAN:-0}"
readonly DRYRUN="${DRYRUN:-0}"
readonly INTERACTIVE="${INTERACTIVE:-0}"
readonly CONTAINER_EXTRA_ARGS="${CONTAINER_EXTRA_ARGS:-}"
readonly ZWIFT_USERNAME="${ZWIFT_USERNAME:-}"
readonly ZWIFT_PASSWORD="${ZWIFT_PASSWORD:-}"
readonly ZWIFT_WORKOUT_DIR="${ZWIFT_WORKOUT_DIR:-}"
readonly ZWIFT_ACTIVITY_DIR="${ZWIFT_ACTIVITY_DIR:-}"
readonly ZWIFT_LOG_DIR="${ZWIFT_LOG_DIR:-}"
readonly ZWIFT_SCREENSHOTS_DIR="${ZWIFT_SCREENSHOTS_DIR:-}"
readonly ZWIFT_OVERRIDE_GRAPHICS="${ZWIFT_OVERRIDE_GRAPHICS:-0}"
readonly ZWIFT_OVERRIDE_RESOLUTION="${ZWIFT_OVERRIDE_RESOLUTION:-}"
readonly ZWIFT_FG="${ZWIFT_FG:-0}"
readonly ZWIFT_NO_GAMEMODE="${ZWIFT_NO_GAMEMODE:-0}"
readonly WINE_EXPERIMENTAL_WAYLAND="${WINE_EXPERIMENTAL_WAYLAND:-0}"
readonly WINE_DISABLE_EGL="${WINE_DISABLE_EGL:-0}"
readonly WINE_DISABLE_DXVK="${WINE_DISABLE_DXVK:-1}"
readonly NETWORKING="${NETWORKING:-bridge}"
readonly VGA_DEVICE_FLAG="${VGA_DEVICE_FLAG:-}"
readonly PRIVILEGED_CONTAINER="${PRIVILEGED_CONTAINER:-0}"
readonly DISABLE_BLUETOOTH="${DISABLE_BLUETOOTH:-1}"

# No longer supported configuration environment variables
declare -A deprecated_options=(
    ["DONT_CHECK"]="DONT_CHECK is no longer supported, use DONT_UPDATE instead"
    ["DONT_PULL"]="DONT_PULL is no longer supported, use DONT_UPDATE instead"
    ["ZWIFT_UID"]="The ZWIFT_UID option has been removed, manually setting a user id is no longer supported"
    ["ZWIFT_GID"]="The ZWIFT_GID option has been removed, manually setting a group id is no longer supported"
)
deprecated_options_used=0
for deprecated_option in "${!deprecated_options[@]}"; do
    if [[ -n ${!deprecated_option:-} ]]; then
        msgbox error "${deprecated_options[${deprecated_option}]}"
        deprecated_options_used=1
    fi
done
if [[ ${deprecated_options_used} -eq 1 ]]; then
    msgbox error "One or more deprecated options are used, check variables! 😢" 10
    exit 1
fi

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

# Print all parameters
msgbox debug "Script was invoked with the following parameters:"
declare -a parameters_to_print
parameters_to_print=(
    DEBUG VERBOSITY CONTAINER_TOOL IMAGE VERSION SCRIPT_VERSION DEFERRED_UPDATE DONT_UPDATE DONT_CLEAN DRYRUN INTERACTIVE
    CONTAINER_EXTRA_ARGS ZWIFT_RIDER ZWIFT_USERNAME ZWIFT_PASSWORD ZWIFT_WORKOUT_DIR ZWIFT_ACTIVITY_DIR ZWIFT_LOG_DIR
    ZWIFT_SCREENSHOTS_DIR ZWIFT_OVERRIDE_GRAPHICS ZWIFT_OVERRIDE_RESOLUTION ZWIFT_FG ZWIFT_NO_GAMEMODE
    WINE_EXPERIMENTAL_WAYLAND WINE_DISABLE_EGL WINE_DISABLE_DXVK NETWORKING VGA_DEVICE_FLAG PRIVILEGED_CONTAINER
    DISABLE_BLUETOOTH DBUS_SESSION_BUS_ADDRESS DISPLAY WAYLAND_DISPLAY XAUTHORITY XDG_RUNTIME_DIR
)
for parameter_to_print in "${parameters_to_print[@]}"; do
    parameter_print_value="$(declare -p "${parameter_to_print}")"
    if [[ ${parameter_to_print} == "ZWIFT_USERNAME" ]] && [[ -n ${ZWIFT_USERNAME} ]]; then
        parameter_print_value="${parameter_print_value//ZWIFT_USERNAME=*/ZWIFT_USERNAME=\"💜💜💜💜💜💜\"}"
    fi
    if [[ ${parameter_to_print} == "ZWIFT_PASSWORD" ]] && [[ -n ${ZWIFT_PASSWORD} ]]; then
        parameter_print_value="${parameter_print_value//ZWIFT_PASSWORD=*/ZWIFT_PASSWORD=\"💜💜💜💜💜💜\"}"
    fi
    msgbox debug "  • ${parameter_print_value}"
done

########################################
##### Initialize cleanup exit trap #####

# To add a cleanup action, create a function and append the function name to the cleanup_actions array.
# Cleanup actions will be executed at script exit in the opposite order they were registered.

declare -a cleanup_actions=()

cleanup() {
    trap - EXIT

    local i
    local count="${#cleanup_actions[@]}"

    for i in $(seq $((count - 1)) -1 0); do
        msgbox debug "Invoking cleanup action ${cleanup_actions[i]}"
        "${cleanup_actions[i]}" || true
    done
}

trap cleanup EXIT

##################################################################
##### Update zwift.sh script and pull latest container image #####

# Check for updated zwift.sh by comparing checksums

check_script_up_to_date() {
    local remote_sum this_sum

    if ! remote_sum="$(curl -fsSL "https://raw.githubusercontent.com/netbrain/zwift/${SCRIPT_VERSION}/src/zwift.sh" | sha256sum | awk '{print $1}')"; then
        msgbox warning "Failed to check latest script version, assuming update is required"
        return 1
    fi

    this_sum="$(sha256sum "${0}" | awk '{print $1}')"

    [[ ${remote_sum} == "${this_sum}" ]]
}

upgrade_script() {
    installed_as_user() {
        [[ -O ${0} ]]
    }

    local install_script
    local install_cmd

    msgbox info "Downloading latest install script"
    if ! install_script="$(curl -fsSL https://raw.githubusercontent.com/netbrain/zwift/master/bin/install.sh)"; then
        msgbox error "Failed to download install script"
        return 1
    fi

    msgbox info "Running install script"

    install_cmd=(bash -c "${install_script}" -- --script-version="${SCRIPT_VERSION}" --auto-confirm)
    if ! installed_as_user; then
        install_cmd=(pkexec env PATH="${PATH}" "${install_cmd[@]}")
    fi

    if ! "${install_cmd[@]}"; then
        msgbox error "Install script failed"
        return 1
    fi
}

if [[ ${SCRIPT_VERSION} != "${LATEST_SCRIPT_VERSION}" ]]; then
    msgbox warning "Using zwift.sh version ${SCRIPT_VERSION} instead of latest"
fi

if [[ ${DONT_UPDATE} -ne 1 ]]; then
    msgbox info "Checking for updated zwift.sh"
    if check_script_up_to_date; then
        msgbox ok "You are running the latest zwift.sh 👏"
    elif [[ ${DRYRUN} -eq 1 ]]; then
        msgbox ok "DRYRUN: Newer zwift.sh script version is available!"
    elif [[ ${DEFERRED_UPDATE} -eq 1 ]]; then
        msgbox ok "DEFERRED_UPDATE: Newer zwift.sh script version is available and will be installed after Zwift has launched!"
    elif upgrade_script; then
        msgbox ok "Switching to new zwift.sh script"
        exec "${0}" "${@}"
    else
        msgbox error "Failed to upgrade script, continuing with old zwift.sh! 😔"
    fi
else
    msgbox warning "DONT_UPDATE: Not checking for new zwift.sh"
    msgbox warning "  Zwift may fail to launch if you are not using the latest zwift.sh script"
    # shellcheck disable=SC2016 # using a command as literal string on the next line
    msgbox warning '  To update manually, run: bash -c "$(curl -fsSL https://raw.githubusercontent.com/netbrain/zwift/master/bin/install.sh)"'
    msgbox warning "  To use a specific version of the script, it is recommended to set SCRIPT_VERSION=... instead"
fi

# Check for updated container image

pull_container_image() {
    msgbox info "Checking for updated container image"
    if [[ ${DRYRUN} -eq 1 ]]; then
        msgbox ok "DRYRUN: Skipping image pull"
        msgbox ok "  ${CONTAINER_TOOL} pull ${IMAGE}:${VERSION}"
    elif ${CONTAINER_TOOL} pull "${IMAGE}:${VERSION}"; then
        msgbox ok "Container image is up to date"
    else
        msgbox error "Failed to update container image"
    fi
}

if [[ "${IMAGE}:${VERSION}" != "docker.io/netbrain/zwift:latest" ]]; then
    msgbox warning "Using image ${IMAGE}:${VERSION} instead of docker.io/netbrain/zwift:latest"
fi

if [[ ${DONT_UPDATE} -ne 1 ]]; then
    if [[ ${DEFERRED_UPDATE} -eq 1 ]]; then
        msgbox ok "DEFERRED_UPDATE: ${IMAGE} will be pulled after Zwift has launched"
    else
        pull_container_image
    fi
else
    msgbox warning "DONT_UPDATE: Not checking for new container image"
    msgbox warning "  Zwift may fail to launch if you are not using the latest container image"
    msgbox warning "  To update manually, run: ${CONTAINER_TOOL} pull ${IMAGE}:${VERSION}"
    msgbox warning "  To use a specific version of the image, it is recommended to set VERSION=... instead"
fi

# Clean previous container images (if any)

cleanup_old_images() {
    msgbox info "Cleaning up old versions"

    # Collect old tags of the netbrain/zwift image
    declare -a old_images=()
    if images_output="$(${CONTAINER_TOOL} images --filter "reference=${IMAGE#docker.io/}" --filter "before=${IMAGE#docker.io/}:${VERSION}" --format '{{.ID}}')"; then
        [[ -n ${images_output} ]] && readarray -t old_images <<< "${images_output}"
    else
        msgbox warning "Failed to retrieve list of container images"
    fi

    # Collect dangling image layers
    declare -a dangling_layers=()
    if dangling_output="$(${CONTAINER_TOOL} images --filter "dangling=1" --format '{{.ID}}')"; then
        [[ -n ${dangling_output} ]] && readarray -t dangling_layers <<< "${dangling_output}"
    else
        msgbox warning "Failed to retrieve list of dangling image layers"
    fi

    # Remove collected old tags and dangling image layers
    msgbox info "Found ${#old_images[@]} old tags and ${#dangling_layers[@]} dangling image layers"
    if [[ ${#old_images[@]} -gt 0 ]] || [[ ${#dangling_layers[@]} -gt 0 ]]; then
        msgbox info "Removing old versions..."
        if [[ ${DRYRUN} -eq 1 ]]; then
            msgbox ok "DRYRUN: Skipping removal of old images"
            msgbox ok "  ${CONTAINER_TOOL} rmi ${old_images[*]} ${dangling_layers[*]}"
        elif ${CONTAINER_TOOL} rmi "${old_images[@]}" "${dangling_layers[@]}" > /dev/null; then
            msgbox ok "Removed old ${IMAGE} tags and dangling image layers"
        else
            msgbox warning "Failed to clean up old versions (they may be currently in use)"
        fi
    fi
}

if [[ ${DONT_CLEAN} -ne 1 ]] && [[ ${DONT_UPDATE} -ne 1 ]]; then
    cleanup_old_images
fi

container_image="${IMAGE}"
container_image_version="${VERSION}"

###############################
##### Basic configuration #####

# Create temporary file for container environment variables, automatically removed upon exit
if container_env_file="$(mktemp -q /tmp/zwift-container.env.XXXXXXXXXX)"; then
    msgbox info "Created temporary file for environment variables:"
    msgbox info "  ${container_env_file}"
    msgbox info "  This file will be removed automatically when the script exits"
    remove_container_env_file() { rm -f -- "${container_env_file}" && msgbox info "Removed temporary file ${container_env_file}"; }
    cleanup_actions+=(remove_container_env_file)
else
    msgbox error "Failed to create temporary file for environment variables"
    exit 1
fi

# Create array for container environment variables
declare -a container_env_vars
container_env_vars=(
    DEBUG="${DEBUG}"
    VERBOSITY="${VERBOSITY}"
    ZWIFT_VOLUME="${ZWIFT_VOLUME}"
    CONTAINER_TOOL="${CONTAINER_TOOL}"
    XDG_RUNTIME_DIR="/tmp"
)

# Create array for container arguments
declare -a container_args
container_args=(
    --rm
    --network "${NETWORKING}"
    --name "zwift-${ZWIFT_RIDER}"
    --hostname "${HOSTNAME}"
    --env-file "${container_env_file}"
    -v "zwift-${ZWIFT_RIDER}:${ZWIFT_VOLUME}"
)

# Create array for entrypoint arguments
declare -a entrypoint_args
entrypoint_args=()

###################################################
##### Forward arguments passed to this script #####

# Arguments before -- are forwarded to the container tool
# Arguments after -- are forwarded to the container entrypoint

dashes_found=0
for arg; do
    if [[ ${dashes_found} -eq 1 ]]; then
        entrypoint_args+=("${arg}")
    elif [[ ${arg} == "--" ]]; then
        dashes_found=1
    else
        container_args+=("${arg}")
    fi
done

#############################################
##### Remap container user to host user #####

image_repo_digest() {
    # Local images do not have a remote repository, will return non-zero

    local tag_name="${1:?}"

    ${CONTAINER_TOOL} inspect "${tag_name}" --format '{{index .RepoDigests 0}}' 2> /dev/null
}

image_digest_label() {
    local tag_name="${1:?}"

    ${CONTAINER_TOOL} inspect "${tag_name}" --format '{{index .Config.Labels "org.opencontainers.image.base.digest"}}' 2> /dev/null
}

remap_build_required() {
    local tag_name="${1:?}"

    local latest_image_digest
    if latest_image_digest="$(image_repo_digest "${IMAGE}:${VERSION}")"; then
        msgbox debug "Latest image digest is ${latest_image_digest}"
    else
        msgbox info "Failed to get ${IMAGE}:${VERSION} image repository digest, assuming rebuild is required"
        return 0
    fi

    local current_image_digest
    if current_image_digest="$(image_digest_label "${tag_name}")"; then
        msgbox debug "Base image digest is ${current_image_digest}"
    else
        msgbox info "Failed to get ${tag_name} base image digest, may not exist yet, assuming rebuild is required"
        return 0
    fi

    [[ ${current_image_digest} != "${latest_image_digest}" ]]
}

create_remap_dockerfile() {
    local user_uid="${1:?}"
    local user_gid="${2:?}"

    local image_digest
    if ! image_digest="$(image_repo_digest "${IMAGE}:${VERSION}")"; then
        image_digest="Unknown"
    fi

    echo "FROM ${IMAGE}:${VERSION}"
    echo "USER root"
    echo "RUN usermod -ou ${user_uid} user && groupmod -og ${user_gid} user"
    echo "USER user"
    echo 'ENTRYPOINT ["entrypoint"]'
    echo "LABEL org.opencontainers.image.base.digest=\"${image_digest}\""
}

build_remap_dockerfile() {
    local tag_name="${1:?}"
    local dockerfile="${2:?}"

    msgbox info "Building container image with remapped user"

    msgbox debug "Using dockerfile:"
    local dockerfile_lines line
    readarray -t dockerfile_lines <<< "${dockerfile}"
    for line in "${dockerfile_lines[@]}"; do
        msgbox debug "  ${line/\\/\\\\}"
    done

    if ${CONTAINER_TOOL} build -t "${tag_name}" - <<< "${dockerfile}"; then
        msgbox info "Created ${CONTAINER_TOOL} image ${tag_name}"
    else
        msgbox error "Failed to create ${CONTAINER_TOOL} image ${tag_name}"
        return 1
    fi
}

# Initialize user ids
# Keep host supplementary groups (e.g. video/render) so GPU devices stay accessible without --privileged.
host_uid="${UID}"
host_gid="$(id -g)"

if [[ ${CONTAINER_TOOL} == "podman" ]]; then
    # Podman has arguments to remap the user and keep the host user groups
    container_args+=(
        --userns "keep-id:uid=1000,gid=1000"
        --group-add keep-groups
    )
else
    # With docker we have to manually remap the container user to the host user

    container_image="netbrain/zwift"
    container_image_version="remapped_user_${host_uid}_${host_gid}"

    msgbox info "Remapping container user to host user"
    if remap_build_required "${container_image}:${container_image_version}"; then
        remap_dockerfile="$(create_remap_dockerfile "${host_uid}" "${host_gid}")"
        if build_remap_dockerfile "${container_image}:${container_image_version}" "${remap_dockerfile}"; then
            msgbox ok "Remapped container user to host user"
        else
            msgbox error "Failed to remap container user to host user"
            exit 1
        fi
    else
        msgbox ok "${container_image}:${container_image_version} is up to date"
    fi

    # Add the container user to the host user's groups
    for gid in $(id -G); do
        if [[ ${gid} != "${host_gid}" ]]; then
            container_args+=(--group-add "${gid}")
        fi
    done
fi

# Create the volume for the zwift documents directory if it does not already exist
if ! ${CONTAINER_TOOL} volume inspect "zwift-${ZWIFT_RIDER}" > /dev/null 2>&1; then
    msgbox info "Creating ${CONTAINER_TOOL} volume zwift-${ZWIFT_RIDER}"
    if ${CONTAINER_TOOL} volume create "zwift-${ZWIFT_RIDER}" > /dev/null 2>&1; then
        msgbox ok "Created volume zwift-${ZWIFT_RIDER}"
    else
        msgbox error "Failed to create volume zwift-${ZWIFT_RIDER}"
        exit 1
    fi
fi

volume_remap_required() {
    ${CONTAINER_TOOL} run --rm \
        -v "zwift-${ZWIFT_RIDER}:/tmp/zwift-data" \
        -it --entrypoint bash \
        "${container_image}:${container_image_version}" \
        -c "[[ ! -O /tmp/zwift-data ]] || [[ ! -G /tmp/zwift-data ]]"
}

remap_volume() {
    ${CONTAINER_TOOL} run --rm \
        --user root \
        -v "zwift-${ZWIFT_RIDER}:/tmp/zwift-data" \
        -it --entrypoint bash \
        "${container_image}:${container_image_version}" \
        -c "chown -R \"${host_uid}:${host_gid}\" /tmp/zwift-data"
}

# Docker: Remap volume to container user
# Necessary in two cases:
# - Volume was just created, owner will be root, remap required
# - End user changed user uid/gid, remap required
if [[ ${CONTAINER_TOOL} == "docker" ]] && volume_remap_required; then
    msgbox info "Updating owner of volume zwift-${ZWIFT_RIDER}"
    if remap_volume; then
        msgbox ok "Updated zwift-${ZWIFT_RIDER} volume owner to ${host_uid}:${host_gid}"
    else
        msgbox error "Failed to update zwift-${ZWIFT_RIDER} volume owner to ${host_uid}:${host_gid}"
        exit 1
    fi
fi

##############################################
##### User defined environment variables #####

# If a workout directory is specified then map to that directory.
if [[ -n ${ZWIFT_WORKOUT_DIR} ]]; then
    container_args+=(-v "${ZWIFT_WORKOUT_DIR}:${ZWIFT_VOLUME}/Workouts")
fi

# If an activity directory is specified then map to that directory.
if [[ -n ${ZWIFT_ACTIVITY_DIR} ]]; then
    container_args+=(-v "${ZWIFT_ACTIVITY_DIR}:${ZWIFT_VOLUME}/Activities")
fi

# If a log directory is specified then map to that directory.
if [[ -n ${ZWIFT_LOG_DIR} ]]; then
    container_args+=(-v "${ZWIFT_LOG_DIR}:${ZWIFT_VOLUME}/Logs")
fi

# If a screenshots directory is specified then map to that directory.
if [[ -n ${ZWIFT_SCREENSHOTS_DIR} ]]; then
    container_args+=(-v "${ZWIFT_SCREENSHOTS_DIR}:${WINE_USER_HOME}/Pictures/Zwift")
fi

# If overriding zwift graphics then map custom config to the graphics profiles.
if [[ ${ZWIFT_OVERRIDE_GRAPHICS} -eq 1 ]]; then
    zwift_graphics_config="${USER_CONFIG_DIR}/graphics.txt"

    # Check for rider specific graphics config file.
    zwift_user_graphics_config="${USER_CONFIG_DIR}/${ZWIFT_RIDER}-graphics.txt"
    if [[ -f ${zwift_user_graphics_config} ]]; then
        zwift_graphics_config="${zwift_user_graphics_config}"
    # Create graphics.txt file if it does not exist.
    elif [[ ! -f ${zwift_graphics_config} ]]; then
        {
            echo "res 1920x1080(0x)"
            echo "sres 2048x2048"
            echo "set gSSAO=1"
            echo "set gFXAA=1"
            echo "set gSunRays=1"
            echo "set gHeadlight=1"
            echo "set gFoliagePercent=1.0"
            echo "set gSimpleReflections=0"
            echo "set gLODBias=0"
            echo "set gShowFPS=0"
        } > "${zwift_graphics_config}"
        msgbox warning "Created ${zwift_graphics_config} with default values, edit this file to tweak the zwift graphics settings" 0
    fi

    # Override all zwift graphics profiles with the custom config file.
    msgbox info "Overriding zwift graphics profiles with ${zwift_graphics_config}"
    container_args+=(
        -v "${zwift_graphics_config}:${ZWIFT_INSTALL_DIR}/data/configs/basic.txt"
        -v "${zwift_graphics_config}:${ZWIFT_INSTALL_DIR}/data/configs/medium.txt"
        -v "${zwift_graphics_config}:${ZWIFT_INSTALL_DIR}/data/configs/high.txt"
        -v "${zwift_graphics_config}:${ZWIFT_INSTALL_DIR}/data/configs/ultra.txt"
    )
fi

# If custom resolution is requested, pass environment variable to container
if [[ -n ${ZWIFT_OVERRIDE_RESOLUTION} ]]; then
    container_env_vars+=(ZWIFT_OVERRIDE_RESOLUTION="${ZWIFT_OVERRIDE_RESOLUTION}")
fi

# Check if gamemode should be enabled
if [[ ${ZWIFT_NO_GAMEMODE} -eq 1 ]]; then
    container_env_vars+=(ZWIFT_NO_GAMEMODE="1")
elif command_exists gamemoded; then
    msgbox ok "Gamemode is installed, enabling gamemode for Zwift"
else
    msgbox info "Gamemode is not installed, disabling gamemode for Zwift"
    container_env_vars+=(ZWIFT_NO_GAMEMODE="1")
fi

# Interactive mode and run in foreground/background
if [[ ${INTERACTIVE} -eq 1 ]]; then
    container_env_vars+=(COLORED_OUTPUT="${INTERACTIVE_TERMINAL}")
    container_args+=(-it --entrypoint bash)
elif [[ ${ZWIFT_FG} -eq 1 ]]; then
    container_env_vars+=(COLORED_OUTPUT="${INTERACTIVE_TERMINAL}")
    [[ ${INTERACTIVE_TERMINAL} -eq 1 ]] && container_args+=(-it)
else
    container_env_vars+=(COLORED_OUTPUT="0")
    container_args+=(-d)
fi

# Tell container whether wine should use EGL or GLX
container_env_vars+=(WINE_DISABLE_EGL="${WINE_DISABLE_EGL}")

# Pass WINE_DISABLE_DXVK value
container_env_vars+=(WINE_DISABLE_DXVK="${WINE_DISABLE_DXVK}")

# Detect if SELinux is actively enforcing
is_selinux_active() {
    local enforcing
    command_exists getenforce && enforcing="$(getenforce)" && [[ ${enforcing} == "Enforcing" ]]
}

# Setup container security flags
if [[ ${PRIVILEGED_CONTAINER} -eq 1 ]]; then
    msgbox warning "PRIVILEGED_CONTAINER is set, running container in privileged mode"
    container_args+=(--privileged --security-opt label=disable)
elif is_selinux_active; then
    msgbox info "SELinux is active, using secure container flags"
    container_args+=(--security-opt label=type:container_runtime_t)
else
    # Privileged mode breaks rootless podman 5.x (the runtime cannot populate
    # /dev in a rootless user namespace) and is not needed for GPU access,
    # which is provided through CDI/--gpus/--device flags below.
    msgbox info "SELinux is not active, disabling container label separation"
    container_args+=(--security-opt label=disable)
fi

# Append extra arguments provided by user
if is_array "CONTAINER_EXTRA_ARGS"; then
    container_args+=("${CONTAINER_EXTRA_ARGS[@]}")
elif [[ -n ${CONTAINER_EXTRA_ARGS} ]]; then
    msgbox warning "CONTAINER_EXTRA_ARGS is defined as a string, it is recommended to use an array"
    read -ra extra_args <<< "${CONTAINER_EXTRA_ARGS}" && container_args+=("${extra_args[@]}")
fi

#####################################
##### Authentication parameters #####

# Lookup zwift password and create secret to pass to the container
# Note: can't use the docker secret store since it requires swarm
if [[ -n ${ZWIFT_USERNAME} ]]; then
    msgbox info "Looking up Zwift password for ${ZWIFT_USERNAME}"
    password_secret_name="zwift-password-${ZWIFT_USERNAME}"
    plaintext_password="${ZWIFT_PASSWORD}"

    # ZWIFT_PASSWORD not set, check if secret already exists or if password is stored in secret-tool
    has_password_secret=0
    if [[ -z ${plaintext_password} ]]; then
        if [[ ${CONTAINER_TOOL} == "podman" ]] && ${CONTAINER_TOOL} secret exists "${password_secret_name}"; then
            msgbox info "Password for ${ZWIFT_USERNAME} found in ${CONTAINER_TOOL} secret store"
            has_password_secret=1
        elif command_exists secret-tool; then
            msgbox info "Looking for password in secret-tool (application zwift username ${ZWIFT_USERNAME})"
            plaintext_password="$(secret-tool lookup application zwift username "${ZWIFT_USERNAME}")"
        fi
    fi

    # ZWIFT_PASSWORD set or found in secret-tool, create/update secret
    has_plaintext_password=0
    if [[ -n ${plaintext_password} ]]; then
        msgbox info "Password found for ${ZWIFT_USERNAME}"
        has_plaintext_password=1
        if [[ ${CONTAINER_TOOL} == "podman" ]]; then
            # we support podman 4.3+, podman secret create --replace only works in newer versions
            if ${CONTAINER_TOOL} secret exists "${password_secret_name}" && ${CONTAINER_TOOL} secret rm "${password_secret_name}"; then
                msgbox debug "Removed old password from ${CONTAINER_TOOL} secret store"
                has_password_secret=0
            fi
            if printf '%s' "${plaintext_password}" | ${CONTAINER_TOOL} secret create "${password_secret_name}" - > /dev/null; then
                msgbox info "Stored password in ${CONTAINER_TOOL} secret store"
                has_password_secret=1
            fi
        fi
        if [[ ${has_password_secret} -eq 0 ]]; then
            msgbox info "Could not create secret for password, using environment variable instead"
        fi
    fi

    # prefer passing secret, otherwise pass plaintext_password as plain text
    container_env_vars+=(ZWIFT_USERNAME="${ZWIFT_USERNAME}")
    if [[ ${has_password_secret} -eq 1 ]]; then
        container_args+=(--secret "${password_secret_name},type=env,target=ZWIFT_PASSWORD")
    elif [[ ${has_plaintext_password} -eq 1 ]]; then
        container_env_vars+=(ZWIFT_PASSWORD="${plaintext_password}")
    else
        msgbox info "No password found for ${ZWIFT_USERNAME}"
        msgbox info "  To avoid manually entering your Zwift password each time, you can either:"
        msgbox info "  1. Start Zwift using the command:"
        msgbox info '     ZWIFT_PASSWORD="hunter2" zwift'
        msgbox info "  2. Store your password securely in the secret store with the following command:"
        msgbox info "     secret-tool store --label \"Zwift password for ${ZWIFT_USERNAME}\" application zwift username ${ZWIFT_USERNAME}"
    fi
else
    msgbox warning "No Zwift credentials found..."
fi

###################################
##### Window manager settings #####

# Determine Window Manager

# XDG_SESSION_TYPE is either wayland, x11 or tty
# - On wayland, it is wayland
# - On xorg, it is x11
# - On tty, it is tty
# - On tty, manually starting x11 with xstart, it remains tty
# So we cannot rely on XDG_SESSION_TYPE to detect the window manager

is_wayland_supported() {
    [[ -n ${WAYLAND_DISPLAY} ]] && [[ -S ${XDG_RUNTIME_DIR}/${WAYLAND_DISPLAY} ]]
}

is_x11_supported() {
    # DISPLAY is [host]:displaynumber[.screennumber] but the X11 socket is named
    # by the display number alone, so strip the host prefix and screen suffix.
    local x11_display="${DISPLAY#*:}"
    x11_display="${x11_display%.*}"
    [[ -n ${DISPLAY} ]] && [[ -d /tmp/.X11-unix ]] && [[ -S /tmp/.X11-unix/X${x11_display} ]]
}

window_manager=""
if [[ ${WINE_EXPERIMENTAL_WAYLAND} -eq 1 ]]; then
    if is_wayland_supported; then
        window_manager="Wayland"
    else
        msgbox warning "WINE_EXPERIMENTAL_WAYLAND: Window manager is not Wayland, ignoring"
    fi
fi
if [[ -z ${window_manager} ]]; then
    if is_x11_supported; then
        if is_wayland_supported; then
            window_manager="XWayland"
        else
            window_manager="XOrg"
        fi
    elif is_wayland_supported; then
        window_manager="Wayland"
    else # no window manager, tty?
        msgbox error "No window manager found, neither Wayland nor X11 are supported"
        exit 1
    fi
fi

# Setup Flags for Window Managers

xhost_access_required=0
if [[ ${window_manager} == "Wayland" ]]; then
    msgbox warning "Using experimental native Wayland window manager!"

    container_env_vars+=(
        WAYLAND_DISPLAY="${WAYLAND_DISPLAY}"
        XDG_SESSION_TYPE="wayland"
    )
    container_args+=(-v "${XDG_RUNTIME_DIR}/${WAYLAND_DISPLAY}:/tmp/${WAYLAND_DISPLAY}")
elif [[ ${window_manager} == "XWayland" ]] || [[ ${window_manager} == "XOrg" ]]; then
    msgbox info "Using X11 window manager (${window_manager})"

    container_env_vars+=(
        DISPLAY="${DISPLAY}"
        XDG_SESSION_TYPE="x11"
    )
    container_args+=(-v /tmp/.X11-unix:/tmp/.X11-unix)

    if [[ -n ${XAUTHORITY} ]]; then
        container_env_vars+=(XAUTHORITY="/tmp/.Xauthority")
        container_args+=(-v "${XAUTHORITY}:/tmp/.Xauthority")
    else
        msgbox info "XAUTHORITY environment variable not set, container access to X11 needs to be granted with xhost"
        xhost_access_required=1
    fi
fi

####################################
##### Hardware driver settings #####

dbus_socket() {
    local socket_address="${1:?}"
    local socket_path=""
    if [[ ${socket_address} =~ ^unix:path=([^,]+) ]] && socket_path="${BASH_REMATCH[1]}" && [[ -S ${socket_path} ]]; then
        echo "${socket_path}"
        return 0
    fi
    return 1
}

# Allow container access to d-bus, required for gamemode
if dbus_session_socket="$(dbus_socket "${DBUS_SESSION_BUS_ADDRESS}")"; then
    container_env_vars+=(DBUS_SESSION_BUS_ADDRESS="unix:path=/tmp/dbus-session-bus")
    container_args+=(-v "${dbus_session_socket}:/tmp/dbus-session-bus")
else
    msgbox warning "D-bus session bus socket not found, gamemode may not work"
fi

# Configure bluetooth
if [[ ${DISABLE_BLUETOOTH} -eq 0 ]]; then
    if dbus_system_socket="$(dbus_socket "${DBUS_SYSTEM_BUS_ADDRESS}")"; then
        container_env_vars+=(DBUS_SYSTEM_BUS_ADDRESS="unix:path=/tmp/dbus-system-bus")
        container_args+=(
            --cap-add="NET_ADMIN"
            --cap-add="NET_RAW"
            -v "${dbus_system_socket}:/tmp/dbus-system-bus"
        )
    else
        msgbox warning "D-bus system bus socket not found, bluetooth may not work"
    fi
fi

# Configure sound driver
if [[ -S "${XDG_RUNTIME_DIR}/pulse/native" ]]; then
    container_env_vars+=(PULSE_SERVER="unix:/tmp/pulse/native")
    container_args+=(-v "${XDG_RUNTIME_DIR}/pulse:/tmp/pulse")
else
    msgbox warning "PulseAudio socket ${XDG_RUNTIME_DIR}/pulse/native not found — audio may not work (PipeWire-only system?)"
fi

# Check for proprietary nvidia driver and set correct device to use (respects existing VGA_DEVICE_FLAG)

nvidia_proprietary_driver() {
    local nvidia_gpus
    command_exists nvidia-smi && nvidia_gpus="$(nvidia-smi -L)" && [[ -n ${nvidia_gpus} ]]
}

if is_array "VGA_DEVICE_FLAG"; then
    container_args+=("${VGA_DEVICE_FLAG[@]}")
elif [[ -n ${VGA_DEVICE_FLAG} ]]; then
    msgbox warning "VGA_DEVICE_FLAG is defined as a string, it is recommended to use an array"
    read -ra vga_device_flags <<< "${VGA_DEVICE_FLAG}" && container_args+=("${vga_device_flags[@]}")
elif nvidia_proprietary_driver; then
    if [[ ${CONTAINER_TOOL} == "podman" ]]; then
        container_args+=(--device="nvidia.com/gpu=all")
    else
        container_args+=(--runtime=nvidia --gpus=all)
    fi
else
    container_args+=(--device="/dev/dri")
fi

###########################
##### Start container #####

declare -a container_command
container_command=("${CONTAINER_TOOL}" run "${container_args[@]}" "${container_image}:${container_image_version}" "${entrypoint_args[@]}")

# Print the exact command that would be executed

print_container_command() {
    local msg_type="${1:?}"

    msgbox "${msg_type}" "environment variables (${container_env_file}):"
    for env_var in "${container_env_vars[@]}"; do
        env_var="${env_var//\\/\\\\}"                                # escape backslashes
        env_var="${env_var//ZWIFT_USERNAME=*/ZWIFT_USERNAME=💜💜💜💜💜💜}" # redact username
        env_var="${env_var//ZWIFT_PASSWORD=*/ZWIFT_PASSWORD=💜💜💜💜💜💜}" # redact password
        msgbox "${msg_type}" "  • ${env_var}"
    done
    msgbox "${msg_type}" "${CONTAINER_TOOL} command:"
    msgbox "${msg_type}" "  $(printf '%q ' "${container_command[@]}")"
}

if [[ ${DRYRUN} -eq 1 ]]; then
    msgbox ok "DRYRUN:"
    print_container_command ok
    exit 0
else
    msgbox debug "Starting ${CONTAINER_TOOL} container with the following arguments:"
    print_container_command debug
fi

# Only write environment variables to file when needed
msgbox info "Writing environment variables to temporary file"
if printf '%s\n' "${container_env_vars[@]}" > "${container_env_file}"; then
    msgbox ok "Environment variables written to temporary file"
else
    msgbox error "Failed to write environment variables to temporary file"
    exit 1
fi

# Use xhost to allow container to access X11 if needed
if [[ ${xhost_access_required} -eq 1 ]]; then
    msgbox info "Invoking xhost"
    if command_exists xhost && xhost +local: > /dev/null; then
        msgbox ok "Container X11 access provided through xhost"
    else
        msgbox error "Container requires X11 access, but invoking xhost failed"
        exit 1
    fi
fi

# Launch Zwift!
msgbox info "Launching Zwift"
if "${container_command[@]}"; then
    if [[ ${INTERACTIVE} -eq 1 ]] || [[ ${ZWIFT_FG} -eq 1 ]]; then
        msgbox ok "Zwift container closed, exiting 🫡"
    else
        msgbox ok "Launched Zwift! 🚀"
    fi
else
    msgbox error "Failed to start Zwift, check variables! 😢" 10
    exit 1
fi

###########################
##### Deferred update #####

if [[ ${DEFERRED_UPDATE} -eq 1 ]] && [[ ${DONT_UPDATE} -ne 1 ]] && [[ ${DRYRUN} -ne 1 ]]; then
    msgbox info "DEFERRED_UPDATE: Updating script and pulling ${IMAGE} image"
    upgrade_script || msgbox error "Failed to upgrade script! 😔"
    pull_container_image
fi
