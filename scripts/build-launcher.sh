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

if rust_version="$(toml get -r rust-toolchain.toml toolchain.channel)"; then
    msgbox debug "Using Rust version ${rust_version}"
else
    msgbox error "Failed to retrieve Rust version from rust-toolchain.toml"
    exit 1
fi

if docker build \
    --file rust-build.Dockerfile \
    --build-arg "RUST_VERSION=${rust_version}" \
    --output type=local,dest=target/x86_64-pc-windows-gnu/release \
    .; then
    msgbox ok "Successfully built ZwiftLauncher.exe"
else
    msgbox error "Failed to build ZwiftLauncher.exe"
    exit 1
fi
