#!/bin/sh
#
# NAME
#     install.sh - interactive installer for the notes quick-reference CLI
#
# SYNOPSIS
#     scripts/install.sh [OPTIONS]
#     ./install.sh [OPTIONS]
#
# DESCRIPTION
#     Configures a command name (default `n`) for the `notes` quick-reference
#     CLI, runs command-name collision checks across `PATH`, shell builtins,
#     common tools, and installed package managers, and wires the command for
#     either the current shell session or persistent use via UUID-delimited
#     shell startup entries or a symlink. Records all changes in a manifest so
#     `uninstall.sh` can reverse them cleanly.
#
# OPTIONS
#     --name CMD
#         Preselect the invocation command name (default `n`).
#     --session-eval
#         Print POSIX shell commands to activate the command for the current
#         shell session only (intended for `eval "$(./install.sh --session-eval)"`).
#     --no-highlighter-prompt
#         Skip the optional code-block syntax highlighter installation check.
#     -h, --help
#         Print this help text and exit.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `sed`, `mkdir`, `ln`, `cp`, `rm`.
#     - `scripts/utils/term.sh`, `scripts/utils/check-command-collision.sh`,
#       `scripts/utils/render-md.sh`.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Never modifies the tracked `bin/n` symlink inside the repository.

if
    ! test -f "${0}"
then
    printf "%s\n" "Error: Execute \`scripts/install.sh\` as a file rather than sourcing or piping it." 1>&2

    # shellcheck disable=SC2317
    return 1 2> /dev/null || exit 1
fi

set -e

# BEGIN Locate paths and load shared modules.

_script_dir="$(cd -- "$(dirname -- "${0}")" && pwd)"
_repo_root="$(cd -- "${_script_dir}/.." && pwd)"
_utils_dir="${_script_dir}/utils"
_bin_dir="${_repo_root}/bin"
_reader_script="${_script_dir}/notes-reader.sh"
_config_dir="${XDG_CONFIG_HOME:-${HOME}/.config}/notes-cli"
_manifest_file="${_config_dir}/manifest"

_block_uuid="23d8c865-6e1d-4046-9dd0-294b84fce5e1"
_block_begin="# BEGIN ${_block_uuid}"
_block_end="# END ${_block_uuid}"
_legacy_block_begin="# BEGIN rzjnzk-notes-cli ${_block_uuid}"
_legacy_block_end="# END rzjnzk-notes-cli ${_block_uuid}"

# shellcheck source=scripts/utils/term.sh
\. "${_utils_dir}/term.sh"
# shellcheck source=scripts/utils/check-command-collision.sh
\. "${_utils_dir}/check-command-collision.sh"
# shellcheck source=scripts/utils/render-md.sh
\. "${_utils_dir}/render-md.sh"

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

_cmd_name=""
_is_session_eval="false"
_is_skip_highlighter="false"

while
    test "${#}" -gt 0
do
    if
        test "${1}" = "-h" \
        || test "${1}" = "--help"
    then
        _lib_term__print_help "${_script_dir}/install.sh"

        exit 0
    elif
        test "${1}" = "--session-eval"
    then
        _is_session_eval="true"
    elif
        test "${1}" = "--no-highlighter-prompt"
    then
        _is_skip_highlighter="true"
    elif
        test "${1}" = "--name"
    then
        shift

        if
            test "${#}" -eq 0
        then
            _lib_term__init "auto"
            _lib_term__print_err "Option \`--name\` requires a command name."

            exit 1
        fi

        _cmd_name="${1}"
    else
        _lib_term__init "auto"
        _lib_term__print_err "Unknown option \`${1}\`."

        exit 1
    fi

    shift
done

_lib_term__init "auto"

if
    ! test -x "${_reader_script}"
then
    _lib_term__print_err "Executable \`${_reader_script}\` was not found."

    exit 1
fi

# Handle non-interactive session-only eval mode immediately.
if
    test "${_is_session_eval}" = "true"
then
    _eval_name="${_cmd_name:-n}"

    if
        ! _lib_cmd__is_valid_name "${_eval_name}"
    then
        _lib_term__print_err "Invalid command name \`${_eval_name}\`."

        exit 1
    fi

    if
        test "${_eval_name}" = "n"
    then
        printf "PATH=\"%s:\${PATH}\"; export PATH\n" "${_bin_dir}"
    else
        printf "%s() { \"%s\" \"\${@}\"; }\n" "${_eval_name}" "${_reader_script}"
    fi

    exit 0
fi

# END Parse options.

# BEGIN Manifest and RC block utils.

# Resolve repository URL from Git remote `origin`, falling back to canonical URL.
_resolve_repo_url()
(
    _r_raw=""

    if
        command -v git > /dev/null 2>&1
    then
        _r_raw="$(git -C "${_repo_root}" remote get-url origin 2> /dev/null || :)"
    fi

    if
        test -z "${_r_raw}"
    then
        printf "%s\n" "https://github.com/rzjnzk/notes"

        exit 0
    fi

    printf "%s\n" "${_r_raw}" \
    | sed \
        "
            s/^git@\([^:]*\):/https:\/\/\1\//;
            s/^ssh:\/\/git@\([^\/]*\)\//https:\/\/\1\//;
            s/\.git$//;
        "
)

# Record one managed entry in the uninstall manifest without duplicates.
_record_manifest()
(
    _entry="${1}"
    mkdir -p -- "${_config_dir}"

    if
        test -f "${_manifest_file}"
    then
        while
            IFS="" read -r _line \
            || test -n "${_line}"
        do
            if
                test "${_line}" = "${_entry}"
            then
                exit 0
            fi
        done \
        < "${_manifest_file}"
    fi

    printf "%s\n" "${_entry}" >> "${_manifest_file}"
)

# Replace or append the UUID-delimited PATH block in a shell startup file.
_upsert_rc_block()
{
    _rc_file="${1}"
    _path_expr="${2}"
    _rc_tmp="${_tmpdir}/rc.tmp"
    _repo_url="$(_resolve_repo_url)"
    _uninstall_cmd="\"${_repo_root}/uninstall.sh\""

    if
        test -f "${_rc_file}"
    then
        sed \
            -e "/^${_block_begin}\$/,/^${_block_end}\$/d" \
            -e "/^${_legacy_block_begin}\$/,/^${_legacy_block_end}\$/d" \
            -- "${_rc_file}" > "${_rc_tmp}"
    else
        : > "${_rc_tmp}"
    fi

    printf "\n%s\n%s\n%s\n%s\n%s\n" \
        "${_block_begin}" \
        "# Source: ${_repo_url}" \
        "# To uninstall, run \`${_uninstall_cmd}\`" \
        "${_path_expr}" \
        "${_block_end}" >> "${_rc_tmp}"

    cp -- "${_rc_tmp}" "${_rc_file}"
    _record_manifest "rc:${_rc_file}"
}

# Check whether a directory is currently present in PATH.
_dir_in_path()
(
    _check_dir="${1%/}"
    _padded=":${PATH}:"

    if
        test "${_padded#*:"${_check_dir}":}" != "${_padded}"
    then
        exit 0
    fi

    exit 1
)

# END Manifest and RC block utils.

# BEGIN Interactive installation workflow.

_tmpdir="$(_lib_term__mk_tmpdir "notes_install")"

printf "%s\n" \
    "" \
    "${_t_bold}notes CLI installer${_t_reset}" \
    "Repository: ${_repo_root}" \
    "This installer configures a shell command for \`scripts/notes-reader.sh\`." \
    "No files are modified until you confirm your chosen installation mode." \
    ""

# Step 1: Choose and validate command name.
while
    :
do
    if
        test -z "${_cmd_name}"
    then
        printf "%s" "Command name to install [n] (or \`0\` to exit): "

        if
            ! IFS="" read -r _entered
        then
            exit 0
        fi

        if
            test "${_entered}" = "0"
        then
            printf "%s\n" "Cancelled. No changes were made."

            exit 0
        fi

        _cmd_name="${_entered:-n}"
    fi

    _col_rc="0"
    _lib_cmd__check_collision "${_cmd_name}" "false" || _col_rc="$?"

    if
        test "${_col_rc}" -eq 0
    then
        printf "%s\n" "${_t_f_green}OK:${_t_reset} No collision detected for \`${_cmd_name}\`."

        break
    elif
        test "${_col_rc}" -eq 1 \
        || test "${_col_rc}" -eq 2
    then
        _lib_term__print_hint "Choose a different command name that does not conflict with an active system command."
        _cmd_name=""

        continue
    elif
        test "${_col_rc}" -eq 3
    then
        printf "%s" "Proceed with \`${_cmd_name}\` despite this advisory warning? [y/N]: "
        IFS="" read -r _warn_ans || _warn_ans=""

        if
            test "${_warn_ans}" = "y" \
            || test "${_warn_ans}" = "Y" \
            || test "${_warn_ans}" = "yes" \
            || test "${_warn_ans}" = "YES"
        then
            break
        fi

        _cmd_name=""
    fi
done

# Step 2: Choose installation method.
printf "%s\n" \
    "" \
    "${_t_bold}Choose how to expose \`${_cmd_name}\`:${_t_reset}" \
    "  0. Exit without making changes." \
    "  1. Current shell session only (prints an \`eval\` snippet; touches no files)."

if
    test "${_cmd_name}" = "n"
then
    printf "%s\n" \
        "  2. Persistent: add \`${_bin_dir}\` to \`PATH\` in a shell startup file." \
        "  3. Persistent: create symlink \`${_cmd_name}\` inside a \`PATH\` directory (for example \`${HOME}/.local/bin\`)." \
        "  4. Show direct execution path only."
else
    printf "%s\n" \
        "  2. Persistent: create symlink \`${_cmd_name}\` inside a \`PATH\` directory (for example \`${HOME}/.local/bin\`)." \
        "  3. Show direct execution path only."
fi

_method=""

while
    :
do
    printf "%s" "Select option [2]: "

    if
        ! IFS="" read -r _method_in
    then
        exit 0
    fi

    _method="${_method_in:-2}"

    if
        test "${_method}" = "0"
    then
        printf "%s\n" "Cancelled. No changes were made."

        exit 0
    elif
        test "${_method}" = "1"
    then
        printf "%s\n" \
            "" \
            "Run the following command in your current shell to activate \`${_cmd_name}\` for this session only:" \
            "${_indent}eval \"\$(\\\"${_script_dir}/install.sh\\\" --session-eval --name \\\"${_cmd_name}\\\")\""

        break
    elif
        test "${_cmd_name}" = "n" \
        && test "${_method}" = "2"
    then
        # Persistent PATH entry for immutable bin/n.
        printf "%s\n" \
            "" \
            "Select \`PATH\` placement:" \
            "  1. Append (\`PATH=\"\${PATH}:${_bin_dir}\"\`) [default]" \
            "  2. Prepend (\`PATH=\"${_bin_dir}:\${PATH}\"\`)"
        printf "%s" "Placement [1]: "
        IFS="" read -r _place || _place="1"
        _place="${_place:-1}"

        if
            test "${_place}" = "2"
        then
            _path_stmt="export PATH=\"${_bin_dir}:\${PATH}\""
        else
            _path_stmt="export PATH=\"\${PATH}:${_bin_dir}\""
        fi

        _default_rc="${HOME}/.profile"
        printf "%s" "Shell startup file to update [${_default_rc}]: "
        IFS="" read -r _rc_target || _rc_target=""
        _rc_target="${_rc_target:-${_default_rc}}"

        printf "%s\n" \
            "" \
            "Planned change:" \
            "${_indent}- Append UUID-delimited block to \`${_rc_target}\`: \`${_path_stmt}\`" \
            "${_indent}- Record \`${_rc_target}\` in \`${_manifest_file}\` for clean uninstallation."
        printf "%s" "Apply this change? [Y/n]: "
        IFS="" read -r _confirm || _confirm=""

        if
            test "${_confirm}" = "n" \
            || test "${_confirm}" = "N"
        then
            printf "%s\n" "Cancelled. No changes were made."

            exit 0
        fi

        _upsert_rc_block "${_rc_target}" "${_path_stmt}"
        printf "%s\n" \
            "${_t_f_green}Installed:${_t_reset} Updated \`${_rc_target}\`." \
            "Run \`. \"${_rc_target}\"\` or open a new shell to use \`${_cmd_name}\`."

        break
    elif
        { test "${_cmd_name}" = "n" && test "${_method}" = "3"; } \
        || { test "${_cmd_name}" != "n" && test "${_method}" = "2"; }
    then
        # Persistent symlink in user bin directory.
        _default_link_dir="${HOME}/.local/bin"

        if
            test -d "${HOME}/bin" \
            && ! test -d "${HOME}/.local/bin"
        then
            _default_link_dir="${HOME}/bin"
        fi

        printf "%s" "Directory for symlink \`${_cmd_name}\` [${_default_link_dir}]: "
        IFS="" read -r _link_dir || _link_dir=""
        _link_dir="${_link_dir:-${_default_link_dir}}"
        _link_path="${_link_dir%/}/${_cmd_name}"

        if
            test -e "${_link_path}" \
            && ! test -L "${_link_path}"
        then
            _lib_term__print_err "Refusing to overwrite non-symlink file \`${_link_path}\`."

            exit 1
        fi

        _needs_rc="false"

        if
            ! _dir_in_path "${_link_dir}"
        then
            _needs_rc="true"
            _lib_term__print_warn "\`${_link_dir}\` is not currently on \`PATH\`."
        fi

        printf "%s\n" \
            "" \
            "Planned change:" \
            "${_indent}- Create directory if needed: \`${_link_dir}\`" \
            "${_indent}- Create symlink: \`${_link_path}\` -> \`${_reader_script}\`" \
            "${_indent}- Record symlink in \`${_manifest_file}\` for clean uninstallation."
        printf "%s" "Apply this change? [Y/n]: "
        IFS="" read -r _confirm || _confirm=""

        if
            test "${_confirm}" = "n" \
            || test "${_confirm}" = "N"
        then
            printf "%s\n" "Cancelled. No changes were made."

            exit 0
        fi

        mkdir -p -- "${_link_dir}"
        ln -sf -- "${_reader_script}" "${_link_path}"
        _record_manifest "symlink:${_link_path}"
        printf "%s\n" "${_t_f_green}Installed:${_t_reset} Created symlink \`${_link_path}\`."

        if
            test "${_needs_rc}" = "true"
        then
            printf "%s" "Add \`${_link_dir}\` to \`PATH\` in \`${HOME}/.profile\`? [y/N]: "
            IFS="" read -r _add_path || _add_path=""

            if
                test "${_add_path}" = "y" \
                || test "${_add_path}" = "Y"
            then
                _upsert_rc_block "${HOME}/.profile" "export PATH=\"\${PATH}:${_link_dir}\""
                printf "%s\n" "${_t_f_green}Updated:${_t_reset} Added \`${_link_dir}\` to \`${HOME}/.profile\`."
            fi
        fi

        break
    elif
        { test "${_cmd_name}" = "n" && test "${_method}" = "4"; } \
        || { test "${_cmd_name}" != "n" && test "${_method}" = "3"; }
    then
        printf "%s\n" \
            "" \
            "Direct invocation path (no changes made):" \
            "${_indent}${_bin_dir}/n"

        break
    else
        _lib_term__print_err "Invalid selection \`${_method}\`."
    fi
done

if
    test "${_is_skip_highlighter}" != "true"
then
    _lib_md__offer_highlighter_install "${_repo_root}/src"
fi

# END Interactive installation workflow.
