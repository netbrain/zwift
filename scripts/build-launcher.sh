#!/usr/bin/env bash
set -uo pipefail

########################
##### Script setup #####

readonly DEBUG="${DEBUG:-0}"
if [[ ${DEBUG} -eq 1 ]]; then set -x; fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null 2>&1 && pwd)"
readonly SCRIPT_DIR

source "${SCRIPT_DIR}/lib-msgbox.sh"

print_header "Preparing to build ZwiftLauncher.exe"

###################################
##### Build ZwiftLauncher.exe #####

cd "${SCRIPT_DIR}/.." || exit 1

if cargo build --locked --release --bin ZwiftLauncher; then
    msgbox ok "Successfully built ZwiftLauncher.exe"
else
    msgbox error "Failed to build ZwiftLauncher.exe"
    exit 1
fi
