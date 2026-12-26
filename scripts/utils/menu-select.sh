#!/bin/sh
#
# NAME
#     menu-select.sh - numbered menu prompt with sticky Back-as-default state
#
# SYNOPSIS
#     \. "/path/to/scripts/utils/menu-select.sh"
#
# DESCRIPTION
#     Provides `_lib_menu__read_choice`, which reads a validated integer choice
#     from `0` to `<max_index>`, applies a default on empty Enter, and switches
#     the default to `<back_idx>` whenever the caller arrived via a Back action
#     until the user navigates forward again.
#
# OPTIONS
#     None. Source this file after `scripts/utils/term.sh`.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `sed`.
#     - `scripts/utils/term.sh`.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Uses the `_lib_menu__` namespace for shared state variables and functions.

# BEGIN Sticky Back-as-default menu prompt.

_lib_menu__nav_came_back="false"
_lib_menu__choice=""

# Prompt a numbered option with optional sticky Back-as-default tracking.
# Usage: _lib_menu__read_choice <max_index> <default_idx> [back_idx]
_lib_menu__read_choice()
{
    _lib_menu__max="${1}"
    _lib_menu__def="${2}"
    _lib_menu__back="${3:-}"
    _lib_menu__choice=""

    if
        test "${_lib_menu__nav_came_back}" = "true" \
        && test -n "${_lib_menu__back}"
    then
        _lib_menu__def="${_lib_menu__back}"
    fi

    while
        :
    do
        printf "%s" "Select option [${_lib_menu__def}]: "

        if
            ! IFS="" read -r _lib_menu__in
        then
            _lib_menu__choice="0"

            break
        fi

        _lib_menu__val="${_lib_menu__in:-${_lib_menu__def}}"
        _lib_menu__clean="$(printf "%s" "${_lib_menu__val}" | sed -n "/^[0-9][0-9]*$/p")"

        if
            test -n "${_lib_menu__clean}" \
            && test "${_lib_menu__clean}" -ge 0 \
            && test "${_lib_menu__clean}" -le "${_lib_menu__max}"
        then
            _lib_menu__choice="${_lib_menu__clean}"

            break
        fi

        _lib_term__print_err "Enter a number between 0 and ${_lib_menu__max}."
    done

    if
        test -n "${_lib_menu__back}" \
        && test "${_lib_menu__choice}" = "${_lib_menu__back}"
    then
        _lib_menu__nav_came_back="true"
    else
        _lib_menu__nav_came_back="false"
    fi
}

# END Sticky Back-as-default menu prompt.
