#!/usr/bin/env bash
set -uo pipefail

readonly DEBUG="${DEBUG:-0}"
if [[ ${DEBUG} -eq 1 ]]; then set -x; fi

readonly COLORED_OUTPUT="${COLORED_OUTPUT:-0}"
if [[ -t 1 ]] || [[ ${COLORED_OUTPUT} -eq 1 ]]; then
    readonly COLOR_WHITE="\033[0;37m"
    readonly COLOR_RED="\033[0;31m"
    readonly COLOR_GREEN="\033[0;32m"
    readonly COLOR_BLUE="\033[0;34m"
    readonly COLOR_YELLOW="\033[0;33m"
    readonly RESET_STYLE="\033[0m"
else
    readonly COLOR_WHITE=""
    readonly COLOR_RED=""
    readonly COLOR_GREEN=""
    readonly COLOR_BLUE=""
    readonly COLOR_YELLOW=""
    readonly RESET_STYLE=""
fi

readonly VERBOSITY="${VERBOSITY:-1}"
readonly HOST_UID="${HOST_UID:-$(id -u user)}"
readonly HOST_GID="${HOST_GID:-$(id -g user)}"
readonly WINE_DISABLE_EGL="${WINE_DISABLE_EGL:-0}"
readonly WINE_DISABLE_DXVK="${WINE_DISABLE_DXVK:-0}"
readonly XDG_SESSION_TYPE="${XDG_SESSION_TYPE:-x11}"
readonly CONTAINER_TOOL="${CONTAINER_TOOL:?}"
readonly ZWIFT_VOLUME="${ZWIFT_VOLUME:-}"

msgbox() {
    local type="${1:?}" # Type: info, ok, warning, error, debug
    local msg="${2:?}"  # Message: the message to display

    local timestamp=""
    [[ ${VERBOSITY} -ge 2 ]] && printf -v timestamp '%(%T)T|' -1

    case ${type} in
        info) [[ ${VERBOSITY} -ge 1 ]] && echo -e "${COLOR_BLUE}[${CONTAINER_TOOL}|${timestamp}*] ${msg}${RESET_STYLE}" ;;
        ok) echo -e "${COLOR_GREEN}[${CONTAINER_TOOL}|${timestamp}✓] ${msg}${RESET_STYLE}" ;;
        warning) echo -e "${COLOR_YELLOW}[${CONTAINER_TOOL}|${timestamp}!] ${msg}${RESET_STYLE}" ;;
        error) echo -e "${COLOR_RED}[${CONTAINER_TOOL}|${timestamp}✗] ${msg}${RESET_STYLE}" >&2 ;;
        debug) [[ ${VERBOSITY} -ge 3 ]] && echo -e "${COLOR_WHITE}[${CONTAINER_TOOL}|${timestamp}◉] ${msg}${RESET_STYLE}" ;;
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

is_user_root() {
    [[ ${EUID} -eq 0 ]]
}

############################
##### Print debug info #####

msgbox debug "Entrypoint script invoked with arguments: ${*:-none}"

actual_user="$(whoami)"
actual_uid="$(id -u "${actual_user}")"
actual_gid="$(id -g "${actual_user}")"

msgbox debug "Running as ${actual_user} (uid=${actual_uid}, gid=${actual_gid})"

#############################################
##### Remap container user to host user #####

remap_user() {
    # docker does not support remapping container user to host user out of the box

    if ! is_user_root; then
        msgbox error "Must be root to remap user"
        return 1
    fi

    if [[ ${CONTAINER_TOOL} != "docker" ]]; then
        msgbox error "User should only be remapped when using docker"
        return 1
    fi

    container_uid="$(id -u user)"
    container_gid="$(id -g user)"

    should_change_user_ids() {
        # ids should be updated if HOST_UID:HOST_GID is different from from user uid:gid
        # returns 0 if ids should be changed, 1 if not, so it can be used in an if

        local result=1

        if [[ ! ${HOST_UID} =~ ^[0-9]+$ ]]; then
            msgbox warning "Ignoring HOST_UID '${HOST_UID}' because it is not a number"
        elif [[ ${container_uid} -ne ${HOST_UID} ]]; then
            result=0
        fi

        if [[ ! ${HOST_GID} =~ ^[0-9]+$ ]]; then
            msgbox warning "Ignoring HOST_GID '${HOST_GID}' because it is not a number"
        elif [[ ${container_gid} -ne ${HOST_GID} ]]; then
            result=0
        fi

        return "${result}"
    }

    change_user_ids() {
        sudo usermod -ou "${HOST_UID}" user || return 1
        sudo groupmod -og "${HOST_GID}" user || return 1
    }

    if should_change_user_ids; then
        msgbox info "Changing user ids to ${HOST_UID}:${HOST_GID}"
        if change_user_ids; then
            msgbox ok "Changed user ids"
        else
            msgbox error "Failed to change user ids"
            return 1
        fi
    else
        msgbox info "Nothing to do, user ids are already ${HOST_UID}:${HOST_GID}"
    fi
}

if [[ ${1:-} == "--remap-user" ]]; then
    msgbox info "Remapping container user to host user"
    if remap_user; then
        msgbox ok "Remapped container user to host user"
        exit 0
    else
        msgbox error "Failed to remap container user to host user"
        exit 1
    fi
elif is_user_root; then
    msgbox error "Cannot run or install Zwift as root!"
    exit 1
fi

#####################################
##### Configure graphics driver #####

if [[ ${XDG_SESSION_TYPE} == "wayland" ]]; then
    msgbox info "Enabling native Wayland"
    unset DISPLAY # DISPLAY variable needs to be empty for wine to use native wayland
elif [[ ${WINE_DISABLE_EGL} -eq 1 ]]; then
    msgbox info "Disabling EGL (using GLX instead)"
    wine reg.exe add 'HKCU\Software\Wine\X11 Driver' /f /v UseEGL /d N > /dev/null 2>&1 || exit 1
elif nvidia_proprietary_driver; then
    msgbox info "Detected nvidia graphics, performing EGL vendor library workaround"
    export __EGL_VENDOR_LIBRARY_FILENAMES=""
else
    msgbox debug "Using X11 with EGL on non-nvidia system"
fi

if [[ ${WINE_DISABLE_DXVK} -eq 1 ]]; then
    msgbox info "Using wined3d for Direct3D"
    export WINEDLLOVERRIDES="${WINEDLLOVERRIDES:+${WINEDLLOVERRIDES};}d3d8,d3d9,d3d10core,d3d11,dxgi=b"
else
    msgbox info "Using DXVK for Direct3D"
fi

#########################################
##### Launch update or start script #####

declare -a startup_cmd=()

if [[ ${1:-} == "--install" ]] || [[ ${1:-} == "--update" ]]; then
    startup_cmd=(/bin/update_zwift.sh "${1:-}")
else
    startup_cmd=(/bin/run_zwift.sh)
fi

"${startup_cmd[@]}"
