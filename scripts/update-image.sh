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
readonly SOURCE_DIR="${SCRIPT_DIR}/../src/container"
readonly LAUNCHER_DIR="${SCRIPT_DIR}/../target/x86_64-pc-windows-gnu/release"
readonly LAUNCHER_EXE="${LAUNCHER_DIR}/ZwiftLauncher.exe"
declare -A SCRIPTS_MAP=(
    ["/etc/pulse/client.conf"]="${SOURCE_DIR}/pulse-client.conf"
    ["/bin/entrypoint"]="${SOURCE_DIR}/entrypoint.sh"
    ["/bin/zwift-auth"]="${SOURCE_DIR}/zwift-auth.sh"
    ["/bin/update_zwift.sh"]="${SOURCE_DIR}/update_zwift.sh"
    ["/bin/run_zwift.sh"]="${SOURCE_DIR}/run_zwift.sh"
)
if [[ -f ${LAUNCHER_EXE} ]]; then
    msgbox debug "Found ZwiftLauncher.exe at ${LAUNCHER_EXE}"
    SCRIPTS_MAP["/bin/ZwiftLauncher.exe"]="${LAUNCHER_EXE}"
else
    msgbox info "ZwiftLauncher.exe not found, run ${SCRIPT_DIR}/build-launcher.sh to build it"
fi
readonly SCRIPTS_MAP

###################################
##### Update scripts in image #####

temp_dir=""
any_script_updated=0

cleanup() {
    trap - EXIT

    msgbox info "Checking for temporary container"
    if ${CONTAINER_TOOL} rm "${TEMP_CONTAINER_NAME}" > /dev/null 2>&1; then
        msgbox ok "Removed temporary container"
    else
        msgbox info "No temporary container to remove"
    fi

    if [[ -n ${temp_dir} ]] && [[ -d ${temp_dir} ]]; then
        msgbox info "Removing temporary directory"
        rm -rf -- "${temp_dir}" || true
    fi
}
trap cleanup EXIT

msgbox info "Creating temporary directory"
if temp_dir="$(mktemp -d "/tmp/${TEMP_CONTAINER_NAME}-XXXXXXXXXX")"; then
    msgbox ok "Created temporary directory"
    msgbox debug "Temporary directory: ${temp_dir}"
else
    msgbox error "Failed to create temporary directory"
    exit 1
fi

msgbox info "Creating temporary container to update image scripts"
if ${CONTAINER_TOOL} create --name "${TEMP_CONTAINER_NAME}" "${IMAGE}:${VERSION}"; then
    msgbox ok "Created temporary container"
    msgbox debug "Temporary container: ${TEMP_CONTAINER_NAME}"
else
    msgbox error "Failed to create temporary container"
    exit 1
fi

for container_path in "${!SCRIPTS_MAP[@]}"; do
    msgbox info "Checking if ${container_path} is up-to-date"
    host_path="${SCRIPTS_MAP[${container_path}]}"
    if ! ${CONTAINER_TOOL} cp "${TEMP_CONTAINER_NAME}:${container_path}" "${temp_dir}/container_script"; then
        msgbox error "Failed to copy ${container_path} from container to host"
        exit 1
    fi
    container_sum="$(sha256sum "${temp_dir}/container_script" | awk '{print $1}')"
    host_sum="$(sha256sum "${host_path}" | awk '{print $1}')"
    msgbox debug "Checksum: ${container_sum} (${TEMP_CONTAINER_NAME}:${container_path})"
    msgbox debug "Checksum: ${host_sum} (${host_path})"
    if [[ ${container_sum} == "${host_sum}" ]]; then
        msgbox ok "${container_path} in container is up-to-date"
        continue
    fi
    msgbox info "${container_path} is not up-to-date, updating script in container"
    if ${CONTAINER_TOOL} cp "${host_path}" "${TEMP_CONTAINER_NAME}:${container_path}"; then
        msgbox ok "Copied ${host_path} to ${container_path} in temporary container"
    else
        msgbox info "Failed to copy ${host_path} to ${container_path} in temporary container"
        exit 1
    fi
    any_script_updated=1
done

if [[ ${any_script_updated} -eq 1 ]]; then
    msgbox info "Some scripts were updated"
    msgbox info "Updating image with changes from temporary container"
    if ${CONTAINER_TOOL} commit "${TEMP_CONTAINER_NAME}" "${IMAGE}:${VERSION}"; then
        msgbox ok "Tagged Zwift container as ${IMAGE}:${VERSION}"
    else
        msgbox error "Failed to commit container changes to image"
        exit 1
    fi
else
    msgbox ok "Scripts in ${IMAGE}:${VERSION} are already up-to-date"
fi

cleanup

########################
##### Launch Zwift #####

export IMAGE
export VERSION
export DONT_UPDATE=1
export ZWIFT_FG=1

"${SOURCE_DIR}/zwift.sh" "${@}"
