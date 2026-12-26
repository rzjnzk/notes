#!/bin/sh
#
# NAME
#     git-repo.sh - shared Git, GitHub, validation, and menu helpers for `notes`
#
# SYNOPSIS
#     \. "/path/to/scripts/utils/git-repo.sh"
#
# DESCRIPTION
#     Provides reusable POSIX `sh` helpers shared across `scripts/manage.sh`
#     and `scripts/pr.sh`: branch detection, GitHub remote slug extraction,
#     push-permission checks via `gh`, local note validation, remote sync
#     delegating divergence to `scripts/gitmerge.sh`, and numbered interactive
#     menu input with sticky Back-as-default navigation.
#
# OPTIONS
#     None. Source this file after `scripts/utils/term.sh`.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `git`, `sed`, `wc`.
#     - `scripts/utils/term.sh`.
#     - Optional `node` for `.github/scripts/validate-notes.mjs`.
#     - Optional `gh` for GitHub repository permission checks.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Variables and functions use `_lib_git__` and `_lib_menu__` namespaces.

# BEGIN Sticky Back-as-default menu helper.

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

# END Sticky Back-as-default menu helper.

# BEGIN Git, GitHub, and validation helpers.

# Resolve current branch name, falling back to `master` or `main`.
_lib_git__detect_branch()
(
    _cur="$(git symbolic-ref --short HEAD 2> /dev/null || :)"

    if
        test -n "${_cur}"
    then
        printf "%s\n" "${_cur}"

        exit 0
    fi

    if
        git show-ref --verify --quiet "refs/heads/master"
    then
        printf "%s\n" "master"
    elif
        git show-ref --verify --quiet "refs/heads/main"
    then
        printf "%s\n" "main"
    else
        printf "%s\n" "master"
    fi
)

# Parse GitHub `owner/repo` slug from a remote URL if it points to GitHub.
_lib_git__github_slug()
(
    _url="$(git remote get-url "${1}" 2> /dev/null || :)"

    if
        test -z "${_url}"
    then
        exit 0
    fi

    printf "%s\n" "${_url}" \
    | sed -n \
        "
            s/^https:\/\/github\.com\///p;
            s/^git@github\.com://p;
            s/^ssh:\/\/git@github\.com\///p;
        " \
    | sed "s/\.git$//" \
    | sed -n "1p"
)

# Run local Node.js authorship, licence, and link validator when available.
_lib_git__run_validation()
(
    _root="${1}"

    if
        ! command -v node > /dev/null 2>&1
    then
        _lib_term__print_warn "\`node\` is not installed; skipping local \`validate-notes.mjs\` check."

        exit 0
    fi

    if
        test -f "${_root}/.github/scripts/validate-notes.mjs"
    then
        printf "%s\n" "${_t_bold}Running local note validation...${_t_reset}"

        if
            ! node "${_root}/.github/scripts/validate-notes.mjs"
        then
            _lib_term__print_err "Local validation failed. Fix the reported issues before pushing."

            exit 1
        fi
    fi

    exit 0
)

# Fetch remote and fast-forward or launch `scripts/gitmerge.sh` on divergence.
# Usage: _lib_git__sync_remote <repo_root> <remote> <branch> <is_no_fetch> <gitmerge_bin>
_lib_git__sync_remote()
(
    _sr_root="${1}"
    _sr_remote="${2}"
    _sr_branch="${3}"
    _sr_no_fetch="${4}"
    _sr_gm_bin="${5}"

    if
        test "${_sr_no_fetch}" != "true"
    then
        if
            git remote get-url "${_sr_remote}" > /dev/null 2>&1
        then
            printf "%s\n" "Fetching \`${_sr_remote}\`..."
            git fetch --quiet "${_sr_remote}"
        fi
    fi

    _sr_target_ref="${_sr_remote}/${_sr_branch}"

    if
        ! git rev-parse --verify "${_sr_target_ref}" > /dev/null 2>&1
    then
        _lib_term__print_warn "Remote ref \`${_sr_target_ref}\` does not exist yet; skipping merge check."

        exit 0
    fi

    _sr_ahead_remote="$(git rev-list --count "HEAD..${_sr_target_ref}")"
    _sr_ahead_local="$(git rev-list --count "${_sr_target_ref}..HEAD")"
    _sr_dirty_cnt="$(git status --porcelain | wc -l | sed "s/[ ]//g")"

    if
        test "${_sr_ahead_remote}" -eq 0
    then
        printf "%s\n" "${_t_f_green}Remote sync:${_t_reset} \`${_sr_branch}\` is up to date with \`${_sr_target_ref}\` (${_sr_ahead_local} local commit(s) ahead)."

        exit 0
    fi

    if
        test "${_sr_ahead_local}" -eq 0 \
        && test "${_sr_dirty_cnt}" -eq 0
    then
        printf "%s\n" "Fast-forwarding \`${_sr_branch}\` to \`${_sr_target_ref}\` (${_sr_ahead_remote} new commit(s))..."
        git merge --ff-only "${_sr_target_ref}"

        exit 0
    fi

    printf "%s\n" "${_t_f_yellow}Diverged:${_t_reset} \`${_sr_target_ref}\` is ${_sr_ahead_remote} commit(s) ahead while local has ${_sr_ahead_local} commit(s) and ${_sr_dirty_cnt} uncommitted change(s)."
    printf "%s\n" "Launching \`scripts/gitmerge.sh\`..."
    "${_sr_gm_bin}" --repo "${_sr_root}" --remote "${_sr_remote}" --branch "${_sr_branch}" --no-fetch
)

# Detect whether the authenticated GitHub user has direct push access.
# Returns 0 (push allowed), 1 (no push access), or 2 (unknown or offline).
_lib_git__can_push_directly()
(
    _remote="${1}"
    _slug="$(_lib_git__github_slug "${_remote}")"

    if
        test -z "${_slug}" \
        || ! command -v gh > /dev/null 2>&1
    then
        exit 2
    fi

    _perm="$(gh api "repos/${_slug}" --jq ".permissions.push" 2> /dev/null || :)"

    if
        test "${_perm}" = "true"
    then
        exit 0
    elif
        test "${_perm}" = "false"
    then
        exit 1
    fi

    exit 2
)

# END Git, GitHub, and validation helpers.
