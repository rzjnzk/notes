#!/bin/sh
#
# NAME
#     term.sh - shared POSIX terminal, path, and diagnostic utilities
#
# SYNOPSIS
#     \. "/path/to/scripts/utils/term.sh"
#
# DESCRIPTION
#     Provides reusable POSIX `sh` helpers for terminal capability detection,
#     `tput`-based colour attributes matching the repository Markdown heading
#     hierarchy, structured diagnostics, POSIX symlink resolution, and
#     temporary directory creation without non-POSIX utilities.
#
# OPTIONS
#     None. Source this file from another POSIX `sh` script and call
#     `_lib_term__init` after parsing colour flags.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `sed`.
#     - `tput` (optional; degrades cleanly to plain output when absent).
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     All colour sequences come strictly from `tput` so restricted and
#     monochrome terminals degrade without raw escape-code corruption.

# BEGIN Shared constants.

_indent="    "
_lib_term__color_mode="auto"
_lib_term__color_tier="0"

_t_reset=""
_t_bold=""
_t_dim=""
_t_ul=""
_t_rmul=""
_t_rev=""
_t_f_red=""
_t_f_green=""
_t_f_yellow=""
_t_f_blue=""
_t_f_cyan=""
_t_f_white=""

_lib_term__h1=""
_lib_term__h2=""
_lib_term__h3=""
_lib_term__h4=""
_lib_term__h5=""
_lib_term__h6=""
_lib_term__code_inline=""
_lib_term__code_block=""
_lib_term__link=""
_lib_term__quote=""
_lib_term__sep=""
_lib_term__match=""

# END Shared constants.

# BEGIN Terminal capability initialisation.

# Initialise `tput` attributes according to mode (`auto`, `always`, `never`).
_lib_term__init()
{
    _lib_term__req_mode="${1:-auto}"
    _lib_term__color_mode="${_lib_term__req_mode}"
    _lib_term__is_use_color="false"

    _t_reset=""
    _t_bold=""
    _t_dim=""
    _t_ul=""
    _t_rmul=""
    _t_rev=""
    _t_f_red=""
    _t_f_green=""
    _t_f_yellow=""
    _t_f_blue=""
    _t_f_cyan=""
    _t_f_white=""

    _lib_term__h1=""
    _lib_term__h2=""
    _lib_term__h3=""
    _lib_term__h4=""
    _lib_term__h5=""
    _lib_term__h6=""
    _lib_term__code_inline=""
    _lib_term__code_block=""
    _lib_term__link=""
    _lib_term__quote=""
    _lib_term__sep=""
    _lib_term__match=""
    _lib_term__color_tier="0"

    if
        test "${_lib_term__req_mode}" = "never"
    then
        return 0
    fi

    if
        test "${_lib_term__req_mode}" = "auto" \
        && test -n "${NO_COLOR:-}"
    then
        return 0
    fi

    if
        test "${_lib_term__req_mode}" = "auto" \
        && ! test -t 1
    then
        return 0
    fi

    if
        test "${TERM:-dumb}" = "dumb"
    then
        return 0
    fi

    if
        ! command -v tput > /dev/null 2>&1
    then
        return 0
    fi

    _lib_term__detected_colors="$(tput colors 2> /dev/null || printf "%s" "0")"

    _lib_term__numeric_check="$(printf "%s" "${_lib_term__detected_colors}" | sed -n "/^[0-9][0-9]*$/p")"

    if
        test -z "${_lib_term__numeric_check}"
    then
        _lib_term__detected_colors="0"
    fi

    if
        test "${_lib_term__detected_colors}" -lt 8
    then
        _t_reset="$(tput sgr0 2> /dev/null || :)"
        _t_bold="$(tput bold 2> /dev/null || :)"
        _t_dim="$(tput dim 2> /dev/null || :)"
        _t_ul="$(tput smul 2> /dev/null || :)"
        _t_rmul="$(tput rmul 2> /dev/null || :)"
        _t_rev="$(tput rev 2> /dev/null || :)"
        _lib_term__h1="${_t_bold}${_t_ul}"
        _lib_term__h2="${_t_bold}"
        _lib_term__h3="${_t_bold}"
        _lib_term__h4="${_t_ul}"
        _lib_term__h5="${_t_ul}"
        _lib_term__h6="${_t_dim}"
        _lib_term__match="${_t_rev}"

        return 0
    fi

    _lib_term__is_use_color="true"
    _t_reset="$(tput sgr0 2> /dev/null || :)"
    _t_bold="$(tput bold 2> /dev/null || :)"
    _t_dim="$(tput dim 2> /dev/null || :)"
    _t_ul="$(tput smul 2> /dev/null || :)"
    _t_rmul="$(tput rmul 2> /dev/null || :)"
    _t_rev="$(tput rev 2> /dev/null || :)"
    _t_f_red="$(tput setaf 1 2> /dev/null || :)"
    _t_f_green="$(tput setaf 2 2> /dev/null || :)"
    _t_f_yellow="$(tput setaf 3 2> /dev/null || :)"
    _t_f_blue="$(tput setaf 4 2> /dev/null || :)"
    _t_f_cyan="$(tput setaf 6 2> /dev/null || :)"
    _t_f_white="$(tput setaf 7 2> /dev/null || :)"

    # Map heading colours to match the owner's VS Code Markdown hierarchy.
    # H1 and H2: #e06c75 bold with subtle tint background.
    # H3: #d19a66 with subtle tint background.
    # H4 to H6: #d19a66 without background.
    if
        test "${_lib_term__detected_colors}" -ge 16777216
    then
        _lib_term__color_tier="16777216"
        _lib_term__fg_h12="$(tput setaf 14707829 2> /dev/null || printf "%s" "${_t_f_red}")"
        _lib_term__bg_h12="$(tput setab 3482405 2> /dev/null || :)"
        _lib_term__fg_h36="$(tput setaf 13736550 2> /dev/null || printf "%s" "${_t_f_yellow}")"
        _lib_term__bg_h3="$(tput setab 3484452 2> /dev/null || :)"
        _lib_term__fg_code="$(tput setaf 10011513 2> /dev/null || printf "%s" "${_t_f_green}")"
        _lib_term__fg_link="$(tput setaf 6401519 2> /dev/null || printf "%s" "${_t_f_cyan}")"

        _lib_term__h1="${_t_bold}${_lib_term__fg_h12}${_lib_term__bg_h12}"
        _lib_term__h2="${_t_bold}${_lib_term__fg_h12}${_lib_term__bg_h12}"
        _lib_term__h3="${_lib_term__fg_h36}${_lib_term__bg_h3}"
        _lib_term__h4="${_lib_term__fg_h36}"
        _lib_term__h5="${_lib_term__fg_h36}"
        _lib_term__h6="${_lib_term__fg_h36}"
        _lib_term__code_inline="${_lib_term__fg_code}"
        _lib_term__code_block="${_t_dim}"
        _lib_term__link="${_lib_term__fg_link}${_t_ul}"
        _lib_term__quote="${_t_dim}${_t_f_cyan}"
        _lib_term__sep="${_t_bold}${_lib_term__fg_link}"
        _lib_term__match="${_t_bold}${_lib_term__fg_h12}"
    elif
        test "${_lib_term__detected_colors}" -ge 256
    then
        _lib_term__color_tier="256"
        _lib_term__fg_h12="$(tput setaf 167 2> /dev/null || printf "%s" "${_t_f_red}")"
        _lib_term__bg_h12="$(tput setab 52 2> /dev/null || :)"
        _lib_term__fg_h36="$(tput setaf 173 2> /dev/null || printf "%s" "${_t_f_yellow}")"
        _lib_term__bg_h3="$(tput setab 58 2> /dev/null || :)"
        _lib_term__fg_code="$(tput setaf 114 2> /dev/null || printf "%s" "${_t_f_green}")"
        _lib_term__fg_link="$(tput setaf 75 2> /dev/null || printf "%s" "${_t_f_cyan}")"

        _lib_term__h1="${_t_bold}${_lib_term__fg_h12}${_lib_term__bg_h12}"
        _lib_term__h2="${_t_bold}${_lib_term__fg_h12}${_lib_term__bg_h12}"
        _lib_term__h3="${_lib_term__fg_h36}${_lib_term__bg_h3}"
        _lib_term__h4="${_lib_term__fg_h36}"
        _lib_term__h5="${_lib_term__fg_h36}"
        _lib_term__h6="${_lib_term__fg_h36}"
        _lib_term__code_inline="${_lib_term__fg_code}"
        _lib_term__code_block="${_t_dim}"
        _lib_term__link="${_lib_term__fg_link}${_t_ul}"
        _lib_term__quote="${_t_dim}${_t_f_cyan}"
        _lib_term__sep="${_t_bold}${_lib_term__fg_link}"
        _lib_term__match="${_t_bold}${_lib_term__fg_h12}"
    else
        _lib_term__color_tier="8"
        _lib_term__h1="${_t_bold}${_t_f_red}${_t_ul}"
        _lib_term__h2="${_t_bold}${_t_f_red}"
        _lib_term__h3="${_t_bold}${_t_f_yellow}"
        _lib_term__h4="${_t_f_yellow}"
        _lib_term__h5="${_t_f_yellow}"
        _lib_term__h6="${_t_f_yellow}"
        _lib_term__code_inline="${_t_f_green}"
        _lib_term__code_block="${_t_dim}"
        _lib_term__link="${_t_f_cyan}${_t_ul}"
        _lib_term__quote="${_t_dim}${_t_f_cyan}"
        _lib_term__sep="${_t_bold}${_t_f_cyan}"
        _lib_term__match="${_t_bold}${_t_f_red}"
    fi
}

# END Terminal capability initialisation.

# BEGIN Diagnostic helpers.

# Print a formatted error line to `stderr`.
_lib_term__print_err()
{
    printf "%s\n" "${_t_f_red}Error:${_t_reset} ${1}" 1>&2

    shift

    while
        test "${#}" -gt 0
    do
        printf "%s\n" "${_indent}${1}" 1>&2
        shift
    done
}

# Print a formatted warning line to `stderr`.
_lib_term__print_warn()
{
    printf "%s\n" "${_t_f_yellow}Warning:${_t_reset} ${1}" 1>&2

    shift

    while
        test "${#}" -gt 0
    do
        printf "%s\n" "${_indent}${1}" 1>&2
        shift
    done
}

# Print a formatted hint line to `stderr`.
_lib_term__print_hint()
{
    printf "%s\n" "${_t_f_blue}Hint:${_t_reset} ${1}" 1>&2
}

# END Diagnostic helpers.

# BEGIN POSIX path and temporary directory helpers.

# Print the canonical directory containing a path after following symlinks.
_lib_term__resolve_dir()
(
    _target="${1}"
    _hops="0"

    while
        test -L "${_target}"
    do
        _hops="$((_hops + 1))"

        if
            test "${_hops}" -gt 40
        then
            printf "%s\n" "${_t_f_red}Error:${_t_reset} Too many symbolic link levels resolving \`${1}\`." 1>&2

            exit 1
        fi

        _link_dir="$(cd -- "$(dirname -- "${_target}")" && pwd)"
        # shellcheck disable=SC2012
        _link_dest="$(ls -ld -- "${_target}" | sed "s/^.* -> //")"

        if
            test "${_link_dest#/}" = "${_link_dest}"
        then
            _target="${_link_dir}/${_link_dest}"
        else
            _target="${_link_dest}"
        fi
    done

    cd -- "$(dirname -- "${_target}")" && pwd
)

# Create a unique temporary directory under `/tmp` without relying on `mktemp`.
_lib_term__mk_tmpdir()
(
    _prefix="${1:-notes}"
    _n="0"

    while
        test "${_n}" -lt 1000
    do
        _candidate="/tmp/${_prefix}.$$.${_n}"

        if
            mkdir -- "${_candidate}" 2> /dev/null
        then
            chmod 700 -- "${_candidate}" 2> /dev/null || :
            printf "%s\n" "${_candidate}"

            exit 0
        fi

        _n="$((_n + 1))"
    done

    printf "%s\n" "${_t_f_red}Error:${_t_reset} Failed to allocate a temporary directory under \`/tmp\`." 1>&2

    exit 1
)

# Print the man-page header from line 3 until the first blank line.
_lib_term__print_help()
(
    sed -n \
        "
            3,/^$/ \
            {
                /^$/d;
                s/^# //;
                s/^#$//;
                p;
            }
        " \
        -- "${1}"
)

# END POSIX path and temporary directory helpers.
