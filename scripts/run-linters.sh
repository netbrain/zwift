#!/usr/bin/env bash
set -uo pipefail

readonly DEBUG="${DEBUG:-0}"
if [[ ${DEBUG} -eq 1 ]]; then set -x; fi

if [[ -t 1 ]]; then
    readonly COLOR_WHITE="\033[0;37m"
    readonly COLOR_RED="\033[0;31m"
    readonly COLOR_GREEN="\033[0;32m"
    readonly COLOR_BLUE="\033[0;34m"
    readonly COLOR_YELLOW="\033[0;33m"
    readonly STYLE_BOLD="\033[1m"
    readonly STYLE_UNDERLINE="\033[4m"
    readonly RESET_STYLE="\033[0m"
else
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

echo -e "${COLOR_YELLOW}[!] ${STYLE_BOLD}Easily Zwift on linux!${RESET_STYLE}"
echo -e "${COLOR_YELLOW}[!] ${STYLE_UNDERLINE}https://github.com/netbrain/zwift${RESET_STYLE}"

msgbox info "Preparing to run linters"

################################
##### Initialize variables #####

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" > /dev/null 2>&1 && pwd)"
readonly SCRIPT_DIR
readonly PROJECT_ROOT="${SCRIPT_DIR}/.."

###############################
##### Lint all the things #####

declare -A linters=(
    ["cargo (dev)"]="cargo check --profile dev"
    ["cargo (release)"]="cargo check --profile release"
    ["cspell"]="cspell"
    ["docker check"]="docker buildx build --build-context launcher=. --call check ${PROJECT_ROOT}/src/container/"
    ["hadolint"]="hadolint ${PROJECT_ROOT}/src/container/Dockerfile"
    ["jactionlint"]="jactionlint"
    ["markdownlint-cli2"]="markdownlint-cli2"
    ["nil"]="nil diagnostics -- *.nix"
    ["nixfmt"]="treefmt -f nixfmt --ci"
    ["shellcheck"]="find ${PROJECT_ROOT} -path ./.git -prune -o -name *.sh -exec shellcheck {} +"
    ["shfmt"]="shfmt -d ${PROJECT_ROOT}"
    ["yamllint"]="yamllint ."
)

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
