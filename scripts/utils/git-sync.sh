#!/bin/sh
#
# NAME
#     git-sync.sh - branch detection and remote sync delegating to `gitmerge.sh`
#
# SYNOPSIS
#     \. "/path/to/scripts/utils/git-sync.sh"
#
# DESCRIPTION
#     Resolves the active Git branch and reconciles it with `<remote>/<branch>`:
#     fast-forwards cleanly when local has no diverging commits or dirty files,
#     and launches `scripts/utils/gitmerge.sh` when local and remote diverge.
#
# OPTIONS
#     None. Source this file after `scripts/utils/term.sh`.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `git`, `sed`, `wc`.
#     - `scripts/utils/term.sh`, `scripts/utils/gitmerge.sh`.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Uses the `_lib_gitsync__` namespace.

# BEGIN Branch detection and remote sync.

# Resolve current branch name, falling back to `master` or `main`.
_lib_gitsync__detect_branch()
(
    _gs_cur="$(git symbolic-ref --short HEAD 2> /dev/null || :)"

    if
        test -n "${_gs_cur}"
    then
        printf "%s\n" "${_gs_cur}"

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

# Fetch remote and fast-forward or launch `gitmerge.sh` on divergence.
# Usage: _lib_gitsync__sync_remote <repo_root> <remote> <branch> <is_no_fetch> <gitmerge_bin>
_lib_gitsync__sync_remote()
(
    _gs_root="${1}"
    _gs_remote="${2}"
    _gs_branch="${3}"
    _gs_no_fetch="${4}"
    _gs_gm_bin="${5}"

    if
        test "${_gs_no_fetch}" != "true"
    then
        if
            git remote get-url "${_gs_remote}" > /dev/null 2>&1
        then
            printf "%s\n" "Fetching \`${_gs_remote}\`..."
            git fetch --quiet "${_gs_remote}"
        fi
    fi

    _gs_target_ref="${_gs_remote}/${_gs_branch}"

    if
        ! git rev-parse --verify "${_gs_target_ref}" > /dev/null 2>&1
    then
        _lib_term__print_warn "Remote ref \`${_gs_target_ref}\` does not exist yet; skipping merge check."

        exit 0
    fi

    _gs_ahead_remote="$(git rev-list --count "HEAD..${_gs_target_ref}")"
    _gs_ahead_local="$(git rev-list --count "${_gs_target_ref}..HEAD")"
    _gs_dirty_cnt="$(git status --porcelain | wc -l | sed "s/[ ]//g")"

    if
        test "${_gs_ahead_remote}" -eq 0
    then
        printf "%s\n" "${_t_f_green}Remote sync:${_t_reset} \`${_gs_branch}\` is up to date with \`${_gs_target_ref}\` (${_gs_ahead_local} local commit(s) ahead)."

        exit 0
    fi

    if
        test "${_gs_ahead_local}" -eq 0 \
        && test "${_gs_dirty_cnt}" -eq 0
    then
        printf "%s\n" "Fast-forwarding \`${_gs_branch}\` to \`${_gs_target_ref}\` (${_gs_ahead_remote} new commit(s))..."
        git merge --ff-only "${_gs_target_ref}"

        exit 0
    fi

    printf "%s\n" "${_t_f_yellow}Diverged:${_t_reset} \`${_gs_target_ref}\` is ${_gs_ahead_remote} commit(s) ahead while local has ${_gs_ahead_local} commit(s) and ${_gs_dirty_cnt} uncommitted change(s)."
    printf "%s\n" "Launching \`scripts/utils/gitmerge.sh\`..."
    "${_gs_gm_bin}" --repo "${_gs_root}" --remote "${_gs_remote}" --branch "${_gs_branch}" --no-fetch
)

# END Branch detection and remote sync.
