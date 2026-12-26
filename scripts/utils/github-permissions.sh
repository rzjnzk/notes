#!/bin/sh
#
# NAME
#     github-permissions.sh - parse GitHub remote slugs and check push access
#
# SYNOPSIS
#     \. "/path/to/scripts/utils/github-permissions.sh"
#
# DESCRIPTION
#     Extracts a GitHub `owner/repo` slug from a configured Git remote URL and
#     queries the GitHub API via `gh` to check whether the authenticated user
#     holds direct push permission (`permissions.push`).
#
# OPTIONS
#     None. Source this file inside GitHub-aware scripts.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `git`, `sed`.
#     - Optional `gh` CLI for repository permission checks.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Uses the `_lib_ghperm__` namespace.

# BEGIN GitHub remote slug and permission checks.

# Parse GitHub `owner/repo` slug from a Git remote URL if it targets GitHub.
_lib_ghperm__github_slug()
(
    _gp_url="$(git remote get-url "${1}" 2> /dev/null || :)"

    if
        test -z "${_gp_url}"
    then
        exit 0
    fi

    printf "%s\n" "${_gp_url}" \
    | sed -n \
        "
            s/^https:\/\/github\.com\///p;
            s/^git@github\.com://p;
            s/^ssh:\/\/git@github\.com\///p;
        " \
    | sed "s/\.git$//" \
    | sed -n "1p"
)

# Check whether the authenticated GitHub user can push directly to a remote.
# Returns 0 (push allowed), 1 (no push access), or 2 (unknown or offline).
_lib_ghperm__can_push_directly()
(
    _gp_remote="${1}"
    _gp_slug="$(_lib_ghperm__github_slug "${_gp_remote}")"

    if
        test -z "${_gp_slug}" \
        || ! command -v gh > /dev/null 2>&1
    then
        exit 2
    fi

    _gp_perm="$(gh api "repos/${_gp_slug}" --jq ".permissions.push" 2> /dev/null || :)"

    if
        test "${_gp_perm}" = "true"
    then
        exit 0
    elif
        test "${_gp_perm}" = "false"
    then
        exit 1
    fi

    exit 2
)

# END GitHub remote slug and permission checks.
