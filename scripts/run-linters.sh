#!/usr/bin/env bash
set -uo pipefail

########################
##### Script setup #####

readonly DEBUG="${DEBUG:-0}"
if [[ ${DEBUG} -eq 1 ]]; then set -x; fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null 2>&1 && pwd)"
readonly SCRIPT_DIR

source "${SCRIPT_DIR}/lib-msgbox.sh"

print_header "Preparing to run linters"

################################
##### Initialize variables #####

declare -A linters=(
    ["cargo check (dev)"]="cargo check --profile dev"
    ["cargo check (release)"]="cargo check --profile release"
    ["cspell"]="cspell"
    ["docker check"]="docker buildx build --build-context launcher=. --call check ${SCRIPT_DIR}/../src/container/"
    ["hadolint"]="hadolint ${SCRIPT_DIR}/../src/container/Dockerfile"
    ["jactionlint"]="jactionlint"
    ["markdownlint-cli2"]="markdownlint-cli2"
    ["nil"]="nil diagnostics -- *.nix"
    ["nixfmt"]="treefmt -f nixfmt --ci"
    ["shellcheck"]="find ${SCRIPT_DIR}/.. -path ./.git -prune -o -name *.sh -exec shellcheck {} +"
    ["shfmt"]="shfmt -d ${SCRIPT_DIR}/.."
    ["yamllint"]="yamllint ."
)

###########################
##### Run all linters #####

exit_code=0

for linter in "${!linters[@]}"; do
    cmd="${linters["${linter}"]}"
    msgbox debug "${cmd}"
    if ${cmd}; then
        msgbox ok "${linter}: OK"
    else
        msgbox error "${linter}: ERROR"
        exit_code=1
    fi
done

if [[ ${exit_code} -eq 0 ]]; then
    msgbox ok "All checks passed! 🤩"
else
    msgbox error "Some checks failed! 😒"
fi

exit "${exit_code}"
