#!/bin/sh
#
# NAME
#     gitmerge.sh - standalone POSIX guided-REPL Git merge and sync tool
#
# SYNOPSIS
#     gitmerge.sh [OPTIONS]
#
# DESCRIPTION
#     Provides a standalone, resumable, guided-REPL workflow for reconciling
#     diverged local and remote Git history in any Git repository. Stores
#     resumable state inside `$(git rev-parse --git-dir)/gitmerge/` so the
#     working tree stays clean and interrupted sessions can resume safely even
#     after manual edits or branch switches.
#
#     Presents high-level catch-all resolution actions first—defaulting on
#     Enter to keeping the newest version of every one-sided change—before
#     descending into per-file one-sided overrides, rename and move handling,
#     interactive hunk-by-hunk conflict resolution, branch-move workflows
#     with recursive target-branch collision handling, and final commit review.
#
#     At every selection prompt:
#         0             Exit cleanly while preserving resumable session state.
#         Enter         Select the default option where marked `[default]`.
#         ! <command>   Run a shell command inside the repo without leaving.
#         h / help      Display REPL input rules.
#         <integer>     Strictly matches the exact option number only.
#         <text>        Case-insensitive ordered fuzzy match (unique only).
#
# OPTIONS
#     -C, --repo PATH
#         Run inside the Git repository at PATH (default: current directory).
#     --remote NAME
#         Remote name to reconcile against (default: `origin`).
#     --branch NAME
#         Branch name to reconcile (default: current checked-out branch).
#     --target-ref REF
#         Explicit target Git ref instead of `<remote>/<branch>`.
#     --no-fetch
#         Skip `git fetch` before inspecting divergence.
#     --reset-state
#         Remove saved resumable state in `.git/gitmerge/` before starting.
#     --status
#         Print divergence and saved-state summary, then exit.
#     --no-color
#         Disable `tput` colours.
#     -h, --help
#         Print this help text and exit.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `git`, `sed`, `sort`, `wc`, `cp`, `rm`, `mkdir`.
#     - Optional `tput` for colours and `scripts/utils/term.sh` when present.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Completely standalone: works inside any Git repository with no
#     repository-specific assumptions.

if
    ! test -f "${0}"
then
    printf "%s\n" "Error: Execute \`gitmerge.sh\` as a file rather than sourcing or piping it." 1>&2

    # shellcheck disable=SC2317
    return 1 2> /dev/null || exit 1
fi

set -e

# BEGIN Load optional shared terminal module or standalone fallbacks.

_gm_script_dir="$(cd -- "$(dirname -- "${0}")" && pwd)"

if
    test -f "${_gm_script_dir}/term.sh"
then
    # shellcheck source=scripts/utils/term.sh
    \. "${_gm_script_dir}/term.sh"
elif
    test -f "${_gm_script_dir}/utils/term.sh"
then
    # shellcheck source=scripts/utils/term.sh
    \. "${_gm_script_dir}/utils/term.sh"
else
    _indent="    "
    _t_reset=""
    _t_bold=""
    _t_dim=""
    _t_f_red=""
    _t_f_green=""
    _t_f_yellow=""
    _t_f_blue=""
    _t_f_cyan=""

    _lib_term__init()
    {
        if
            test "${1:-auto}" = "never" \
            || ! test -t 1 \
            || ! command -v tput > /dev/null 2>&1
        then
            return 0
        fi

        _t_reset="$(tput sgr0 2> /dev/null || :)"
        _t_bold="$(tput bold 2> /dev/null || :)"
        _t_dim="$(tput dim 2> /dev/null || :)"
        _t_f_red="$(tput setaf 1 2> /dev/null || :)"
        _t_f_green="$(tput setaf 2 2> /dev/null || :)"
        _t_f_yellow="$(tput setaf 3 2> /dev/null || :)"
        _t_f_blue="$(tput setaf 4 2> /dev/null || :)"
        _t_f_cyan="$(tput setaf 6 2> /dev/null || :)"
    }

    _lib_term__print_err()
    {
        printf "%s\n" "${_t_f_red}Error:${_t_reset} ${1}" 1>&2
    }

    _lib_term__print_warn()
    {
        printf "%s\n" "${_t_f_yellow}Warning:${_t_reset} ${1}" 1>&2
    }

    _lib_term__print_hint()
    {
        printf "%s\n" "${_t_f_blue}Hint:${_t_reset} ${1}" 1>&2
    }

    _lib_term__mk_tmpdir()
    (
        _prefix="${1:-gitmerge}"
        _n="0"

        while
            test "${_n}" -lt 1000
        do
            _cand="/tmp/${_prefix}.$$.${_n}"

            if
                mkdir -- "${_cand}" 2> /dev/null
            then
                chmod 700 -- "${_cand}" 2> /dev/null || :
                printf "%s\n" "${_cand}"

                exit 0
            fi

            _n="$((_n + 1))"
        done

        printf "%s\n" "Error: Failed to allocate temporary directory." 1>&2

        exit 1
    )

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
fi

# END Load optional shared terminal module or standalone fallbacks.

# BEGIN Cleanup trap.

_gm_tmpdir=""
_gm_state_dir=""
_gm_is_dirty_state="false"

_on_exit()
{
    _exit_code="$?"

    if
        test -n "${_gm_tmpdir}" \
        && test -d "${_gm_tmpdir}"
    then
        rm -rf -- "${_gm_tmpdir}"
    fi

    exit "${_exit_code}"
}

trap _on_exit EXIT INT TERM HUP

# END Cleanup trap.

# BEGIN Parse command-line arguments.

_gm_repo_arg=""
_gm_remote="origin"
_gm_branch=""
_gm_target_ref=""
_gm_is_no_fetch="false"
_gm_is_reset_state="false"
_gm_is_status_only="false"
_gm_color_mode="auto"
_gm_depth="${GITMERGE_DEPTH:-0}"

while
    test "${#}" -gt 0
do
    if
        test "${1}" = "-h" \
        || test "${1}" = "--help"
    then
        _lib_term__print_help "${0}"

        exit 0
    elif
        test "${1}" = "-C" \
        || test "${1}" = "--repo"
    then
        shift

        if
            test "${#}" -eq 0
        then
            _lib_term__init "${_gm_color_mode}"
            _lib_term__print_err "Option \`--repo\` requires a path."

            exit 1
        fi

        _gm_repo_arg="${1}"
    elif
        test "${1}" = "--remote"
    then
        shift

        if
            test "${#}" -eq 0
        then
            _lib_term__init "${_gm_color_mode}"
            _lib_term__print_err "Option \`--remote\` requires a remote name."

            exit 1
        fi

        _gm_remote="${1}"
    elif
        test "${1}" = "--branch"
    then
        shift

        if
            test "${#}" -eq 0
        then
            _lib_term__init "${_gm_color_mode}"
            _lib_term__print_err "Option \`--branch\` requires a branch name."

            exit 1
        fi

        _gm_branch="${1}"
    elif
        test "${1}" = "--target-ref"
    then
        shift

        if
            test "${#}" -eq 0
        then
            _lib_term__init "${_gm_color_mode}"
            _lib_term__print_err "Option \`--target-ref\` requires a Git reference."

            exit 1
        fi

        _gm_target_ref="${1}"
    elif
        test "${1}" = "--no-fetch"
    then
        _gm_is_no_fetch="true"
    elif
        test "${1}" = "--reset-state"
    then
        _gm_is_reset_state="true"
    elif
        test "${1}" = "--status"
    then
        _gm_is_status_only="true"
    elif
        test "${1}" = "--no-color"
    then
        _gm_color_mode="never"
    else
        _lib_term__init "${_gm_color_mode}"
        _lib_term__print_err "Unknown option \`${1}\`."

        exit 1
    fi

    shift
done

_lib_term__init "${_gm_color_mode}"

if
    ! command -v git > /dev/null 2>&1
then
    _lib_term__print_err "Required command \`git\` was not found."

    exit 1
fi

if
    test -n "${_gm_repo_arg}"
then
    if
        ! test -d "${_gm_repo_arg}"
    then
        _lib_term__print_err "Repository path \`${_gm_repo_arg}\` does not exist."

        exit 1
    fi

    cd -- "${_gm_repo_arg}"
fi

if
    ! _gm_repo_root="$(git rev-parse --show-toplevel 2> /dev/null)"
then
    _lib_term__print_err "Current directory is not inside a Git repository."

    exit 1
fi

cd -- "${_gm_repo_root}"
_gm_git_dir="$(git rev-parse --git-dir)"

if
    test "${_gm_git_dir#/}" = "${_gm_git_dir}"
then
    _gm_git_dir="${_gm_repo_root}/${_gm_git_dir}"
fi

_gm_state_dir="${_gm_git_dir}/gitmerge"
_gm_session_file="${_gm_state_dir}/session.env"
_gm_decisions_file="${_gm_state_dir}/decisions.tsv"
_gm_history_file="${_gm_state_dir}/history.log"
_gm_tmpdir="$(_lib_term__mk_tmpdir "gitmerge")"
_gm_tab="$(printf "\t")"

if
    test "${_gm_is_reset_state}" = "true"
then
    rm -rf -- "${_gm_state_dir}"
fi

# END Parse command-line arguments.

# BEGIN REPL menu engine (strict integer, ordered fuzzy, `!` shell escape).

# Lowercase ASCII text with POSIX `sed`.
_gm_lower()
(
    printf "%s" "${1}" | sed "y/ABCDEFGHIJKLMNOPQRSTUVWXYZ/abcdefghijklmnopqrstuvwxyz/"
)

# Return 0 if query is a case-insensitive ordered subsequence of candidate.
_gm_fuzzy_matches()
(
    _cand="$(_gm_lower "${1}")"
    _q="$(_gm_lower "${2}")"

    if
        test -z "${_q}"
    then
        exit 1
    fi

    while
        test -n "${_q}"
    do
        _ch="${_q%"${_q#?}"}"
        _q="${_q#?}"

        if
            test "${_cand#*"${_ch}"}" = "${_cand}"
        then
            exit 1
        fi

        _cand="${_cand#*"${_ch}"}"
    done

    exit 0
)

# Print REPL help text.
_gm_print_repl_help()
{
    printf "%s\n" \
        "" \
        "${_t_bold}gitmerge REPL controls:${_t_reset}" \
        "${_indent}0            Exit and save resumable state in \`.git/gitmerge/\`." \
        "${_indent}Enter        Select the option marked \`[default]\` (if any)." \
        "${_indent}<integer>    Strictly matches the exact option number only." \
        "${_indent}<text>       Case-insensitive ordered fuzzy match (accepted only when unique)." \
        "${_indent}!<command>   Run a shell command in \`${_gm_repo_root}\` and return here." \
        "${_indent}h / help     Show this control reference." \
        ""
}

_gm_nav_came_back="false"

# Prompt a numbered menu loaded from a TSV file (`index<TAB>label`).
# Usage: _gm_prompt_menu <title> <menu_tsv> [default_idx] [back_idx]
# Sets `_gm_menu_choice` to the selected integer index (including 0 for Exit).
_gm_prompt_menu()
{
    _gm_m_title="${1}"
    _gm_m_file="${2}"
    _gm_m_default="${3:-}"
    _gm_m_back_idx="${4:-}"
    _gm_menu_choice=""

    if
        test "${_gm_nav_came_back}" = "true" \
        && test -n "${_gm_m_back_idx}"
    then
        _gm_m_default="${_gm_m_back_idx}"
    fi

    while
        :
    do
        printf "\n%s%s%s\n" "${_t_bold}" "${_gm_m_title}" "${_t_reset}"

        while
            IFS="${_gm_tab}" read -r _m_idx _m_lbl
        do
            if
                test -n "${_gm_m_default}" \
                && test "${_m_idx}" = "${_gm_m_default}"
            then
                printf "  %s%s.%s %s %s[default]%s\n" \
                    "${_t_bold}${_t_f_cyan}" "${_m_idx}" "${_t_reset}" "${_m_lbl}" "${_t_f_green}" "${_t_reset}"
            else
                printf "  %s%s.%s %s\n" "${_t_bold}" "${_m_idx}" "${_t_reset}" "${_m_lbl}"
            fi
        done \
        < "${_gm_m_file}"

        if
            test -n "${_gm_m_default}"
        then
            printf "%s" "gitmerge [${_gm_m_default}] (h=help, !cmd=shell): "
        else
            printf "%s" "gitmerge (h=help, !cmd=shell): "
        fi

        if
            ! IFS="" read -r _m_in
        then
            _gm_menu_choice="0"

            break
        fi

        # Handle `!` shell escape.
        if
            test "${_m_in#!}" != "${_m_in}"
        then
            _m_shell_cmd="${_m_in#!}"
            _m_shell_cmd="$(printf "%s" "${_m_shell_cmd}" | sed "s/^[ ]*//")"

            if
                test -z "${_m_shell_cmd}"
            then
                _lib_term__print_hint "Provide a shell command after \`!\`, for example \`!git status\`."
            else
                _sh_rc="0"
                (cd -- "${_gm_repo_root}" && sh -c "${_m_shell_cmd}") || _sh_rc="$?"

                if
                    test "${_sh_rc}" -ne 0
                then
                    _lib_term__print_warn "Shell command exited with status ${_sh_rc}."
                fi
            fi

            continue
        fi

        # Handle empty input (Enter -> default).
        if
            test -z "${_m_in}"
        then
            if
                test -n "${_gm_m_default}"
            then
                _gm_menu_choice="${_gm_m_default}"

                break
            fi

            _lib_term__print_warn "No default option on this menu. Enter an option number or fuzzy text."

            continue
        fi

        _m_in_low="$(_gm_lower "${_m_in}")"

        if
            test "${_m_in_low}" = "h" \
            || test "${_m_in_low}" = "help" \
            || test "${_m_in_low}" = "?"
        then
            _gm_print_repl_help

            continue
        fi

        # Strict integer check: integer-only input must match an exact option index.
        _m_is_int="$(printf "%s" "${_m_in}" | sed -n "/^[0-9][0-9]*$/p")"

        if
            test -n "${_m_is_int}"
        then
            _m_found="false"

            while
                IFS="${_gm_tab}" read -r _m_idx _m_lbl
            do
                if
                    test "${_m_idx}" = "${_m_in}"
                then
                    _m_found="true"

                    break
                fi
            done \
            < "${_gm_m_file}"

            if
                test "${_m_found}" = "true"
            then
                _gm_menu_choice="${_m_in}"

                break
            fi

            _lib_term__print_err "Invalid option index \`${_m_in}\`."

            continue
        fi

        # Non-integer input: unique case-insensitive ordered fuzzy match.
        _m_match_count="0"
        _m_match_idx=""
        _m_match_lbl=""
        _m_ambig_file="${_gm_tmpdir}/ambig.txt"
        : > "${_m_ambig_file}"

        while
            IFS="${_gm_tab}" read -r _m_idx _m_lbl
        do
            if
                _gm_fuzzy_matches "${_m_lbl}" "${_m_in}"
            then
                _m_match_count="$((_m_match_count + 1))"
                _m_match_idx="${_m_idx}"
                _m_match_lbl="${_m_lbl}"
                printf "%s%s. %s\n" "${_indent}" "${_m_idx}" "${_m_lbl}" >> "${_m_ambig_file}"
            fi
        done \
        < "${_gm_m_file}"

        if
            test "${_m_match_count}" -eq 1
        then
            printf "%s%s%s\n" "${_t_dim}" "-> Selected ${_m_match_idx}. ${_m_match_lbl}" "${_t_reset}"
            _gm_menu_choice="${_m_match_idx}"

            break
        elif
            test "${_m_match_count}" -gt 1
        then
            _lib_term__print_warn "Ambiguous input \`${_m_in}\` matched ${_m_match_count} options:"
            cat -- "${_m_ambig_file}" 1>&2
        else
            _lib_term__print_err "No menu option matched \`${_m_in}\`."
        fi
    done

    if
        test -n "${_gm_m_back_idx}" \
        && test "${_gm_menu_choice}" = "${_gm_m_back_idx}"
    then
        _gm_nav_came_back="true"
    else
        _gm_nav_came_back="false"
    fi

    return 0
}

# Prompt a free-text input with optional `!` shell escape (no `0. Exit.` item).
_gm_prompt_text()
{
    _gm_t_prompt="${1}"
    _gm_t_default="${2:-}"
    _gm_text_val=""

    while
        :
    do
        if
            test -n "${_gm_t_default}"
        then
            printf "%s [%s]: " "${_gm_t_prompt}" "${_gm_t_default}"
        else
            printf "%s: " "${_gm_t_prompt}"
        fi

        if
            ! IFS="" read -r _t_in
        then
            _gm_text_val=""

            return 1
        fi

        if
            test "${_t_in#!}" != "${_t_in}"
        then
            _t_cmd="$(printf "%s" "${_t_in#!}" | sed "s/^[ ]*//")"

            if
                test -n "${_t_cmd}"
            then
                (cd -- "${_gm_repo_root}" && sh -c "${_t_cmd}") || :
            fi

            continue
        fi

        _gm_text_val="${_t_in:-${_gm_t_default}}"

        return 0
    done
}

# END REPL menu engine.

# BEGIN State persistence and divergence classification.

# Save resumable session metadata into `.git/gitmerge/session.env`.
_gm_save_session()
{
    mkdir -p -- "${_gm_state_dir}"

    printf "%s\n" \
        "_saved_branch=\"${_gm_branch}\"" \
        "_saved_remote=\"${_gm_remote}\"" \
        "_saved_target_ref=\"${_gm_target_ref}\"" \
        "_saved_base_sha=\"${_gm_base_sha}\"" \
        "_saved_local_sha=\"${_gm_local_sha}\"" \
        "_saved_remote_sha=\"${_gm_remote_sha}\"" \
        > "${_gm_session_file}"

    if
        ! test -f "${_gm_decisions_file}"
    then
        : > "${_gm_decisions_file}"
    fi

    if
        ! test -f "${_gm_history_file}"
    then
        : > "${_gm_history_file}"
    fi
}

# Record one file decision (`path<TAB>action`) and append undo history.
_gm_record_decision()
{
    _dec_path="${1}"
    _dec_action="${2}"
    _dec_tmp="${_gm_tmpdir}/dec_update.tsv"

    mkdir -p -- "${_gm_state_dir}"
    : > "${_dec_tmp}"

    if
        test -f "${_gm_decisions_file}"
    then
        while
            IFS="${_gm_tab}" read -r _d_p _d_a
        do
            if
                test "${_d_p}" != "${_dec_path}" \
                && test -n "${_d_p}"
            then
                printf "%s%s%s\n" "${_d_p}" "${_gm_tab}" "${_d_a}" >> "${_dec_tmp}"
            fi
        done \
        < "${_gm_decisions_file}"
    fi

    printf "%s%s%s\n" "${_dec_path}" "${_gm_tab}" "${_dec_action}" >> "${_dec_tmp}"
    cp -- "${_dec_tmp}" "${_gm_decisions_file}"
    printf "%s%s%s\n" "${_dec_path}" "${_gm_tab}" "${_dec_action}" >> "${_gm_history_file}"
}

# Look up previously recorded decision for a path. Prints action or empty.
_gm_get_decision()
(
    _want="${1}"

    if
        ! test -f "${_gm_decisions_file}"
    then
        exit 0
    fi

    while
        IFS="${_gm_tab}" read -r _d_p _d_a
    do
        if
            test "${_d_p}" = "${_want}"
        then
            printf "%s\n" "${_d_a}"

            exit 0
        fi
    done \
    < "${_gm_decisions_file}"
)

# Resolve current branch, target ref, merge-base, and file change buckets.
_gm_analyze_state()
{
    if
        test -z "${_gm_branch}"
    then
        _gm_branch="$(git symbolic-ref --short HEAD 2> /dev/null || printf "%s" "HEAD")"
    fi

    if
        test -z "${_gm_target_ref}"
    then
        _gm_target_ref="${_gm_remote}/${_gm_branch}"
    fi

    if
        ! git rev-parse --verify "${_gm_target_ref}" > /dev/null 2>&1
    then
        _lib_term__print_err "Target reference \`${_gm_target_ref}\` does not exist."
        _lib_term__print_hint "Fetch the remote first or pass \`--target-ref <ref>\`."

        return 1
    fi

    _gm_local_sha="$(git rev-parse HEAD)"
    _gm_remote_sha="$(git rev-parse "${_gm_target_ref}")"
    _gm_base_sha="$(git merge-base "${_gm_local_sha}" "${_gm_remote_sha}" 2> /dev/null || :)"

    if
        test -z "${_gm_base_sha}"
    then
        _lib_term__print_err "No common ancestor found between \`HEAD\` and \`${_gm_target_ref}\`."

        return 1
    fi

    _gm_ahead_local="$(git rev-list --count "${_gm_base_sha}..${_gm_local_sha}")"
    _gm_ahead_remote="$(git rev-list --count "${_gm_base_sha}..${_gm_remote_sha}")"
    _gm_dirty_count="$(git status --porcelain | wc -l | sed "s/[ ]//g")"

    # Build 3-way file change lists relative to merge-base.
    _gm_local_changes="${_gm_tmpdir}/local_changes.tsv"
    _gm_remote_changes="${_gm_tmpdir}/remote_changes.tsv"
    _gm_local_only="${_gm_tmpdir}/local_only.tsv"
    _gm_remote_only="${_gm_tmpdir}/remote_only.tsv"
    _gm_both_sides="${_gm_tmpdir}/both_sides.tsv"
    _gm_renames="${_gm_tmpdir}/renames.tsv"

    # Local changes include committed HEAD plus working tree changes vs merge-base.
    git diff -M --name-status "${_gm_base_sha}" > "${_gm_local_changes}"

    # Include untracked files as local additions (`A`).
    git ls-files --others --exclude-standard \
    | while
        IFS="" read -r _u_path
    do
        printf "A%s%s\n" "${_gm_tab}" "${_u_path}" >> "${_gm_local_changes}"
    done

    # Remote changes vs merge-base.
    git diff -M --name-status "${_gm_base_sha}" "${_gm_remote_sha}" > "${_gm_remote_changes}"

    : > "${_gm_local_only}"
    : > "${_gm_remote_only}"
    : > "${_gm_both_sides}"
    : > "${_gm_renames}"

    # Index path lookup tables.
    _gm_l_paths="${_gm_tmpdir}/l_paths.txt"
    _gm_r_paths="${_gm_tmpdir}/r_paths.txt"
    : > "${_gm_l_paths}"
    : > "${_gm_r_paths}"

    while
        IFS="${_gm_tab}" read -r _st _p1 _p2
    do
        if
            test "${_st#R}" != "${_st}"
        then
            printf "local%s%s%s%s%s%s\n" "${_gm_tab}" "${_st}" "${_gm_tab}" "${_p1}" "${_gm_tab}" "${_p2}" >> "${_gm_renames}"
            printf "%s\n%s\n" "${_p1}" "${_p2}" >> "${_gm_l_paths}"
        elif
            test -n "${_p1}"
        then
            printf "%s\n" "${_p1}" >> "${_gm_l_paths}"
        fi
    done \
    < "${_gm_local_changes}"

    while
        IFS="${_gm_tab}" read -r _st _p1 _p2
    do
        if
            test "${_st#R}" != "${_st}"
        then
            printf "remote%s%s%s%s%s%s\n" "${_gm_tab}" "${_st}" "${_gm_tab}" "${_p1}" "${_gm_tab}" "${_p2}" >> "${_gm_renames}"
            printf "%s\n%s\n" "${_p1}" "${_p2}" >> "${_gm_r_paths}"
        elif
            test -n "${_p1}"
        then
            printf "%s\n" "${_p1}" >> "${_gm_r_paths}"
        fi
    done \
    < "${_gm_remote_changes}"

    # Helper to test exact membership in a newline-separated path file.
    _gm_in_path_file()
    (
        _needle="${1}"
        _hay="${2}"

        while
            IFS="" read -r _h
        do
            if
                test "${_h}" = "${_needle}"
            then
                exit 0
            fi
        done \
        < "${_hay}"

        exit 1
    )

    # Classify local changes into local-only vs two-sided.
    while
        IFS="${_gm_tab}" read -r _st _p1 _p2
    do
        if
            test "${_st#R}" != "${_st}"
        then
            if
                _gm_in_path_file "${_p1}" "${_gm_r_paths}" \
                || _gm_in_path_file "${_p2}" "${_gm_r_paths}"
            then
                printf "%s%s%s->%s\n" "${_p2}" "${_gm_tab}" "local-rename(${_p1})" "${_p2}" >> "${_gm_both_sides}"
            else
                printf "%s%s%s%s%s\n" "${_st}" "${_gm_tab}" "${_p1}" "${_gm_tab}" "${_p2}" >> "${_gm_local_only}"
            fi

            continue
        fi

        if
            _gm_in_path_file "${_p1}" "${_gm_r_paths}"
        then
            printf "%s%s%s\n" "${_p1}" "${_gm_tab}" "${_st}" >> "${_gm_both_sides}"
        else
            printf "%s%s%s\n" "${_st}" "${_gm_tab}" "${_p1}" >> "${_gm_local_only}"
        fi
    done \
    < "${_gm_local_changes}"

    # Classify remote changes into remote-only (skipping those already in both_sides).
    while
        IFS="${_gm_tab}" read -r _st _p1 _p2
    do
        if
            test "${_st#R}" != "${_st}"
        then
            if
                ! _gm_in_path_file "${_p1}" "${_gm_l_paths}" \
                && ! _gm_in_path_file "${_p2}" "${_gm_l_paths}"
            then
                printf "%s%s%s%s%s\n" "${_st}" "${_gm_tab}" "${_p1}" "${_gm_tab}" "${_p2}" >> "${_gm_remote_only}"
            fi

            continue
        fi

        if
            ! _gm_in_path_file "${_p1}" "${_gm_l_paths}"
        then
            printf "%s%s%s\n" "${_st}" "${_gm_tab}" "${_p1}" >> "${_gm_remote_only}"
        fi
    done \
    < "${_gm_remote_changes}"

    _gm_cnt_local_only="$(wc -l < "${_gm_local_only}" | sed "s/[ ]//g")"
    _gm_cnt_remote_only="$(wc -l < "${_gm_remote_only}" | sed "s/[ ]//g")"
    _gm_cnt_both="$(wc -l < "${_gm_both_sides}" | sed "s/[ ]//g")"
    _gm_cnt_renames="$(wc -l < "${_gm_renames}" | sed "s/[ ]//g")"

    return 0
}

# Print a concise overview of divergence and file buckets.
_gm_print_summary()
{
    printf "%s\n" \
        "" \
        "${_t_bold}=== gitmerge Summary (${_gm_branch} <-> ${_gm_target_ref}) ===${_t_reset}" \
        "  Merge base:         ${_gm_base_sha}" \
        "  Local HEAD:         ${_gm_local_sha} (${_gm_ahead_local} commit(s) ahead, ${_gm_dirty_count} uncommitted working-tree item(s))" \
        "  Target ref:         ${_gm_remote_sha} (${_gm_ahead_remote} commit(s) ahead)" \
        "  One-sided local:    ${_gm_cnt_local_only} file(s)" \
        "  One-sided remote:   ${_gm_cnt_remote_only} file(s)" \
        "  Two-sided overlap:  ${_gm_cnt_both} file(s)" \
        "  Detected renames:   ${_gm_cnt_renames}"

    if
        test -s "${_gm_decisions_file}"
    then
        _d_cnt="$(wc -l < "${_gm_decisions_file}" | sed "s/[ ]//g")"
        printf "  Recorded decisions: %s\n" "${_d_cnt}"
    fi
}

# END State persistence and divergence classification.

# BEGIN File-level and hunk-level resolution actions.

# Apply a single file version from a given commit SHA (`base`, `local`, `remote`), or delete it.
_gm_apply_file_choice()
{
    _f_path="${1}"
    _f_mode="${2}"

    if
        test "${_f_mode}" = "delete"
    then
        git rm -f --ignore-unmatch -- "${_f_path}" > /dev/null 2>&1 || :
        rm -f -- "${_f_path}"
        _gm_record_decision "${_f_path}" "delete"
    elif
        test "${_f_mode}" = "base"
    then
        if
            git cat-file -e "${_gm_base_sha}:${_f_path}" 2> /dev/null
        then
            git checkout "${_gm_base_sha}" -- "${_f_path}"
            git add -- "${_f_path}"
        else
            git rm -f --ignore-unmatch -- "${_f_path}" > /dev/null 2>&1 || :
            rm -f -- "${_f_path}"
        fi

        _gm_record_decision "${_f_path}" "base"
    elif
        test "${_f_mode}" = "remote"
    then
        if
            git cat-file -e "${_gm_remote_sha}:${_f_path}" 2> /dev/null
        then
            git checkout "${_gm_remote_sha}" -- "${_f_path}"
            git add -- "${_f_path}"
        else
            git rm -f --ignore-unmatch -- "${_f_path}" > /dev/null 2>&1 || :
            rm -f -- "${_f_path}"
        fi

        _gm_record_decision "${_f_path}" "remote"
    elif
        test "${_f_mode}" = "local"
    then
        if
            test -e "${_f_path}"
        then
            git add -- "${_f_path}"
        else
            git rm -f --ignore-unmatch -- "${_f_path}" > /dev/null 2>&1 || :
        fi

        _gm_record_decision "${_f_path}" "local"
    fi
}

# Apply newest version for every one-sided remote or local change.
_gm_apply_all_one_sided_newest()
{
    _applied="0"

    while
        IFS="${_gm_tab}" read -r _st _p1 _p2
    do
        if
            test "${_st#R}" != "${_st}"
        then
            # Remote renamed `_p1` -> `_p2`.
            _gm_apply_file_choice "${_p1}" "delete"
            _gm_apply_file_choice "${_p2}" "remote"
            _applied="$((_applied + 1))"
        elif
            test "${_st}" = "D"
        then
            _gm_apply_file_choice "${_p1}" "delete"
            _applied="$((_applied + 1))"
        elif
            test -n "${_p1}"
        then
            _gm_apply_file_choice "${_p1}" "remote"
            _applied="$((_applied + 1))"
        fi
    done \
    < "${_gm_remote_only}"

    while
        IFS="${_gm_tab}" read -r _st _p1 _p2
    do
        if
            test "${_st#R}" != "${_st}"
        then
            _gm_apply_file_choice "${_p1}" "delete"
            _gm_apply_file_choice "${_p2}" "local"
            _applied="$((_applied + 1))"
        elif
            test "${_st}" = "D"
        then
            _gm_apply_file_choice "${_p1}" "delete"
            _applied="$((_applied + 1))"
        elif
            test -n "${_p1}"
        then
            _gm_apply_file_choice "${_p1}" "local"
            _applied="$((_applied + 1))"
        fi
    done \
    < "${_gm_local_only}"

    printf "%s\n" "${_t_f_green}Applied newest version for ${_applied} one-sided change(s).${_t_reset}"
}

# Walk one-sided changes interactively (keep newest, prefer common ancestor, or delete).
_gm_walk_one_sided()
{
    _combined="${_gm_tmpdir}/one_sided_all.tsv"
    : > "${_combined}"

    while
        IFS="${_gm_tab}" read -r _st _p1 _p2
    do
        if
            test "${_st#R}" != "${_st}"
        then
            printf "remote%s%s%s%s%s%s\n" "${_gm_tab}" "${_st}" "${_gm_tab}" "${_p1}" "${_gm_tab}" "${_p2}" >> "${_combined}"
        elif
            test -n "${_p1}"
        then
            printf "remote%s%s%s%s%s\n" "${_gm_tab}" "${_st}" "${_gm_tab}" "${_p1}" "${_gm_tab}" >> "${_combined}"
        fi
    done \
    < "${_gm_remote_only}"

    while
        IFS="${_gm_tab}" read -r _st _p1 _p2
    do
        if
            test "${_st#R}" != "${_st}"
        then
            printf "local%s%s%s%s%s%s\n" "${_gm_tab}" "${_st}" "${_gm_tab}" "${_p1}" "${_gm_tab}" "${_p2}" >> "${_combined}"
        elif
            test -n "${_p1}"
        then
            printf "local%s%s%s%s%s\n" "${_gm_tab}" "${_st}" "${_gm_tab}" "${_p1}" "${_gm_tab}" >> "${_combined}"
        fi
    done \
    < "${_gm_local_only}"

    _total_one="$(wc -l < "${_combined}" | sed "s/[ ]//g")"

    if
        test "${_total_one}" -eq 0
    then
        printf "%s\n" "No one-sided changes to review."

        return 0
    fi

    _idx="1"

    while
        test "${_idx}" -le "${_total_one}"
    do
        _row="$(sed -n "${_idx}p" -- "${_combined}")"
        _side="$(printf "%s" "${_row}" | sed "s/${_gm_tab}.*//")"
        _rest="${_row#*"${_gm_tab}"}"
        _st="${_rest%%"${_gm_tab}"*}"
        _rest="${_rest#*"${_gm_tab}"}"
        _p1="${_rest%%"${_gm_tab}"*}"
        _p2="${_rest#*"${_gm_tab}"}"

        _disp="${_p1}"

        if
            test -n "${_p2}"
        then
            _disp="${_p1} -> ${_p2}"
        fi

        _prev_dec="$(_gm_get_decision "${_p2:-${_p1}}")"
        _menu_f="${_gm_tmpdir}/one_menu.tsv"
        printf "%s\n" \
            "0${_gm_tab}Exit." \
            "1${_gm_tab}Keep newest (${_side} ${_st})" \
            "2${_gm_tab}Prefer unchanged common-ancestor version (merge-base)" \
            "3${_gm_tab}Delete file" \
            "4${_gm_tab}Show diff from merge-base" \
            "5${_gm_tab}Skip / defer" \
            "6${_gm_tab}Go back to previous file" \
            "7${_gm_tab}Return to main menu" \
            > "${_menu_f}"

        _title="One-sided [${_idx}/${_total_one}] (${_side} ${_st}): ${_disp}"

        if
            test -n "${_prev_dec}"
        then
            _title="${_title} [prior: ${_prev_dec}]"
        fi

        _one_back="6"

        if
            test "${_idx}" -le 1
        then
            _one_back="7"
        fi

        _gm_prompt_menu "${_title}" "${_menu_f}" "1" "${_one_back}"

        if
            test "${_gm_menu_choice}" = "0"
        then
            _gm_save_session
            printf "%s\n" "Session saved to \`${_gm_state_dir}\`."

            exit 0
        elif
            test "${_gm_menu_choice}" = "1"
        then
            if
                test -n "${_p2}"
            then
                _gm_apply_file_choice "${_p1}" "delete"
                _gm_apply_file_choice "${_p2}" "${_side}"
            elif
                test "${_st}" = "D"
            then
                _gm_apply_file_choice "${_p1}" "delete"
            else
                _gm_apply_file_choice "${_p1}" "${_side}"
            fi

            _idx="$((_idx + 1))"
        elif
            test "${_gm_menu_choice}" = "2"
        then
            if
                test -n "${_p2}"
            then
                _gm_apply_file_choice "${_p2}" "delete"
            fi

            _gm_apply_file_choice "${_p1}" "base"
            _idx="$((_idx + 1))"
        elif
            test "${_gm_menu_choice}" = "3"
        then
            _gm_apply_file_choice "${_p1}" "delete"

            if
                test -n "${_p2}"
            then
                _gm_apply_file_choice "${_p2}" "delete"
            fi

            _idx="$((_idx + 1))"
        elif
            test "${_gm_menu_choice}" = "4"
        then
            if
                test "${_side}" = "remote"
            then
                git diff "${_gm_base_sha}" "${_gm_remote_sha}" -- "${_p1}" ${_p2:+"${_p2}"} || :
            else
                git diff "${_gm_base_sha}" -- "${_p1}" ${_p2:+"${_p2}"} || :
            fi
        elif
            test "${_gm_menu_choice}" = "5"
        then
            _idx="$((_idx + 1))"
        elif
            test "${_gm_menu_choice}" = "6"
        then
            if
                test "${_idx}" -gt 1
            then
                _idx="$((_idx - 1))"
            else
                _lib_term__print_hint "Already at the first one-sided file."
            fi
        elif
            test "${_gm_menu_choice}" = "7"
        then
            _gm_nav_came_back="true"

            return 0
        fi
    done
}

# Interactively resolve 3-way conflict hunks inside one file via `git merge-file`.
_gm_resolve_hunks_interactive()
{
    _h_path="${1}"
    _h_base="${_gm_tmpdir}/h_base"
    _h_local="${_gm_tmpdir}/h_local"
    _h_remote="${_gm_tmpdir}/h_remote"
    _h_merged="${_gm_tmpdir}/h_merged"
    _h_out="${_gm_tmpdir}/h_out"

    if
        git cat-file -e "${_gm_base_sha}:${_h_path}" 2> /dev/null
    then
        git show "${_gm_base_sha}:${_h_path}" > "${_h_base}"
    else
        : > "${_h_base}"
    fi

    if
        test -f "${_h_path}"
    then
        cp -- "${_h_path}" "${_h_local}"
    else
        : > "${_h_local}"
    fi

    if
        git cat-file -e "${_gm_remote_sha}:${_h_path}" 2> /dev/null
    then
        git show "${_gm_remote_sha}:${_h_path}" > "${_h_remote}"
    else
        : > "${_h_remote}"
    fi

    cp -- "${_h_local}" "${_h_merged}"

    _mf_rc="0"
    git merge-file -L "LOCAL" -L "BASE" -L "REMOTE" "${_h_merged}" "${_h_base}" "${_h_remote}" || _mf_rc="$?"

    if
        test "${_mf_rc}" -eq 0
    then
        cp -- "${_h_merged}" "${_h_path}"
        git add -- "${_h_path}"
        _gm_record_decision "${_h_path}" "auto-3way"
        printf "%s\n" "${_t_f_green}Clean 3-way merge:${_t_reset} \`${_h_path}\` merged with zero conflicting hunks."

        return 0
    fi

    # Walk each `<<<<<<<` ... `=======` ... `>>>>>>>` conflict block on FD 3 so stdin stays free for prompts.
    : > "${_h_out}"
    _h_state="normal"
    _h_num="0"
    _h_blk_local="${_gm_tmpdir}/blk_local"
    _h_blk_remote="${_gm_tmpdir}/blk_remote"

    exec 3< "${_h_merged}"

    while
        IFS="" read -r _hline <&3 \
        || test -n "${_hline}"
    do
        if
            test "${_hline#<<<<<<< }" != "${_hline}"
        then
            _h_state="local"
            _h_num="$((_h_num + 1))"
            : > "${_h_blk_local}"
            : > "${_h_blk_remote}"

            continue
        elif
            test "${_hline}" = "=======" \
            && test "${_h_state}" = "local"
        then
            _h_state="remote"

            continue
        elif
            test "${_hline#>>>>>>> }" != "${_hline}" \
            && test "${_h_state}" = "remote"
        then
            _h_state="normal"

            printf "\n%s--- Conflict hunk #%s in %s ---%s\n" "${_t_bold}${_t_f_yellow}" "${_h_num}" "${_h_path}" "${_t_reset}"
            printf "%s[LOCAL]%s\n" "${_t_f_cyan}" "${_t_reset}"
            sed "s/^/  | /" -- "${_h_blk_local}"
            printf "%s[REMOTE]%s\n" "${_t_f_green}" "${_t_reset}"
            sed "s/^/  | /" -- "${_h_blk_remote}"

            _hm_file="${_gm_tmpdir}/hunk_menu.tsv"
            printf "%s\n" \
                "0${_gm_tab}Exit." \
                "1${_gm_tab}Keep LOCAL hunk" \
                "2${_gm_tab}Keep REMOTE hunk" \
                "3${_gm_tab}Keep BOTH (LOCAL then REMOTE)" \
                "4${_gm_tab}Keep BOTH (REMOTE then LOCAL)" \
                "5${_gm_tab}Drop both hunks" \
                > "${_hm_file}"

            _gm_prompt_menu "Resolve hunk #${_h_num} in ${_h_path}" "${_hm_file}" "1"

            if
                test "${_gm_menu_choice}" = "0"
            then
                exec 3<&-
                _gm_save_session

                exit 0
            elif
                test "${_gm_menu_choice}" = "1"
            then
                cat -- "${_h_blk_local}" >> "${_h_out}"
            elif
                test "${_gm_menu_choice}" = "2"
            then
                cat -- "${_h_blk_remote}" >> "${_h_out}"
            elif
                test "${_gm_menu_choice}" = "3"
            then
                cat -- "${_h_blk_local}" >> "${_h_out}"
                cat -- "${_h_blk_remote}" >> "${_h_out}"
            elif
                test "${_gm_menu_choice}" = "4"
            then
                cat -- "${_h_blk_remote}" >> "${_h_out}"
                cat -- "${_h_blk_local}" >> "${_h_out}"
            fi

            continue
        fi

        if
            test "${_h_state}" = "local"
        then
            printf "%s\n" "${_hline}" >> "${_h_blk_local}"
        elif
            test "${_h_state}" = "remote"
        then
            printf "%s\n" "${_hline}" >> "${_h_blk_remote}"
        else
            printf "%s\n" "${_hline}" >> "${_h_out}"
        fi
    done

    exec 3<&-

    cp -- "${_h_out}" "${_h_path}"
    git add -- "${_h_path}"
    _gm_record_decision "${_h_path}" "hunk-merged"
    printf "%s\n" "${_t_f_green}Resolved:${_t_reset} Staged hunk-merged \`${_h_path}\`."
}

# Walk two-sided overlapping files with 3-way diff, hunk picker, editor, or whole-file picks.
_gm_walk_two_sided()
{
    if
        test "${_gm_cnt_both}" -eq 0
    then
        printf "%s\n" "No two-sided overlapping files to resolve."

        return 0
    fi

    _idx="1"

    while
        test "${_idx}" -le "${_gm_cnt_both}"
    do
        _row="$(sed -n "${_idx}p" -- "${_gm_both_sides}")"
        _c_path="${_row%%"${_gm_tab}"*}"
        _prev_dec="$(_gm_get_decision "${_c_path}")"

        _cm_file="${_gm_tmpdir}/conflict_menu.tsv"
        printf "%s\n" \
            "0${_gm_tab}Exit." \
            "1${_gm_tab}Interactive 3-way hunk merge" \
            "2${_gm_tab}Show 3-way diff (base vs local and base vs remote)" \
            "3${_gm_tab}Keep whole LOCAL file" \
            "4${_gm_tab}Keep whole REMOTE file" \
            "5${_gm_tab}Prefer common-ancestor (merge-base) file" \
            "6${_gm_tab}Delete file" \
            "7${_gm_tab}Open conflict markers in editor (\${VISUAL:-\${EDITOR:-vi}})" \
            "8${_gm_tab}Skip / defer" \
            "9${_gm_tab}Go back to previous conflict" \
            "10${_gm_tab}Return to main menu" \
            > "${_cm_file}"

        _ctitle="Two-sided conflict [${_idx}/${_gm_cnt_both}]: ${_c_path}"

        if
            test -n "${_prev_dec}"
        then
            _ctitle="${_ctitle} [prior: ${_prev_dec}]"
        fi

        _two_back="9"

        if
            test "${_idx}" -le 1
        then
            _two_back="10"
        fi

        _gm_prompt_menu "${_ctitle}" "${_cm_file}" "1" "${_two_back}"

        if
            test "${_gm_menu_choice}" = "0"
        then
            _gm_save_session
            printf "%s\n" "Session saved to \`${_gm_state_dir}\`."

            exit 0
        elif
            test "${_gm_menu_choice}" = "1"
        then
            _gm_resolve_hunks_interactive "${_c_path}"
            _idx="$((_idx + 1))"
        elif
            test "${_gm_menu_choice}" = "2"
        then
            printf "\n%s=== Merge-base -> LOCAL (%s) ===%s\n" "${_t_f_cyan}" "${_c_path}" "${_t_reset}"
            git diff "${_gm_base_sha}" -- "${_c_path}" || :
            printf "\n%s=== Merge-base -> REMOTE (%s) ===%s\n" "${_t_f_green}" "${_c_path}" "${_t_reset}"
            git diff "${_gm_base_sha}" "${_gm_remote_sha}" -- "${_c_path}" || :
        elif
            test "${_gm_menu_choice}" = "3"
        then
            _gm_apply_file_choice "${_c_path}" "local"
            _idx="$((_idx + 1))"
        elif
            test "${_gm_menu_choice}" = "4"
        then
            _gm_apply_file_choice "${_c_path}" "remote"
            _idx="$((_idx + 1))"
        elif
            test "${_gm_menu_choice}" = "5"
        then
            _gm_apply_file_choice "${_c_path}" "base"
            _idx="$((_idx + 1))"
        elif
            test "${_gm_menu_choice}" = "6"
        then
            _gm_apply_file_choice "${_c_path}" "delete"
            _idx="$((_idx + 1))"
        elif
            test "${_gm_menu_choice}" = "7"
        then
            _ed_base="${_gm_tmpdir}/ed_base"
            _ed_rem="${_gm_tmpdir}/ed_rem"

            if
                git cat-file -e "${_gm_base_sha}:${_c_path}" 2> /dev/null
            then
                git show "${_gm_base_sha}:${_c_path}" > "${_ed_base}"
            else
                : > "${_ed_base}"
            fi

            if
                git cat-file -e "${_gm_remote_sha}:${_c_path}" 2> /dev/null
            then
                git show "${_gm_remote_sha}:${_c_path}" > "${_ed_rem}"
            else
                : > "${_ed_rem}"
            fi

            git merge-file -L "LOCAL" -L "BASE" -L "REMOTE" "${_c_path}" "${_ed_base}" "${_ed_rem}" || :
            "${VISUAL:-${EDITOR:-vi}}" "${_c_path}"
            git add -- "${_c_path}"
            _gm_record_decision "${_c_path}" "edited"
            _idx="$((_idx + 1))"
        elif
            test "${_gm_menu_choice}" = "8"
        then
            _idx="$((_idx + 1))"
        elif
            test "${_gm_menu_choice}" = "9"
        then
            if
                test "${_idx}" -gt 1
            then
                _idx="$((_idx - 1))"
            fi
        elif
            test "${_gm_menu_choice}" = "10"
        then
            _gm_nav_came_back="true"

            return 0
        fi
    done
}

# END File-level and hunk-level resolution actions.

# BEGIN Branch-move workflows with recursive target-branch collision handling.

# Check whether a branch exists locally or on the configured remote.
_gm_branch_exists()
(
    _b="${1}"

    if
        git show-ref --verify --quiet "refs/heads/${_b}" \
        || git show-ref --verify --quiet "refs/remotes/${_gm_remote}/${_b}"
    then
        exit 0
    fi

    exit 1
)

# Move local state to a named branch and sync the current branch to remote.
_gm_move_local_to_branch()
{
    while
        :
    do
        if
            ! _gm_prompt_text "Target branch name for your local work" ""
        then
            return 0
        fi

        _dst_branch="${_gm_text_val}"

        if
            test -z "${_dst_branch}"
        then
            _lib_term__print_warn "Branch name cannot be empty."

            continue
        fi

        if
            ! git check-ref-format --branch "${_dst_branch}" > /dev/null 2>&1
        then
            _lib_term__print_err "\`${_dst_branch}\` is not a valid Git branch name."

            continue
        fi

        if
            _gm_branch_exists "${_dst_branch}"
        then
            _col_menu="${_gm_tmpdir}/branch_col.tsv"
            printf "%s\n" \
                "0${_gm_tab}Exit." \
                "1${_gm_tab}Choose a different branch name" \
                "2${_gm_tab}Recurse: launch nested gitmerge against \`${_dst_branch}\`" \
                "3${_gm_tab}Go back" \
                > "${_col_menu}"

            _gm_prompt_menu "Branch \`${_dst_branch}\` already exists" "${_col_menu}" "1" "3"

            if
                test "${_gm_menu_choice}" = "0"
            then
                _gm_save_session

                exit 0
            elif
                test "${_gm_menu_choice}" = "1"
            then
                continue
            elif
                test "${_gm_menu_choice}" = "2"
            then
                if
                    test "${_gm_depth}" -ge 5
                then
                    _lib_term__print_err "Maximum recursive gitmerge depth (5) reached."

                    return 1
                fi

                _rec_ref="${_dst_branch}"

                if
                    ! git show-ref --verify --quiet "refs/heads/${_dst_branch}"
                then
                    _rec_ref="${_gm_remote}/${_dst_branch}"
                fi

                GITMERGE_DEPTH="$((_gm_depth + 1))" \
                    "${0}" --repo "${_gm_repo_root}" --remote "${_gm_remote}" \
                    --branch "${_gm_branch}" --target-ref "${_rec_ref}" --no-fetch --reset-state

                return 0
            else
                return 0
            fi
        fi

        # Create the new branch from current local state and reset original branch to remote.
        _orig_branch="${_gm_branch}"
        git checkout -b "${_dst_branch}"

        if
            test -n "$(git status --porcelain)"
        then
            git add -A
            git commit -m "Save local work on ${_dst_branch}"
        fi

        git branch -f "${_orig_branch}" "${_gm_remote_sha}"
        rm -rf -- "${_gm_state_dir}"

        printf "%s\n" \
            "${_t_f_green}Done:${_t_reset} Local work moved to branch \`${_dst_branch}\` (checked out)." \
            "${_indent}Local \`${_orig_branch}\` now matches \`${_gm_target_ref}\` (${_gm_remote_sha})." \
            "${_indent}Run \`git push -u ${_gm_remote} ${_dst_branch}\` when ready to push."

        exit 0
    done
}

# Preserve ahead remote branch under a named archive branch and keep local on current branch.
_gm_move_remote_to_branch()
{
    while
        :
    do
        if
            ! _gm_prompt_text "Archive branch name for ahead remote \`${_gm_target_ref}\`" ""
        then
            return 0
        fi

        _arch_branch="${_gm_text_val}"

        if
            test -z "${_arch_branch}"
        then
            _lib_term__print_warn "Branch name cannot be empty."

            continue
        fi

        if
            ! git check-ref-format --branch "${_arch_branch}" > /dev/null 2>&1
        then
            _lib_term__print_err "\`${_arch_branch}\` is not a valid Git branch name."

            continue
        fi

        if
            _gm_branch_exists "${_arch_branch}"
        then
            _col_menu="${_gm_tmpdir}/rem_col.tsv"
            printf "%s\n" \
                "0${_gm_tab}Exit." \
                "1${_gm_tab}Choose a different archive branch name" \
                "2${_gm_tab}Recurse: launch nested gitmerge against \`${_arch_branch}\`" \
                "3${_gm_tab}Go back" \
                > "${_col_menu}"

            _gm_prompt_menu "Branch \`${_arch_branch}\` already exists" "${_col_menu}" "1" "3"

            if
                test "${_gm_menu_choice}" = "0"
            then
                _gm_save_session

                exit 0
            elif
                test "${_gm_menu_choice}" = "1"
            then
                continue
            elif
                test "${_gm_menu_choice}" = "2"
            then
                _rec_ref="${_arch_branch}"

                if
                    ! git show-ref --verify --quiet "refs/heads/${_arch_branch}"
                then
                    _rec_ref="${_gm_remote}/${_arch_branch}"
                fi

                GITMERGE_DEPTH="$((_gm_depth + 1))" \
                    "${0}" --repo "${_gm_repo_root}" --remote "${_gm_remote}" \
                    --branch "${_gm_branch}" --target-ref "${_rec_ref}" --no-fetch --reset-state

                return 0
            else
                return 0
            fi
        fi

        git branch "${_arch_branch}" "${_gm_remote_sha}"
        rm -rf -- "${_gm_state_dir}"

        printf "%s\n" \
            "${_t_f_green}Done:${_t_reset} Created local archive branch \`${_arch_branch}\` at \`${_gm_remote_sha}\`." \
            "${_indent}Current branch \`${_gm_branch}\` keeps your local history untouched." \
            "${_indent}Push the archive branch with \`git push ${_gm_remote} ${_arch_branch}\` before updating \`${_gm_branch}\`."

        exit 0
    done
}

# END Branch-move workflows.

# BEGIN Finalize merge commit.

# Verify no conflict markers remain, review staged diff, and optionally commit.
_gm_finalize_merge()
{
    # Scan tracked staged files for unresolved conflict markers.
    _marker_hits=""

    for \
        _staged in $(git diff --cached --name-only)
    do
        if
            test -f "${_staged}"
        then
            _hit="$(sed -n "/^<<<<<<< /p; /^>>>>>>> /p" -- "${_staged}" | sed -n "1p")"

            if
                test -n "${_hit}"
            then
                _marker_hits="${_marker_hits} ${_staged}"
            fi
        fi
    done

    if
        test -n "${_marker_hits}"
    then
        _lib_term__print_err "Unresolved conflict markers still exist in:${_marker_hits}"

        return 1
    fi

    printf "\n%s=== Staged resolution preview ===%s\n" "${_t_bold}" "${_t_reset}"
    git status -sb
    git diff --cached --stat

    _fin_menu="${_gm_tmpdir}/fin_menu.tsv"
    printf "%s\n" \
        "0${_gm_tab}Exit (keep staged changes and saved state)." \
        "1${_gm_tab}Create merge commit recording both parents (${_gm_local_sha} + ${_gm_remote_sha})" \
        "2${_gm_tab}Leave changes staged without committing and clear gitmerge state" \
        "3${_gm_tab}Return to main menu" \
        > "${_fin_menu}"

    _gm_prompt_menu "Finalize resolution" "${_fin_menu}" "1" "3"

    if
        test "${_gm_menu_choice}" = "0"
    then
        _gm_save_session

        exit 0
    elif
        test "${_gm_menu_choice}" = "1"
    then
        _default_msg="Merge ${_gm_target_ref} into ${_gm_branch}"
        _gm_prompt_text "Merge commit message" "${_default_msg}" || _gm_text_val="${_default_msg}"
        _tree_sha="$(git write-tree)"
        _new_commit="$(printf "%s\n" "${_gm_text_val}" | git commit-tree "${_tree_sha}" -p "${_gm_local_sha}" -p "${_gm_remote_sha}")"
        git reset --soft "${_new_commit}"
        rm -rf -- "${_gm_state_dir}"

        printf "%s\n" "${_t_f_green}Merged:${_t_reset} Created merge commit \`${_new_commit}\` on \`${_gm_branch}\`."

        exit 0
    elif
        test "${_gm_menu_choice}" = "2"
    then
        rm -rf -- "${_gm_state_dir}"
        printf "%s\n" "${_t_f_green}Done:${_t_reset} Resolution remains staged in the Git index; gitmerge state cleared."

        exit 0
    fi
}

# END Finalize merge commit.

# BEGIN Main entrypoint and resumable session loop.

if
    test "${_gm_is_no_fetch}" != "true" \
    && test -z "${_gm_target_ref}"
then
    if
        git remote get-url "${_gm_remote}" > /dev/null 2>&1
    then
        git fetch --quiet "${_gm_remote}" || _lib_term__print_warn "Failed to fetch \`${_gm_remote}\`; using cached remote refs."
    fi
fi

_gm_analyze_state

if
    test "${_gm_is_status_only}" = "true"
then
    _gm_print_summary

    if
        test -f "${_gm_session_file}"
    then
        printf "  Saved session:      %s\n" "${_gm_session_file}"
    else
        printf "  Saved session:      none\n"
    fi

    exit 0
fi

# Detect existing saved session and external manual changes since last run.
if
    test -f "${_gm_session_file}"
then
    _saved_branch=""
    _saved_base_sha=""
    _saved_local_sha=""
    _saved_remote_sha=""
    # shellcheck disable=SC1090
    \. "${_gm_session_file}"

    _drift_note=""

    if
        test "${_saved_branch}" != "${_gm_branch}"
    then
        _drift_note="${_drift_note} branch changed (${_saved_branch} -> ${_gm_branch});"
    fi

    if
        test "${_saved_local_sha}" != "${_gm_local_sha}"
    then
        _drift_note="${_drift_note} local HEAD changed;"
    fi

    if
        test "${_saved_remote_sha}" != "${_gm_remote_sha}"
    then
        _drift_note="${_drift_note} remote HEAD changed;"
    fi

    if
        test "${_gm_ahead_remote}" -eq 0
    then
        printf "%s\n" "${_t_f_green}Resolved externally:${_t_reset} \`${_gm_branch}\` already contains \`${_gm_target_ref}\`. Clearing stale gitmerge state."
        rm -rf -- "${_gm_state_dir}"

        exit 0
    fi

    _res_menu="${_gm_tmpdir}/resume_menu.tsv"
    printf "%s\n" \
        "0${_gm_tab}Exit." \
        "1${_gm_tab}Resume saved gitmerge session" \
        "2${_gm_tab}Discard saved state and start fresh from current Git state" \
        > "${_res_menu}"

    _res_title="Found saved gitmerge session in .git/gitmerge/"

    if
        test -n "${_drift_note}"
    then
        _res_title="${_res_title} (changes detected:${_drift_note%;})"
    fi

    _gm_prompt_menu "${_res_title}" "${_res_menu}" "1"

    if
        test "${_gm_menu_choice}" = "0"
    then
        exit 0
    elif
        test "${_gm_menu_choice}" = "2"
    then
        rm -rf -- "${_gm_state_dir}"
    fi
fi

# Handle trivial non-diverged cases cleanly.
if
    test "${_gm_ahead_remote}" -eq 0 \
    && test "${_gm_ahead_local}" -eq 0 \
    && test "${_gm_dirty_count}" -eq 0
then
    printf "%s\n" "${_t_f_green}Up to date:${_t_reset} \`${_gm_branch}\` matches \`${_gm_target_ref}\`."
    rm -rf -- "${_gm_state_dir}"

    exit 0
fi

if
    test "${_gm_ahead_remote}" -eq 0
then
    printf "%s\n" "${_t_f_green}No remote changes to merge:${_t_reset} \`${_gm_branch}\` is ${_gm_ahead_local} commit(s) ahead of \`${_gm_target_ref}\`."
    rm -rf -- "${_gm_state_dir}"

    exit 0
fi

if
    test "${_gm_ahead_local}" -eq 0 \
    && test "${_gm_dirty_count}" -eq 0
then
    _ff_menu="${_gm_tmpdir}/ff_menu.tsv"
    printf "%s\n" \
        "0${_gm_tab}Exit." \
        "1${_gm_tab}Fast-forward \`${_gm_branch}\` to \`${_gm_target_ref}\`" \
        "2${_gm_tab}Open full guided merge menu anyway" \
        > "${_ff_menu}"

    _gm_print_summary
    _gm_prompt_menu "Clean fast-forward available" "${_ff_menu}" "1"

    if
        test "${_gm_menu_choice}" = "0"
    then
        exit 0
    elif
        test "${_gm_menu_choice}" = "1"
    then
        git merge --ff-only "${_gm_target_ref}"
        rm -rf -- "${_gm_state_dir}"

        exit 0
    fi
fi

_gm_save_session

while
    :
do
    _gm_print_summary

    _main_menu="${_gm_tmpdir}/main_menu.tsv"
    printf "%s\n" \
        "0${_gm_tab}Exit (save resumable state)." \
        "1${_gm_tab}Keep newest for all one-sided changes, then resolve remaining conflicts" \
        "2${_gm_tab}Decide per file for one-sided changes (newest, delete, or common ancestor)" \
        "3${_gm_tab}Resolve two-sided overlapping files (${_gm_cnt_both})" \
        "4${_gm_tab}Discard local changes and reset to \`${_gm_target_ref}\` (optional stash)" \
        "5${_gm_tab}Force-keep all local files over \`${_gm_target_ref}\`" \
        "6${_gm_tab}Move local work to a named branch and sync \`${_gm_branch}\` to remote" \
        "7${_gm_tab}Archive ahead remote to a named branch and keep local on \`${_gm_branch}\`" \
        "8${_gm_tab}Review staged changes and finalize merge" \
        "9${_gm_tab}Undo staged progress and re-scan repository" \
        > "${_main_menu}"

    _gm_prompt_menu "Main resolution menu" "${_main_menu}" "1"

    if
        test "${_gm_menu_choice}" = "0"
    then
        _gm_save_session
        printf "%s\n" "Saved resumable state in \`${_gm_state_dir}\`."

        exit 0
    elif
        test "${_gm_menu_choice}" = "1"
    then
        _gm_apply_all_one_sided_newest

        if
            test "${_gm_cnt_both}" -gt 0
        then
            _gm_walk_two_sided
        fi

        _gm_finalize_merge || :
    elif
        test "${_gm_menu_choice}" = "2"
    then
        _gm_walk_one_sided
    elif
        test "${_gm_menu_choice}" = "3"
    then
        _gm_walk_two_sided
    elif
        test "${_gm_menu_choice}" = "4"
    then
        _st_menu="${_gm_tmpdir}/discard_menu.tsv"
        printf "%s\n" \
            "0${_gm_tab}Exit." \
            "1${_gm_tab}Stash uncommitted files first, then reset \`${_gm_branch}\` to \`${_gm_target_ref}\`" \
            "2${_gm_tab}Hard reset \`${_gm_branch}\` to \`${_gm_target_ref}\` without stashing" \
            "3${_gm_tab}Go back" \
            > "${_st_menu}"

        _gm_prompt_menu "Confirm discarding local changes" "${_st_menu}" "1" "3"

        if
            test "${_gm_menu_choice}" = "0"
        then
            _gm_save_session

            exit 0
        elif
            test "${_gm_menu_choice}" = "1"
        then
            if
                test -n "$(git status --porcelain)"
            then
                git stash push -u -m "gitmerge backup before reset to ${_gm_target_ref}"
            fi

            git reset --hard "${_gm_remote_sha}"
            rm -rf -- "${_gm_state_dir}"
            printf "%s\n" "${_t_f_green}Reset:${_t_reset} \`${_gm_branch}\` now matches \`${_gm_target_ref}\`."

            exit 0
        elif
            test "${_gm_menu_choice}" = "2"
        then
            git reset --hard "${_gm_remote_sha}"
            rm -rf -- "${_gm_state_dir}"
            printf "%s\n" "${_t_f_green}Reset:${_t_reset} \`${_gm_branch}\` now matches \`${_gm_target_ref}\`."

            exit 0
        fi
    elif
        test "${_gm_menu_choice}" = "5"
    then
        git add -A
        printf "%s\n" "${_t_f_yellow}Staged:${_t_reset} All local files staged to override \`${_gm_target_ref}\`."
        _gm_finalize_merge || :
    elif
        test "${_gm_menu_choice}" = "6"
    then
        _gm_move_local_to_branch
    elif
        test "${_gm_menu_choice}" = "7"
    then
        _gm_move_remote_to_branch
    elif
        test "${_gm_menu_choice}" = "8"
    then
        _gm_finalize_merge || :
    elif
        test "${_gm_menu_choice}" = "9"
    then
        git reset --mixed HEAD > /dev/null 2>&1 || :
        : > "${_gm_decisions_file}"
        _gm_analyze_state
        printf "%s\n" "${_t_f_yellow}Reset:${_t_reset} Cleared staged resolution progress and re-scanned repository."
    fi
done

# END Main entrypoint and resumable session loop.
