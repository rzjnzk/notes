#!/bin/sh
#
# NAME
#     uninstall.sh - cleanly reverse notes CLI installation
#
# SYNOPSIS
#     scripts/uninstall.sh [OPTIONS]
#     ./uninstall.sh [OPTIONS]
#
# DESCRIPTION
#     Inspects the `notes-cli` manifest and standard shell startup files for
#     UUID-delimited `PATH` blocks and symlinks created by `install.sh`, shows
#     every exact removal planned, asks for confirmation, and removes them
#     without disturbing surrounding shell configuration.
#
# OPTIONS
#     -y, --yes
#         Proceed without prompting for interactive confirmation.
#     -h, --help
#         Print this help text and exit.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `sed`, `cp`, `rm`, `rmdir`.
#     - `scripts/utils/term.sh`.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Only removes symlinks that resolve inside this repository so unrelated
#     user binaries are never deleted.

if
    ! test -f "${0}"
then
    printf "%s\n" "Error: Execute \`scripts/uninstall.sh\` as a file rather than sourcing or piping it." 1>&2

    # shellcheck disable=SC2317
    return 1 2> /dev/null || exit 1
fi

set -e

# BEGIN Locate paths and load shared modules.

_script_dir="$(cd -- "$(dirname -- "${0}")" && pwd)"
_repo_root="$(cd -- "${_script_dir}/.." && pwd)"
_utils_dir="${_script_dir}/utils"
_config_dir="${XDG_CONFIG_HOME:-${HOME}/.config}/notes-cli"
_manifest_file="${_config_dir}/manifest"

_block_uuid="23d8c865-6e1d-4046-9dd0-294b84fce5e1"
_block_begin="# BEGIN ${_block_uuid}"
_block_end="# END ${_block_uuid}"
_legacy_block_begin="# BEGIN rzjnzk-notes-cli ${_block_uuid}"
_legacy_block_end="# END rzjnzk-notes-cli ${_block_uuid}"

# shellcheck source=scripts/utils/term.sh
\. "${_utils_dir}/term.sh"

# END Locate paths and load shared modules.

# BEGIN Cleanup trap.

_tmpdir=""

_on_exit()
{
    _exit_code="$?"

    if
        test -n "${_tmpdir}" \
        && test -d "${_tmpdir}"
    then
        rm -rf -- "${_tmpdir}"
    fi

    exit "${_exit_code}"
}

trap _on_exit EXIT INT TERM HUP

# END Cleanup trap.

# BEGIN Parse options.

_is_yes="false"

while
    test "${#}" -gt 0
do
    if
        test "${1}" = "-h" \
        || test "${1}" = "--help"
    then
        _lib_term__print_help "${_script_dir}/uninstall.sh"

        exit 0
    elif
        test "${1}" = "-y" \
        || test "${1}" = "--yes"
    then
        _is_yes="true"
    else
        _lib_term__init "auto"
        _lib_term__print_err "Unknown option \`${1}\`."

        exit 1
    fi

    shift
done

_lib_term__init "auto"
_tmpdir="$(_lib_term__mk_tmpdir "notes_uninstall")"

# END Parse options.

# BEGIN Discover managed artifacts.

_rc_targets="${_tmpdir}/rc_targets.txt"
_link_targets="${_tmpdir}/link_targets.txt"
: > "${_rc_targets}"
: > "${_link_targets}"

_add_unique_line()
(
    _file="${1}"
    _val="${2}"

    if
        test -f "${_file}"
    then
        while
            IFS="" read -r _line \
            || test -n "${_line}"
        do
            if
                test "${_line}" = "${_val}"
            then
                exit 0
            fi
        done \
        < "${_file}"
    fi

    printf "%s\n" "${_val}" >> "${_file}"
)

# Collect entries recorded in the manifest.
if
    test -f "${_manifest_file}"
then
    while
        IFS="" read -r _entry \
        || test -n "${_entry}"
    do
        if
            test "${_entry#rc:}" != "${_entry}"
        then
            _rc_path="${_entry#rc:}"

            if
                test -f "${_rc_path}"
            then
                _add_unique_line "${_rc_targets}" "${_rc_path}"
            fi
        elif
            test "${_entry#symlink:}" != "${_entry}"
        then
            _link_path="${_entry#symlink:}"

            if
                test -L "${_link_path}"
            then
                _resolved_dir="$(_lib_term__resolve_dir "${_link_path}" 2> /dev/null || :)"

                if
                    test "${_resolved_dir#"${_repo_root}"}" != "${_resolved_dir}"
                then
                    _add_unique_line "${_link_targets}" "${_link_path}"
                fi
            fi
        fi
    done \
    < "${_manifest_file}"
fi

# Also inspect standard shell startup files for the UUID-delimited block.
for \
    _std_rc in "${HOME}/.profile" "${HOME}/.bashrc" "${HOME}/.zshrc"
do
    if
        test -f "${_std_rc}"
    then
        _found_blk="$(sed -n -e "/^${_block_begin}\$/p" -e "/^${_legacy_block_begin}\$/p" -- "${_std_rc}")"

        if
            test -n "${_found_blk}"
        then
            _add_unique_line "${_rc_targets}" "${_std_rc}"
        fi
    fi
done

_rc_count="$(wc -l < "${_rc_targets}" | sed "s/[ ]//g")"
_link_count="$(wc -l < "${_link_targets}" | sed "s/[ ]//g")"

if
    test "${_rc_count}" -eq 0 \
    && test "${_link_count}" -eq 0 \
    && ! test -f "${_manifest_file}"
then
    printf "%s\n" "No installed \`notes\` CLI entries were found. Nothing to uninstall."

    exit 0
fi

# END Discover managed artifacts.

# BEGIN Review and remove.

printf "%s\n" \
    "" \
    "${_t_bold}Planned uninstall actions:${_t_reset}"

while
    IFS="" read -r _rc_path
do
    printf "%s\n" "${_indent}- Remove UUID-delimited \`notes-cli\` block from \`${_rc_path}\`."
done \
< "${_rc_targets}"

while
    IFS="" read -r _link_path
do
    printf "%s\n" "${_indent}- Remove symlink \`${_link_path}\`."
done \
< "${_link_targets}"

if
    test -f "${_manifest_file}"
then
    printf "%s\n" "${_indent}- Remove manifest \`${_manifest_file}\`."
fi

if
    test "${_is_yes}" != "true"
then
    printf "%s" "Proceed with uninstallation? [y/N]: "
    IFS="" read -r _ans || _ans=""

    if
        test "${_ans}" != "y" \
        && test "${_ans}" != "Y" \
        && test "${_ans}" != "yes" \
        && test "${_ans}" != "YES"
    then
        printf "%s\n" "Cancelled. No changes were made."

        exit 0
    fi
fi

while
    IFS="" read -r _rc_path
do
    _rc_clean="${_tmpdir}/rc_clean.tmp"
    sed \
        -e "/^${_block_begin}\$/,/^${_block_end}\$/d" \
        -e "/^${_legacy_block_begin}\$/,/^${_legacy_block_end}\$/d" \
        -- "${_rc_path}" > "${_rc_clean}"
    cp -- "${_rc_clean}" "${_rc_path}"
    printf "%s\n" "${_t_f_green}Cleaned:${_t_reset} Removed block from \`${_rc_path}\`."
done \
< "${_rc_targets}"

while
    IFS="" read -r _link_path
do
    rm -f -- "${_link_path}"
    printf "%s\n" "${_t_f_green}Removed:${_t_reset} Deleted symlink \`${_link_path}\`."
done \
< "${_link_targets}"

if
    test -f "${_manifest_file}"
then
    rm -f -- "${_manifest_file}"
    rmdir -- "${_config_dir}" 2> /dev/null || :
fi

printf "%s\n" "${_t_f_green}Done:${_t_reset} \`notes\` CLI installation has been removed."

# END Review and remove.
