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

print_header "Preparing to update scripts in Zwift image"

################################
##### Initialize variables #####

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

# Initialize IMAGE and VERSION based on container tool
IMAGE="${IMAGE:-}"
if [[ -z ${IMAGE} ]]; then
    if [[ ${CONTAINER_TOOL} == "podman" ]]; then
        IMAGE="localhost/zwift"
    else
        IMAGE="netbrain/zwift"
    fi
fi
readonly IMAGE
readonly VERSION="${VERSION:-latest}"
msgbox info "Updating image ${IMAGE}:${VERSION}"

# Initialize script constants
readonly TEMP_CONTAINER_NAME="zwift-push"
readonly PROJECT_ROOT="${SCRIPT_DIR}/.."
readonly SOURCE_DIR="${PROJECT_ROOT}/src"
readonly LAUNCHER_DIR="${PROJECT_ROOT}/target/x86_64-pc-windows-gnu/release"
readonly LAUNCHER_EXE="${LAUNCHER_DIR}/ZwiftLauncher.exe"

# Check if ZwiftLauncher.exe has been built
if [[ -f ${LAUNCHER_EXE} ]]; then
    msgbox debug "Found ZwiftLauncher.exe at ${LAUNCHER_EXE}"
else
    msgbox error "ZwiftLauncher.exe not found, run ${SCRIPT_DIR}/build-launcher.sh to build it"
    exit 1
fi

declare -A SCRIPTS_MAP=(
    ["/etc/pulse/client.conf"]="${SOURCE_DIR}/container/pulse-client.conf"
    ["/bin/entrypoint"]="${SOURCE_DIR}/container/entrypoint.sh"
    ["/bin/zwift-auth"]="${SOURCE_DIR}/container/zwift-auth.sh"
    ["/bin/update_zwift.sh"]="${SOURCE_DIR}/container/update_zwift.sh"
    ["/bin/run_zwift.sh"]="${SOURCE_DIR}/container/run_zwift.sh"
    ["/bin/ZwiftLauncher.exe"]="${LAUNCHER_EXE}"
)
readonly SCRIPTS_MAP

##########################################
##### Update embedded files in image #####

cleanup() {
    trap - EXIT

    msgbox info "Checking for temporary container"
    if ${CONTAINER_TOOL} rm "${TEMP_CONTAINER_NAME}" > /dev/null 2>&1; then
        msgbox ok "Removed temporary container"
    else
        msgbox info "No temporary container to remove"
    fi
}
trap cleanup EXIT

msgbox info "Creating temporary container to update image scripts"
if ${CONTAINER_TOOL} create --name "${TEMP_CONTAINER_NAME}" "${IMAGE}:${VERSION}"; then
    msgbox ok "Created temporary container"
    msgbox debug "Temporary container: ${TEMP_CONTAINER_NAME}"
else
    msgbox error "Failed to create temporary container! 😭"
    exit 1
fi

msgbox info "Updating embedded files in ${IMAGE}:${VERSION}"
for container_path in "${!SCRIPTS_MAP[@]}"; do
    host_path="${SCRIPTS_MAP[${container_path}]}"
    if ${CONTAINER_TOOL} cp "${host_path}" "${TEMP_CONTAINER_NAME}:${container_path}"; then
        msgbox ok "Copied ${host_path#"${PROJECT_ROOT}"} to ${container_path} in temporary container"
    else
        msgbox error "Failed to copy ${host_path#"${PROJECT_ROOT}"} to ${container_path} in temporary container"
        exit 1
    fi
done

msgbox info "Updating image with changes from temporary container"
if ${CONTAINER_TOOL} commit "${TEMP_CONTAINER_NAME}" "${IMAGE}:${VERSION}"; then
    msgbox ok "Tagged Zwift container as ${IMAGE}:${VERSION}! 🥳"
else
    msgbox error "Failed to commit container changes to image! 😭"
    exit 1
fi

cleanup

########################
##### Launch Zwift #####

export IMAGE
export VERSION
export DONT_UPDATE=1
export ZWIFT_FG=1

"${SOURCE_DIR}/zwift.sh" "${@}"
