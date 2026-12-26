#!/bin/sh
#
# NAME
#     check-command-collision.sh - check whether a command name collides on Unix
#
# SYNOPSIS
#     check-command-collision.sh [--quiet] <command-name>
#     \. "/path/to/scripts/utils/check-command-collision.sh"
#
# DESCRIPTION
#     Validates a proposed command name and checks for collisions against
#     active shell builtins, functions, aliases, executables on `PATH`, a
#     curated list of well-known Unix and developer tools, and installed
#     system or distro-agnostic package managers where available.
#
#     Exit codes when run directly or calling `_lib_cmd__check_collision`:
#         0  No collision detected.
#         1  Invalid command name.
#         2  Active collision on the current system (`PATH` or builtin).
#         3  Advisory collision with a common tool or package-manager entry.
#
# OPTIONS
#     -q, --quiet
#         Suppress diagnostic output and communicate via exit code only.
#     -h, --help
#         Print this help text and exit.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `sed`.
#     - Optional package managers (`dpkg-query`, `rpm`, `pacman`, `apk`,
#       `brew`, `flatpak`, `snap`) probed automatically when installed.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Designed to be either sourced as a reusable module or executed directly.

# BEGIN Collision data and helpers.

# Curated list of common POSIX, Unix, and developer commands.
_lib_cmd__common_names="
    sh dash bash zsh ksh fish csh tcsh ash
    ls cat cp mv rm ln mkdir rmdir touch chmod chown chgrp pwd cd echo printf
    test true false env export unset set read shift exit return trap eval exec
    sed awk grep egrep fgrep find xargs sort uniq wc head tail cut tr tee dd
    diff patch comm cmp file stat du df free ps top htop kill pkill pgrep nice
    tar gzip gunzip bzip2 xz zip unzip mount umount ln df lsblk blkid fdisk
    ip ss netstat ping dig nslookup curl wget ssh scp sftp rsync nc socat
    man info help less more clear reset tput stty tree watch time date cal
    sudo su passwd useradd usermod groupadd id whoami uname hostname dmesg
    systemctl service cron crontab at journalctl
    git gh svn hg make cmake ninja gcc cc g++ clang gdb lldb
    node npm npx yarn pnpm deno bun nvm n
    python python3 pip pip3 ruby gem perl php composer java javac mvn gradle
    go cargo rustc rustup zig dotnet
    vim vi nvim nano emacs ed code subl hx
    tmux screen docker podman kubectl helm terraform ansible
    jq yq fzf rg fd bat batcat eza exa lsd zoxide agack ack
    apt apt-get dpkg dnf yum rpm pacman yay apk zypper brew flatpak snap nix
"

# Validate that a proposed command name is a safe single token.
_lib_cmd__is_valid_name()
(
    _name="${1:-}"

    if
        test -z "${_name}"
    then
        exit 1
    fi

    _clean="$(printf "%s" "${_name}" | sed -n "/^[A-Za-z0-9._+-][A-Za-z0-9._+-]*$/p")"

    if
        test -z "${_clean}"
    then
        exit 1
    fi

    if
        test "${_name}" = "." \
        || test "${_name}" = ".."
    then
        exit 1
    fi

    exit 0
)

# Check whether the name matches the curated common-command list.
_lib_cmd__in_common_list()
(
    _name="${1}"

    for \
        _item in ${_lib_cmd__common_names}
    do
        if
            test "${_item}" = "${_name}"
        then
            exit 0
        fi
    done

    exit 1
)

# Probe installed package managers with lightweight lookups for a command name.
_lib_cmd__probe_pkg_managers()
(
    _name="${1}"
    _hits=""

    if
        command -v dpkg-query > /dev/null 2>&1
    then
        _dpkg_out="$(dpkg-query -S "/bin/${_name}" "/usr/bin/${_name}" "/usr/local/bin/${_name}" 2> /dev/null | sed -n "1p" || :)"

        if
            test -n "${_dpkg_out}"
        then
            _hits="${_hits}dpkg (${_dpkg_out}); "
        fi
    fi

    if
        command -v rpm > /dev/null 2>&1
    then
        _rpm_out="$(rpm -qf "/usr/bin/${_name}" "/bin/${_name}" 2> /dev/null | sed -n "1p" || :)"

        if
            test -n "${_rpm_out}"
        then
            _hits="${_hits}rpm (${_rpm_out}); "
        fi
    fi

    if
        command -v pacman > /dev/null 2>&1
    then
        _pac_out="$(pacman -Qo "/usr/bin/${_name}" 2> /dev/null | sed -n "1p" || :)"

        if
            test -n "${_pac_out}"
        then
            _hits="${_hits}pacman (${_pac_out}); "
        fi
    fi

    if
        command -v apk > /dev/null 2>&1
    then
        _apk_out="$(apk search -x "${_name}" 2> /dev/null | sed -n "1p" || :)"

        if
            test -n "${_apk_out}"
        then
            _hits="${_hits}apk (${_apk_out}); "
        fi
    fi

    if
        command -v flatpak > /dev/null 2>&1
    then
        _fp_out="$(flatpak list --app --columns=application 2> /dev/null | sed -n "/\.${_name}$/p" | sed -n "1p" || :)"

        if
            test -n "${_fp_out}"
        then
            _hits="${_hits}flatpak (${_fp_out}); "
        fi
    fi

    if
        command -v snap > /dev/null 2>&1
    then
        _snap_out="$(snap list 2> /dev/null | sed -n "s/^\(${_name}\)[ ][ ]*.*/\1/p" | sed -n "1p" || :)"

        if
            test -n "${_snap_out}"
        then
            _hits="${_hits}snap (${_snap_out}); "
        fi
    fi

    if
        command -v brew > /dev/null 2>&1
    then
        _brew_out="$(brew list --formula 2> /dev/null | sed -n "/^${_name}$/p" | sed -n "1p" || :)"

        if
            test -n "${_brew_out}"
        then
            _hits="${_hits}brew (${_brew_out}); "
        fi
    fi

    if
        test -n "${_hits}"
    then
        printf "%s\n" "${_hits%; }"

        exit 0
    fi

    exit 1
)

# Check for collisions. Sets `_lib_cmd__last_detail` with diagnostic text.
# Returns 0 (clear), 1 (invalid), 2 (active collision), or 3 (advisory warning).
_lib_cmd__check_collision()
{
    _lib_cmd__target="${1:-}"
    _lib_cmd__is_quiet="${2:-false}"
    _lib_cmd__last_detail=""

    if
        ! _lib_cmd__is_valid_name "${_lib_cmd__target}"
    then
        _lib_cmd__last_detail="Command name \`${_lib_cmd__target}\` contains invalid characters."

        if
            test "${_lib_cmd__is_quiet}" != "true"
        then
            printf "%s\n" "${_t_f_red:-}Error:${_t_reset:-} ${_lib_cmd__last_detail}" 1>&2
        fi

        return 1
    fi

    # Check active shell builtins, functions, aliases, and PATH executables.
    _lib_cmd__resolved="$(command -v "${_lib_cmd__target}" 2> /dev/null || :)"

    if
        test -n "${_lib_cmd__resolved}"
    then
        _lib_cmd__type_desc="$(type "${_lib_cmd__target}" 2> /dev/null | sed -n "1p" || printf "%s" "${_lib_cmd__resolved}")"
        _lib_cmd__last_detail="\`${_lib_cmd__target}\` is already in use on this system: ${_lib_cmd__type_desc}"

        if
            test "${_lib_cmd__is_quiet}" != "true"
        then
            printf "%s\n" "${_t_f_red:-}Collision:${_t_reset:-} ${_lib_cmd__last_detail}" 1>&2
        fi

        return 2
    fi

    # Check lightweight package-manager probes and common-tool list.
    _lib_cmd__pkg_hits="$(_lib_cmd__probe_pkg_managers "${_lib_cmd__target}" || :)"
    _lib_cmd__is_common="false"

    if
        _lib_cmd__in_common_list "${_lib_cmd__target}"
    then
        _lib_cmd__is_common="true"
    fi

    if
        test -n "${_lib_cmd__pkg_hits}" \
        || test "${_lib_cmd__is_common}" = "true"
    then
        _lib_cmd__notes=""

        if
            test "${_lib_cmd__target}" = "n"
        then
            _lib_cmd__notes="commonly used by the \`n\` Node.js version manager"
        elif
            test "${_lib_cmd__is_common}" = "true"
        then
            _lib_cmd__notes="listed as a common Unix or developer command"
        fi

        if
            test -n "${_lib_cmd__pkg_hits}"
        then
            if
                test -n "${_lib_cmd__notes}"
            then
                _lib_cmd__notes="${_lib_cmd__notes}; package manager matches: ${_lib_cmd__pkg_hits}"
            else
                _lib_cmd__notes="package manager matches: ${_lib_cmd__pkg_hits}"
            fi
        fi

        _lib_cmd__last_detail="\`${_lib_cmd__target}\` is not installed on \`PATH\`, but it is ${_lib_cmd__notes}."

        if
            test "${_lib_cmd__is_quiet}" != "true"
        then
            printf "%s\n" "${_t_f_yellow:-}Warning:${_t_reset:-} ${_lib_cmd__last_detail}" 1>&2
        fi

        return 3
    fi

    return 0
}

# END Collision data and helpers.

# BEGIN Direct execution entrypoint.

# Run standalone when executed directly rather than sourced.
if
    test -f "${0}" \
    && test "$(basename -- "${0}")" = "check-command-collision.sh"
then
    set -e

    _self_dir="$(cd -- "$(dirname -- "${0}")" && pwd)"

    if
        test -f "${_self_dir}/term.sh"
    then
        # shellcheck source=scripts/utils/term.sh
        \. "${_self_dir}/term.sh"
        _lib_term__init "auto"
    fi

    _is_quiet="false"
    _candidate=""

    while
        test "${#}" -gt 0
    do
        if
            test "${1}" = "-h" \
            || test "${1}" = "--help"
        then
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
                -- "${0}"

            exit 0
        elif
            test "${1}" = "-q" \
            || test "${1}" = "--quiet"
        then
            _is_quiet="true"
        elif
            test -z "${_candidate}"
        then
            _candidate="${1}"
        else
            printf "%s\n" "${_t_f_red:-}Error:${_t_reset:-} Unexpected argument \`${1}\`." 1>&2

            exit 1
        fi

        shift
    done

    if
        test -z "${_candidate}"
    then
        printf "%s\n" "${_t_f_red:-}Error:${_t_reset:-} Missing required \`<command-name>\` argument." 1>&2

        exit 1
    fi

    _rc="0"
    _lib_cmd__check_collision "${_candidate}" "${_is_quiet}" || _rc="$?"

    if
        test "${_rc}" -eq 0 \
        && test "${_is_quiet}" != "true"
    then
        printf "%s\n" "${_t_f_green:-}OK:${_t_reset:-} No collision detected for \`${_candidate}\`."
    fi

    exit "${_rc}"
fi

# END Direct execution entrypoint.
