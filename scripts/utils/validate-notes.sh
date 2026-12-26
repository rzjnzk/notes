#!/bin/sh
#
# NAME
#     validate-notes.sh - run local Node.js authorship, licence, and link checks
#
# SYNOPSIS
#     \. "/path/to/scripts/utils/validate-notes.sh"
#
# DESCRIPTION
#     Executes `.github/scripts/validate-notes.mjs` when `node` is installed,
#     degrading gracefully with a warning when `node` is absent.
#
# OPTIONS
#     None. Source this file after `scripts/utils/term.sh`.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `scripts/utils/term.sh`.
#     - Optional `node` runtime for `.github/scripts/validate-notes.mjs`.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Uses the `_lib_val__` namespace.

# BEGIN Local note validation runner.

# Run `.github/scripts/validate-notes.mjs` for `<repo_root>`.
_lib_val__run_local()
(
    _vl_root="${1}"

    if
        ! command -v node > /dev/null 2>&1
    then
        _lib_term__print_warn "\`node\` is not installed; skipping local \`validate-notes.mjs\` check."

        exit 0
    fi

    if
        test -f "${_vl_root}/.github/scripts/validate-notes.mjs"
    then
        printf "%s\n" "${_t_bold}Running local note validation...${_t_reset}"

        if
            ! node "${_vl_root}/.github/scripts/validate-notes.mjs"
        then
            _lib_term__print_err "Local validation failed. Fix the reported issues before pushing."

            exit 1
        fi
    fi

    exit 0
)

# END Local note validation runner.
