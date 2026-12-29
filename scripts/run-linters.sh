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

###########################
##### Run all linters #####

cd "${SCRIPT_DIR}/.." || exit 1

exit_code=0

run_linter() {
    local linter="${1:?}"
    shift
    msgbox debug "${*:?}"
    if "${@}"; then
        msgbox ok "${linter}: OK"
    else
        msgbox error "${linter}: ERROR"
        exit_code=1
    fi
}

run_linter "cargo check (dev)" cargo check --profile dev
run_linter "cargo check (release)" cargo check --profile release
run_linter "cspell" cspell
run_linter "docker check" docker buildx build --build-context launcher=. --call check src/container/
run_linter "hadolint" hadolint src/container/Dockerfile
run_linter "jactionlint" jactionlint
run_linter "markdownlint-cli2" markdownlint-cli2
run_linter "nil" nil diagnostics -- *.nix
run_linter "nixfmt" treefmt -f nixfmt --ci
run_linter "shellcheck" find . -path ./.git -prune -o -name "*.sh" -exec shellcheck {} +
run_linter "shfmt" shfmt -d .
run_linter "yamllint" yamllint .

if [[ ${exit_code} -eq 0 ]]; then
    msgbox ok "All checks passed! 🤩"
else
    msgbox error "Some checks failed! 😒"
fi

exit "${exit_code}"
