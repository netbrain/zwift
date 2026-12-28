# shellcheck shell=bash

#####################
##### Functions #####

command_exists() {
    local cmd="${1:?}"
    local cmd_path
    cmd_path="$(command -v "${cmd}" 2> /dev/null)" && [[ -x ${cmd_path} ]]
}

nvidia_proprietary_driver() {
    local nvidia_gpus
    command_exists nvidia-smi && nvidia_gpus="$(nvidia-smi -L)" && [[ -n ${nvidia_gpus} ]]
}

find_container_tool() {
    local container_tool="${1:-}"
    if [[ -n ${container_tool} ]]; then
        if [[ ${container_tool} != "podman" ]] && [[ ${container_tool} != "docker" ]]; then
            return 1
        elif ! command_exists "${container_tool}"; then
            return 1
        else
            echo "${container_tool}"
        fi
    elif command_exists podman; then
        echo "podman"
    elif command_exists docker; then
        echo "docker"
    else
        return 1
    fi
}

report_container_tool_found() {
    local container_tool="${1:?}"
    msgbox ok "Found container tool: ${container_tool} ($(${container_tool} --version || true))"
}

report_container_tool_not_found() {
    local container_tool="${1:-}"
    if [[ -n ${container_tool} ]]; then
        msgbox error "Container tool ${container_tool} not found!"
    else
        msgbox error "No container tool found!"
    fi
    msgbox error "  • To install podman, see: https://podman.io/docs/installation#installing-on-linux"
    msgbox error "  • To install docker, see: https://docs.docker.com/engine/install/"
}
