#!/bin/sh
#
# NAME
#     manage.sh - unified interactive and CLI entrypoint for `notes` scripts
#
# SYNOPSIS
#     ./manage.sh [COMMAND] [OPTIONS]
#     scripts/manage.sh [COMMAND] [OPTIONS]
#
# DESCRIPTION
#     Thin entrypoint dispatching interactively (when invoked without a command
#     on a terminal) or directly to the repository's dedicated scripts:
#         update, pr    Delegate to `scripts/pr.sh` (sync, validate, commit,
#                       and publish via PR or direct push).
#         sync          Fetch remote and fast-forward or launch
#                       `scripts/utils/gitmerge.sh`.
#         merge         Delegate directly to `scripts/utils/gitmerge.sh`.
#         status        Show branch sync state, validator status, and detected
#                       syntax highlighters.
#         validate      Run local note validation checks.
#         highlighters  Inspect code-fence languages in `src/` and offer
#                       syntax highlighter installation.
#         install       Delegate to `scripts/install.sh`.
#         uninstall     Delegate to `scripts/uninstall.sh`.
#
# OPTIONS
#     --remote NAME
#         Remote name to use (default: `origin`).
#     --no-fetch
#         Skip `git fetch` during `sync`, `status`, or `update`/`pr`.
#     --no-color
#         Disable `tput` colours.
#     -h, --help
#         Print this help text and exit.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `scripts/pr.sh`, `scripts/install.sh`, `scripts/uninstall.sh`,
#       `scripts/utils/gitmerge.sh`, `scripts/utils/term.sh`,
#       `scripts/utils/render-md.sh`, `scripts/utils/menu-select.sh`,
#       `scripts/utils/validate-notes.sh`, `scripts/utils/git-sync.sh`.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Contains entrypoint routing only; push/PR, merge, and installation logic
#     live in their dedicated scripts under `scripts/`.

if
    ! test -f "${0}"
then
    printf "%s\n" "Error: Execute \`scripts/manage.sh\` as a file rather than sourcing or piping it." 1>&2

    # shellcheck disable=SC2317
    return 1 2> /dev/null || exit 1
fi

set -e

# BEGIN Locate paths and load shared modules.

_script_dir="$(cd -- "$(dirname -- "${0}")" && pwd)"
_repo_root="$(cd -- "${_script_dir}/.." && pwd)"
_utils_dir="${_script_dir}/utils"
_gitmerge_bin="${_utils_dir}/gitmerge.sh"
_pr_bin="${_script_dir}/pr.sh"

# shellcheck source=scripts/utils/term.sh
\. "${_utils_dir}/term.sh"
# shellcheck source=scripts/utils/render-md.sh
\. "${_utils_dir}/render-md.sh"
# shellcheck source=scripts/utils/menu-select.sh
\. "${_utils_dir}/menu-select.sh"
# shellcheck source=scripts/utils/validate-notes.sh
\. "${_utils_dir}/validate-notes.sh"
# shellcheck source=scripts/utils/git-sync.sh
\. "${_utils_dir}/git-sync.sh"

# END Locate paths and load shared modules.

# BEGIN Parse options and subcommand.

_subcmd=""
_has_subcmd="false"
_remote="origin"
_is_no_fetch="false"
_color_mode="auto"

while
    test "${#}" -gt 0
do
    if
        test "${1}" = "-h" \
        || test "${1}" = "--help"
    then
        _lib_term__print_help "${_script_dir}/manage.sh"

        exit 0
    elif
        test "${1}" = "--remote"
    then
        shift

        if
            test "${#}" -eq 0
        then
            _lib_term__init "${_color_mode}"
            _lib_term__print_err "Option \`--remote\` requires a remote name."

            exit 1
        fi

        _remote="${1}"
    elif
        test "${1}" = "--no-fetch"
    then
        _is_no_fetch="true"
    elif
        test "${1}" = "--no-color"
    then
        _color_mode="never"
    elif
        test "${_has_subcmd}" = "false"
    then
        _subcmd="${1}"
        _has_subcmd="true"
    else
        _lib_term__init "${_color_mode}"
        _lib_term__print_err "Unexpected argument \`${1}\`."

        exit 1
    fi

    shift
done

_lib_term__init "${_color_mode}"
cd -- "${_repo_root}"

# END Parse options and subcommand.

# BEGIN Entrypoint dispatch utils.

# Build forwarded option arguments for `scripts/pr.sh`.
_run_pr_script()
(
    set -- --remote "${_remote}"

    if
        test "${_is_no_fetch}" = "true"
    then
        set -- "${@}" --no-fetch
    fi

    if
        test "${_color_mode}" = "never"
    then
        set -- "${@}" --no-color
    fi

    "${_pr_bin}" "${@}"
)

# Show repository sync, highlighter, and validation status.
_cmd_status()
{
    _branch="$(_lib_gitsync__detect_branch)"

    if
        test "${_is_no_fetch}" != "true" \
        && git remote get-url "${_remote}" > /dev/null 2>&1
    then
        git fetch --quiet "${_remote}" || :
    fi

    printf "%s\n" "${_t_bold}=== notes Repository Status ===${_t_reset}"
    git status -sb
    _hl="$(_lib_md__detect_highlighter)"

    if
        test -n "${_hl}"
    then
        printf "Syntax highlighter: %s\n" "${_hl}"
    else
        printf "Syntax highlighter: none (using built-in Markdown renderer)\n"
    fi

    if
        git rev-parse --verify "${_remote}/${_branch}" > /dev/null 2>&1
    then
        "${_gitmerge_bin}" --repo "${_repo_root}" --remote "${_remote}" --branch "${_branch}" --no-fetch --status
    fi

    _lib_val__run_local "${_repo_root}" || :
}

# END Entrypoint dispatch utils.

# BEGIN Dispatch interactive menu or direct subcommand.

if
    test "${_has_subcmd}" = "false"
then
    if
        ! test -t 0 \
        || ! test -t 1
    then
        _cmd_status

        exit 0
    fi

    while
        :
    do
        printf "%s\n" \
            "" \
            "${_t_bold}notes repository manager${_t_reset}" \
            "  0. Exit." \
            "  1. Update and publish (sync, validate, commit, PR or push via \`pr.sh\`) [default]." \
            "  2. Sync with remote (fast-forward or \`gitmerge.sh\`)." \
            "  3. Show repository status." \
            "  4. Run local validation checks." \
            "  5. Check or install syntax highlighters." \
            "  6. Install quick-reference CLI." \
            "  7. Uninstall quick-reference CLI."

        _lib_menu__read_choice 7 1 ""

        if
            test "${_lib_menu__choice}" = "0"
        then
            exit 0
        elif
            test "${_lib_menu__choice}" = "1"
        then
            _run_pr_script || :
        elif
            test "${_lib_menu__choice}" = "2"
        then
            _lib_gitsync__sync_remote "${_repo_root}" "${_remote}" "$(_lib_gitsync__detect_branch)" "${_is_no_fetch}" "${_gitmerge_bin}" || :
        elif
            test "${_lib_menu__choice}" = "3"
        then
            _cmd_status || :
        elif
            test "${_lib_menu__choice}" = "4"
        then
            _lib_val__run_local "${_repo_root}" || :
        elif
            test "${_lib_menu__choice}" = "5"
        then
            _lib_md__offer_highlighter_install "${_repo_root}/src" || :
        elif
            test "${_lib_menu__choice}" = "6"
        then
            "${_script_dir}/install.sh" || :
        elif
            test "${_lib_menu__choice}" = "7"
        then
            "${_script_dir}/uninstall.sh" || :
        fi
    done
fi

if
    test "${_subcmd}" = "install"
then
    exec "${_script_dir}/install.sh"
elif
    test "${_subcmd}" = "uninstall"
then
    exec "${_script_dir}/uninstall.sh"
elif
    test "${_subcmd}" = "highlighters"
then
    _lib_md__offer_highlighter_install "${_repo_root}/src"

    exit 0
elif
    test "${_subcmd}" = "validate"
then
    _lib_val__run_local "${_repo_root}"

    exit 0
elif
    test "${_subcmd}" = "status"
then
    _cmd_status

    exit 0
elif
    test "${_subcmd}" = "sync"
then
    _lib_gitsync__sync_remote "${_repo_root}" "${_remote}" "$(_lib_gitsync__detect_branch)" "${_is_no_fetch}" "${_gitmerge_bin}"

    exit 0
elif
    test "${_subcmd}" = "merge"
then
    exec "${_gitmerge_bin}" --repo "${_repo_root}" --remote "${_remote}"
elif
    test "${_subcmd}" = "update" \
    || test "${_subcmd}" = "pr" \
    || test "${_subcmd}" = "publish"
then
    _run_pr_script

    exit 0
else
    _lib_term__print_err "Unknown command \`${_subcmd}\`."
    _lib_term__print_hint "Run \`./manage.sh --help\` to inspect supported commands."

    exit 1
fi

# END Dispatch interactive menu or direct subcommand.
