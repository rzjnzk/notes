#!/bin/sh
#
# NAME
#     notes-reader.sh - POSIX quick-reference CLI for the notes repository
#
# SYNOPSIS
#     notes-reader.sh [OPTIONS] [QUERY_OR_PATH...]
#     n [OPTIONS] [QUERY_OR_PATH...]
#
# DESCRIPTION
#     Quickly browse and print reference notes from `src/` on the command line.
#     Built-in POSIX commands handle `--tree` listing and exact path lookup
#     (`n git`, `n sh/sed`, or `n languages/sql.md`) with zero external
#     dependencies. Interactive fuzzy browsing and content search delegate to
#     the external `dir-file-search` command when installed on `PATH`, or offer
#     an optional dependency-install hook and degrade cleanly to built-in tree
#     listing when absent.
#
#     When printing a single note by default, strips the top-level `#` title,
#     the authorship block, and HTML comments so only reference content is
#     printed. When printing multiple notes, keeps each note's title and
#     prepends a standout file-path banner before each note.
#
# OPTIONS
#     --authorship
#         Include visible authorship notices in rendered output.
#     --check-highlighters
#         Report detected code-block syntax highlighters and offer install.
#     --color
#         Force `tput` colour output even when stdout is not a terminal.
#     --comments
#         Include HTML comments such as copyright lines and source delimiters.
#     -e, --editor
#         Open selected note files in `VISUAL`, `EDITOR`, or `vi`.
#     --headings-only
#         Apply heading colour hierarchy only, leaving body text unstyled.
#     --no-color, --plain
#         Disable all terminal colour and formatting attributes.
#     -s, --search QUERY
#         Run interactive or content search via external `dir-file-search`.
#     -t, --tree
#         Print the directory tree of `src/` and exit.
#     --title
#         Keep the leading `#` title even when printing a single note.
#     -h, --help
#         Print this help text and exit.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `sed`, `find`, `sort`, `wc`.
#     - Optional `tput` for terminal colour rendering.
#     - Optional external `dir-file-search` on `PATH` for interactive fuzzy
#       browsing and content search. Set `NOTES_SEARCH_REPO` to override the
#       default repository URL (`https://github.com/rzjnzk/dir-file-search`).
#     - Optional syntax highlighters (`bat`, `batcat`, `pygmentize`,
#       `highlight`, or `chroma`) for fenced code blocks.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Invoked via the immutable symlink `bin/n` or any user-configured command
#     name wired by `install.sh`.

if
    ! test -f "${0}"
then
    printf "%s\n" "Error: Execute \`notes-reader.sh\` as a file rather than sourcing or piping it." 1>&2

    # shellcheck disable=SC2317
    return 1 2> /dev/null || exit 1
fi

set -e

# BEGIN Locate repository root and load shared modules.

_resolve_self_dir()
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
            printf "%s\n" "Error: Too many symbolic link levels resolving \`${1}\`." 1>&2

            exit 1
        fi

        _dir="$(cd -- "$(dirname -- "${_target}")" && pwd)"
        # shellcheck disable=SC2012
        _dest="$(ls -ld -- "${_target}" | sed "s/^.* -> //")"

        if
            test "${_dest#/}" = "${_dest}"
        then
            _target="${_dir}/${_dest}"
        else
            _target="${_dest}"
        fi
    done

    cd -- "$(dirname -- "${_target}")" && pwd
)

_script_dir="$(_resolve_self_dir "${0}")"
_repo_root="$(cd -- "${_script_dir}/.." && pwd)"
_notes_src_dir="${_repo_root}/src"
_utils_dir="${_script_dir}/utils"
_search_cmd="${NOTES_SEARCH_CMD:-dir-file-search}"
_search_repo="${NOTES_SEARCH_REPO:-https://github.com/rzjnzk/dir-file-search}"

# shellcheck source=scripts/utils/term.sh
\. "${_utils_dir}/term.sh"
# shellcheck source=scripts/utils/render-md.sh
\. "${_utils_dir}/render-md.sh"

# END Locate repository root and load shared modules.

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

# BEGIN Built-in POSIX tree listing and external search helpers.

# Print relative Markdown file paths under `src/` sorted alphabetically.
_list_notes()
(
    _root="${1%/}"
    find "${_root}" -type f -name "*.md" \
    | sed "s#^${_root}/##" \
    | sort
)

# Print a clean directory tree of `src/` using pure POSIX `sh`, `find`, `sed`.
_print_tree()
(
    _root="${1%/}"
    printf "%s%s%s\n" "${_t_bold}" "src/" "${_t_reset}"
    _prev_dir=""

    _list_notes "${_root}" \
    | while
        IFS="" read -r _rel
    do
        _dir="$(dirname -- "${_rel}")"
        _base="$(basename -- "${_rel}")"

        if
            test "${_dir}" = "."
        then
            printf "  %s\n" "${_base}"
        else
            if
                test "${_dir}" != "${_prev_dir}"
            then
                printf "  %s%s/%s\n" "${_t_f_cyan}" "${_dir}" "${_t_reset}"
                _prev_dir="${_dir}"
            fi

            printf "    %s\n" "${_base}"
        fi
    done
)

# Offer transparent installation of external `dir-file-search` if absent.
_offer_search_install()
{
    _reason="${1:-interactive fuzzy browsing and content search}"
    _install_root="${XDG_DATA_HOME:-${HOME}/.local/share}/dir-file-search"

    printf "%s\n" \
        "" \
        "${_t_bold}Optional dependency: \`${_search_cmd}\`${_t_reset}" \
        "Interactive search (${_reason}) is provided by the standalone \`${_search_cmd}\` tool." \
        "Repository: ${_search_repo}" \
        "Built-in \`--tree\` listing and exact note paths such as \`n git\` or \`n sh/logging\` work without it."

    if
        ! test -t 0 \
        || ! test -t 1
    then
        _lib_term__print_hint "Install \`${_search_cmd}\` from ${_search_repo} or pass an exact note path under \`src/\`."

        return 1
    fi

    if
        ! command -v git > /dev/null 2>&1
    then
        _lib_term__print_hint "Install \`git\` or download \`${_search_cmd}\` manually from ${_search_repo}."

        return 1
    fi

    printf "%s" "Clone and install \`${_search_cmd}\` from ${_search_repo} into \`${_install_root}\` now? [y/N]: "
    IFS="" read -r _ans || _ans=""

    if
        test "${_ans}" != "y" \
        && test "${_ans}" != "Y" \
        && test "${_ans}" != "yes" \
        && test "${_ans}" != "YES"
    then
        printf "%s\n" "Skipped. Pass an exact path such as \`n git\` or run \`n --tree\` to inspect available notes."

        return 1
    fi

    mkdir -p -- "$(dirname -- "${_install_root}")"

    if
        test -d "${_install_root}/.git"
    then
        if
            ! git -C "${_install_root}" pull --ff-only
        then
            _lib_term__print_warn "Could not update \`${_install_root}\`."

            return 1
        fi
    else
        if
            ! git clone -- "${_search_repo}" "${_install_root}"
        then
            _lib_term__print_warn "Could not clone ${_search_repo}. Verify the repository exists and is accessible, or set \`NOTES_SEARCH_REPO\`."

            return 1
        fi
    fi

    if
        test -x "${_install_root}/install.sh"
    then
        "${_install_root}/install.sh"
    else
        _lib_term__print_hint "Cloned to \`${_install_root}\`, but no executable \`install.sh\` was found. Follow its README to place \`${_search_cmd}\` on \`PATH\`."
    fi

    if
        command -v "${_search_cmd}" > /dev/null 2>&1
    then
        return 0
    fi

    return 1
}

# Delegate interactive selection or search to external `dir-file-search`.
_delegate_external_search()
(
    _mode="${1}"
    _query="${2}"

    if
        test "${_mode}" = "search"
    then
        exec "${_search_cmd}" --dir "${_notes_src_dir}" --search "${_query}"
    elif
        test -n "${_query}"
    then
        exec "${_search_cmd}" --dir "${_notes_src_dir}" --query "${_query}"
    else
        exec "${_search_cmd}" --dir "${_notes_src_dir}"
    fi
)

# END Built-in POSIX tree listing and external search helpers.

# BEGIN Parse command-line arguments.

_color_mode="auto"
_style_mode="full"
_is_keep_authorship="false"
_is_keep_comments="false"
_is_force_title="false"
_is_tree_only="false"
_is_open_editor="false"
_is_check_highlighters="false"
_search_query=""
_is_search_mode="false"
_is_end_opts="false"

_tmpdir="$(_lib_term__mk_tmpdir "notes_reader")"
_args_file="${_tmpdir}/pos_args.txt"
: > "${_args_file}"

while
    test "${#}" -gt 0
do
    if
        test "${_is_end_opts}" = "false"
    then
        if
            test "${1}" = "--"
        then
            _is_end_opts="true"
            shift

            continue
        elif
            test "${1}" = "-h" \
            || test "${1}" = "--help"
        then
            _lib_term__print_help "${_script_dir}/notes-reader.sh"

            exit 0
        elif
            test "${1}" = "--authorship"
        then
            _is_keep_authorship="true"
            shift

            continue
        elif
            test "${1}" = "--comments"
        then
            _is_keep_comments="true"
            shift

            continue
        elif
            test "${1}" = "--title"
        then
            _is_force_title="true"
            shift

            continue
        elif
            test "${1}" = "--color"
        then
            _color_mode="always"
            shift

            continue
        elif
            test "${1}" = "--no-color" \
            || test "${1}" = "--plain"
        then
            _color_mode="never"
            _style_mode="plain"
            shift

            continue
        elif
            test "${1}" = "--headings-only"
        then
            _style_mode="headings-only"
            shift

            continue
        elif
            test "${1}" = "-t" \
            || test "${1}" = "--tree"
        then
            _is_tree_only="true"
            shift

            continue
        elif
            test "${1}" = "-e" \
            || test "${1}" = "--editor"
        then
            _is_open_editor="true"
            shift

            continue
        elif
            test "${1}" = "--check-highlighters"
        then
            _is_check_highlighters="true"
            shift

            continue
        elif
            test "${1}" = "-s" \
            || test "${1}" = "--search"
        then
            shift

            if
                test "${#}" -eq 0
            then
                _lib_term__init "${_color_mode}"
                _lib_term__print_err "Option \`--search\` requires a query argument."

                exit 1
            fi

            _is_search_mode="true"
            _search_query="${1}"
            shift

            continue
        elif
            test "${1#-}" != "${1}" \
            && test "${1}" != "-"
        then
            _lib_term__init "${_color_mode}"
            _lib_term__print_err "Unknown option \`${1}\`."
            _lib_term__print_hint "Run with \`--help\` to inspect supported options."

            exit 1
        fi
    fi

    printf "%s\n" "${1}" >> "${_args_file}"
    shift
done

_lib_term__init "${_color_mode}"

if
    ! test -d "${_notes_src_dir}"
then
    _lib_term__print_err "Notes directory \`${_notes_src_dir}\` does not exist."

    exit 1
fi

# END Parse command-line arguments.

# BEGIN Handle single-purpose modes.

if
    test "${_is_check_highlighters}" = "true"
then
    _lib_md__offer_highlighter_install "${_notes_src_dir}"

    exit 0
fi

if
    test "${_is_tree_only}" = "true"
then
    _print_tree "${_notes_src_dir}"

    exit 0
fi

if
    test "${_is_search_mode}" = "true"
then
    if
        command -v "${_search_cmd}" > /dev/null 2>&1 \
        || _offer_search_install "content search for \`${_search_query}\`"
    then
        _delegate_external_search "search" "${_search_query}"

        exit 0
    fi

    exit 1
fi

# END Handle single-purpose modes.

# BEGIN Resolve target note selection.

_selected_file="${_tmpdir}/selected.txt"
: > "${_selected_file}"
_arg_count="$(wc -l < "${_args_file}" | sed "s/[ ]//g")"

if
    test "${_arg_count}" -eq 0
then
    if
        test -t 0 \
        && test -t 1
    then
        if
            command -v "${_search_cmd}" > /dev/null 2>&1
        then
            _delegate_external_search "browse" ""

            exit 0
        fi

        _print_tree "${_notes_src_dir}"
        _offer_search_install "interactive fuzzy browsing" || :

        if
            command -v "${_search_cmd}" > /dev/null 2>&1
        then
            _delegate_external_search "browse" ""
        fi

        exit 0
    else
        _print_tree "${_notes_src_dir}"

        exit 0
    fi
else
    while
        IFS="" read -r _q
    do
        _q_trimmed="${_q#src/}"
        _q_trimmed="${_q_trimmed%/}"

        if
            test -f "${_notes_src_dir}/${_q_trimmed}"
        then
            printf "%s\n" "${_q_trimmed}" >> "${_selected_file}"

            continue
        elif
            test -f "${_notes_src_dir}/${_q_trimmed}.md"
        then
            printf "%s\n" "${_q_trimmed}.md" >> "${_selected_file}"

            continue
        elif
            test -f "${_notes_src_dir}/${_q_trimmed}/README.md"
        then
            printf "%s\n" "${_q_trimmed}/README.md" >> "${_selected_file}"

            continue
        fi

        if
            test -t 0 \
            && test -t 1 \
            && {
                command -v "${_search_cmd}" > /dev/null 2>&1 \
                || _offer_search_install "fuzzy lookup for \`${_q}\`"
            }
        then
            _delegate_external_search "query" "${_q_trimmed}"

            exit 0
        fi

        _lib_term__print_err "No exact note matched \`${_q}\`."
        _lib_term__print_hint "Run \`n --tree\` to inspect exact paths, or install \`${_search_cmd}\` (${_search_repo}) for fuzzy matching."

        exit 1
    done \
    < "${_args_file}"
fi

# Deduplicate selected files while preserving order.
_dedup_file="${_tmpdir}/selected_dedup.txt"
: > "${_dedup_file}"

while
    IFS="" read -r _sel
do
    if
        test -z "${_sel}"
    then
        continue
    fi

    _already="false"

    while
        IFS="" read -r _seen
    do
        if
            test "${_seen}" = "${_sel}"
        then
            _already="true"

            break
        fi
    done \
    < "${_dedup_file}"

    if
        test "${_already}" = "false"
    then
        printf "%s\n" "${_sel}" >> "${_dedup_file}"
    fi
done \
< "${_selected_file}"

_sel_count="$(wc -l < "${_dedup_file}" | sed "s/[ ]//g")"

if
    test "${_sel_count}" -eq 0
then
    exit 0
fi

# END Resolve target note selection.

# BEGIN Open in editor or render to stdout.

if
    test "${_is_open_editor}" = "true"
then
    _editor="${VISUAL:-${EDITOR:-vi}}"
    set --

    while
        IFS="" read -r _sel
    do
        set -- "${@}" "${_notes_src_dir}/${_sel}"
    done \
    < "${_dedup_file}"

    "${_editor}" "${@}"

    exit 0
fi

_highlighter="$(_lib_md__detect_highlighter)"
_note_idx="0"

while
    IFS="" read -r _sel
do
    _note_idx="$((_note_idx + 1))"
    _abs_file="${_notes_src_dir}/${_sel}"

    if
        test "${_sel_count}" -eq 1
    then
        _is_strip_title="true"

        if
            test "${_is_force_title}" = "true"
        then
            _is_strip_title="false"
        fi

        printf "%s%s%s\n\n" "${_t_dim}" "${_sel}" "${_t_reset}"
    else
        _is_strip_title="false"

        if
            test "${_note_idx}" -gt 1
        then
            printf "\n"
        fi

        printf "%s\n" \
            "${_lib_term__sep}============================================================${_t_reset}" \
            "${_lib_term__sep}  ${_sel}${_t_reset}" \
            "${_lib_term__sep}============================================================${_t_reset}" \
            ""
    fi

    _lib_md__render_file \
        "${_abs_file}" \
        "${_tmpdir}" \
        "${_is_keep_authorship}" \
        "${_is_keep_comments}" \
        "${_is_strip_title}" \
        "${_style_mode}" \
        "${_highlighter}"
done \
< "${_dedup_file}"

# END Open in editor or render to stdout.
