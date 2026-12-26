#!/bin/sh
#
# NAME
#     manage.sh - unified interactive and CLI manager for the `notes` repository
#
# SYNOPSIS
#     ./manage.sh [COMMAND] [OPTIONS]
#     scripts/manage.sh [COMMAND] [OPTIONS]
#
# DESCRIPTION
#     Provides a single do-everything interactive entrypoint when run without a
#     command on a terminal, as well as direct subcommands for automation:
#         update        Sync with remote (launching `gitmerge.sh` if diverged),
#                       run local validation checks, stage and commit changes,
#                       and publish via pull request (default when permitted) or
#                       direct push; outside contributors without push access
#                       automatically run the fork, CI watch, and PR workflow.
#         sync          Fetch remote and fast-forward or launch `gitmerge.sh`.
#         status        Show branch sync state, validator status, and detected
#                       syntax highlighters.
#         validate      Run local note validation checks.
#         highlighters  Inspect code-fence languages in `src/` and offer
#                       syntax highlighter installation.
#         install       Delegate to `scripts/install.sh`.
#         uninstall     Delegate to `scripts/uninstall.sh`.
#
# OPTIONS
#     --remote NAME
#         Remote name to use (default: `origin`).
#     --no-fetch
#         Skip `git fetch` during `sync`, `status`, or `update`.
#     --no-color
#         Disable `tput` colours.
#     -h, --help
#         Print this help text and exit.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `git`, `sed`, `wc`.
#     - `scripts/gitmerge.sh`, `scripts/install.sh`, `scripts/uninstall.sh`,
#       `scripts/utils/term.sh`, `scripts/utils/render-md.sh`.
#     - Optional `node` / `npm` for local note validation.
#     - Optional `gh` CLI for permission checks, fork automation, CI watch,
#       pull request creation, and permission-gated CLI PR merging.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Never pushes, creates pull requests, or merges pull requests without
#     explicit confirmation. Menus with a `Back` option preserve sticky
#     Back-as-default navigation when stepping backwards.

if
    ! test -f "${0}"
then
    printf "%s\n" "Error: Execute \`scripts/manage.sh\` as a file rather than sourcing or piping it." 1>&2

    # shellcheck disable=SC2317
    return 1 2> /dev/null || exit 1
fi

set -e

# BEGIN Locate paths and load shared modules.

_script_dir="$(cd -- "$(dirname -- "${0}")" && pwd)"
_repo_root="$(cd -- "${_script_dir}/.." && pwd)"
_utils_dir="${_script_dir}/utils"
_gitmerge_bin="${_script_dir}/gitmerge.sh"

# shellcheck source=scripts/utils/term.sh
\. "${_utils_dir}/term.sh"
# shellcheck source=scripts/utils/render-md.sh
\. "${_utils_dir}/render-md.sh"

# END Locate paths and load shared modules.

# BEGIN Parse options and subcommand.

_subcmd=""
_has_subcmd="false"
_remote="origin"
_is_no_fetch="false"
_color_mode="auto"
_mgr_nav_came_back="false"
_mgr_choice=""

while
    test "${#}" -gt 0
do
    if
        test "${1}" = "-h" \
        || test "${1}" = "--help"
    then
        _lib_term__print_help "${_script_dir}/manage.sh"

        exit 0
    elif
        test "${1}" = "--remote"
    then
        shift

        if
            test "${#}" -eq 0
        then
            _lib_term__init "${_color_mode}"
            _lib_term__print_err "Option \`--remote\` requires a remote name."

            exit 1
        fi

        _remote="${1}"
    elif
        test "${1}" = "--no-fetch"
    then
        _is_no_fetch="true"
    elif
        test "${1}" = "--no-color"
    then
        _color_mode="never"
    elif
        test "${_has_subcmd}" = "false"
    then
        _subcmd="${1}"
        _has_subcmd="true"
    else
        _lib_term__init "${_color_mode}"
        _lib_term__print_err "Unexpected argument \`${1}\`."

        exit 1
    fi

    shift
done

_lib_term__init "${_color_mode}"
cd -- "${_repo_root}"

# END Parse options and subcommand.

# BEGIN Interactive menu helper with sticky Back-as-default.

# Prompt a numbered choice with optional sticky Back-as-default tracking.
# Usage: _mgr_read_choice <max_index> <default_idx> [back_idx]
_mgr_read_choice()
{
    _mc_max="${1}"
    _mc_def="${2}"
    _mc_back="${3:-}"
    _mgr_choice=""

    if
        test "${_mgr_nav_came_back}" = "true" \
        && test -n "${_mc_back}"
    then
        _mc_def="${_mc_back}"
    fi

    while
        :
    do
        printf "%s" "Select option [${_mc_def}]: "

        if
            ! IFS="" read -r _mc_in
        then
            _mgr_choice="0"

            break
        fi

        _mc_val="${_mc_in:-${_mc_def}}"
        _mc_clean="$(printf "%s" "${_mc_val}" | sed -n "/^[0-9][0-9]*$/p")"

        if
            test -n "${_mc_clean}" \
            && test "${_mc_clean}" -ge 0 \
            && test "${_mc_clean}" -le "${_mc_max}"
        then
            _mgr_choice="${_mc_clean}"

            break
        fi

        _lib_term__print_err "Enter a number between 0 and ${_mc_max}."
    done

    if
        test -n "${_mc_back}" \
        && test "${_mgr_choice}" = "${_mc_back}"
    then
        _mgr_nav_came_back="true"
    else
        _mgr_nav_came_back="false"
    fi
}

# END Interactive menu helper with sticky Back-as-default.

# BEGIN Repository and GitHub helpers.

# Resolve default branch name (`master` or `main` or current HEAD branch).
_detect_branch()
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
_github_slug_for_remote()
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
_run_local_validation()
{
    if
        ! command -v node > /dev/null 2>&1
    then
        _lib_term__print_warn "\`node\` is not installed; skipping local \`validate-notes.mjs\` check."

        return 0
    fi

    if
        test -f "${_repo_root}/.github/scripts/validate-notes.mjs"
    then
        printf "%s\n" "${_t_bold}Running local note validation...${_t_reset}"

        if
            ! node "${_repo_root}/.github/scripts/validate-notes.mjs"
        then
            _lib_term__print_err "Local validation failed. Fix the reported issues before pushing."

            return 1
        fi
    fi

    return 0
}

# Fetch remote and reconcile divergence via fast-forward or `gitmerge.sh`.
_sync_with_remote()
{
    _branch="${1}"

    if
        test "${_is_no_fetch}" != "true"
    then
        if
            git remote get-url "${_remote}" > /dev/null 2>&1
        then
            printf "%s\n" "Fetching \`${_remote}\`..."
            git fetch --quiet "${_remote}"
        fi
    fi

    _target_ref="${_remote}/${_branch}"

    if
        ! git rev-parse --verify "${_target_ref}" > /dev/null 2>&1
    then
        _lib_term__print_warn "Remote ref \`${_target_ref}\` does not exist yet; skipping merge check."

        return 0
    fi

    _ahead_remote="$(git rev-list --count "HEAD..${_target_ref}")"
    _ahead_local="$(git rev-list --count "${_target_ref}..HEAD")"
    _dirty_cnt="$(git status --porcelain | wc -l | sed "s/[ ]//g")"

    if
        test "${_ahead_remote}" -eq 0
    then
        printf "%s\n" "${_t_f_green}Remote sync:${_t_reset} \`${_branch}\` is up to date with \`${_target_ref}\` (${_ahead_local} local commit(s) ahead)."

        return 0
    fi

    if
        test "${_ahead_local}" -eq 0 \
        && test "${_dirty_cnt}" -eq 0
    then
        printf "%s\n" "Fast-forwarding \`${_branch}\` to \`${_target_ref}\` (${_ahead_remote} new commit(s))..."
        git merge --ff-only "${_target_ref}"

        return 0
    fi

    printf "%s\n" "${_t_f_yellow}Diverged:${_t_reset} \`${_target_ref}\` is ${_ahead_remote} commit(s) ahead while local has ${_ahead_local} commit(s) and ${_dirty_cnt} uncommitted change(s)."
    printf "%s\n" "Launching \`scripts/gitmerge.sh\`..."
    "${_gitmerge_bin}" --repo "${_repo_root}" --remote "${_remote}" --branch "${_branch}" --no-fetch
}

# Detect whether the current authenticated GitHub user can push directly.
# Returns 0 (push allowed), 1 (no push access), or 2 (unknown/offline).
_can_push_directly()
(
    _slug="$(_github_slug_for_remote "${_remote}")"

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

# Watch the most recent GitHub Actions validation run for a pushed branch.
_watch_branch_ci()
{
    _watch_branch="${1}"
    _latest_run="$(gh run list --branch "${_watch_branch}" --limit 1 --json databaseId --jq ".[0].databaseId" 2> /dev/null || :)"

    if
        test -n "${_latest_run}"
    then
        printf "%s\n" "Waiting for GitHub Actions validation run #${_latest_run}..."

        if
            ! gh run watch "${_latest_run}" --exit-status
        then
            _lib_term__print_err "Validation workflow failed on branch \`${_watch_branch}\`. Fix the reported issues before opening a pull request."

            return 1
        fi
    fi

    return 0
}

# Permission-gated CLI confirmation to merge a newly opened pull request.
_offer_pr_merge()
{
    _pr_branch="${1}"
    _base_branch="${2}"
    _pr_num="$(gh pr view "${_pr_branch}" --json number --jq ".number" 2> /dev/null || :)"

    if
        test -z "${_pr_num}"
    then
        return 0
    fi

    printf "%s\n" \
        "" \
        "${_t_bold}Pull request #${_pr_num} created against \`${_base_branch}\`:${_t_reset}" \
        "  0. Exit." \
        "  1. Back (leave pull request open)." \
        "  2. Merge pull request with merge commit (\`gh pr merge --merge\`)." \
        "  3. Squash and merge pull request (\`gh pr merge --squash\`)." \
        "  4. Rebase and merge pull request (\`gh pr merge --rebase\`)." \
        "  5. Leave pull request open."

    _mgr_read_choice 5 5 1

    if
        test "${_mgr_choice}" = "0"
    then
        exit 0
    elif
        test "${_mgr_choice}" = "1" \
        || test "${_mgr_choice}" = "5"
    then
        printf "%s\n" "Left pull request #${_pr_num} open for review."

        return 0
    fi

    _merge_flag="--merge"

    if
        test "${_mgr_choice}" = "3"
    then
        _merge_flag="--squash"
    elif
        test "${_mgr_choice}" = "4"
    then
        _merge_flag="--rebase"
    fi

    if
        gh pr merge "${_pr_num}" "${_merge_flag}" --delete-branch
    then
        printf "%s\n" "${_t_f_green}Merged:${_t_reset} Pull request #${_pr_num} merged into \`${_base_branch}\`."
        git checkout "${_base_branch}" > /dev/null 2>&1 || :
        git pull --ff-only "${_remote}" "${_base_branch}" > /dev/null 2>&1 || :
    else
        _lib_term__print_warn "Could not merge pull request #${_pr_num}. Inspect checks or branch rules on GitHub."
    fi
}

# Run the pull-request workflow.
# `_is_owner_pr="true"` pushes a branch on `origin` (no fork) and offers
# permission-gated CLI merge confirmation; `"false"` automates fork creation.
_run_pr_workflow()
{
    _base_branch="${1}"
    _is_owner_pr="${2}"

    if
        ! command -v gh > /dev/null 2>&1
    then
        _lib_term__print_err "GitHub CLI \`gh\` is required to automate pull-request creation."
        _lib_term__print_hint "Install \`gh\` or push a branch and open a pull request manually per \`CONTRIBUTING.md\`."

        return 1
    fi

    if
        test "${_is_owner_pr}" = "true"
    then
        printf "%s\n" \
            "" \
            "${_t_bold}Pull-request workflow (same-repository branch on \`${_remote}\`)${_t_reset}"
    else
        printf "%s\n" \
            "" \
            "${_t_bold}Contributor pull-request workflow (automated fork)${_t_reset}" \
            "Ensure your authorship and copyright entries match \`CONTRIBUTING.md\`."
    fi

    if
        test "${_base_branch}" = "master" \
        || test "${_base_branch}" = "main"
    then
        printf "%s" "Feature branch name for your pull request (or blank to cancel): "
        IFS="" read -r _pr_branch || _pr_branch=""

        if
            test -z "${_pr_branch}"
        then
            printf "%s\n" "Cancelled pull-request workflow."

            return 0
        fi

        if
            git show-ref --verify --quiet "refs/heads/${_pr_branch}"
        then
            git checkout "${_pr_branch}"
        else
            git checkout -b "${_pr_branch}"
        fi
    else
        _pr_branch="${_base_branch}"
        _base_branch="master"

        if
            git show-ref --verify --quiet "refs/heads/main" \
            && ! git show-ref --verify --quiet "refs/heads/master"
        then
            _base_branch="main"
        fi
    fi

    _push_remote="${_remote}"

    if
        test "${_is_owner_pr}" = "true"
    then
        printf "%s" "Push branch \`${_pr_branch}\` to \`${_push_remote}\`? [Y/n]: "
        IFS="" read -r _push_ok || _push_ok=""

        if
            test "${_push_ok}" = "n" \
            || test "${_push_ok}" = "N"
        then
            printf "%s\n" "Cancelled before pushing branch \`${_pr_branch}\`."

            return 0
        fi
    else
        printf "%s" "Create or reuse your GitHub fork and push \`${_pr_branch}\`? [Y/n]: "
        IFS="" read -r _fork_ok || _fork_ok=""

        if
            test "${_fork_ok}" = "n" \
            || test "${_fork_ok}" = "N"
        then
            printf "%s\n" "Cancelled before pushing fork branch."

            return 0
        fi

        gh repo fork --remote=true --remote-name=fork > /dev/null 2>&1 || :
        _push_remote="fork"

        if
            ! git remote get-url "${_push_remote}" > /dev/null 2>&1
        then
            _push_remote="${_remote}"
        fi
    fi

    git push -u "${_push_remote}" "${_pr_branch}"
    _watch_branch_ci "${_pr_branch}" || return 1

    printf "%s" "Open pull request against \`${_base_branch}\` via \`gh pr create\`? [Y/n]: "
    IFS="" read -r _pr_ok || _pr_ok=""

    if
        test "${_pr_ok}" = "n" \
        || test "${_pr_ok}" = "N"
    then
        printf "%s\n" "Skipped pull request creation. Branch \`${_pr_branch}\` is pushed to \`${_push_remote}\`."

        return 0
    fi

    gh pr create --base "${_base_branch}"

    if
        test "${_is_owner_pr}" = "true"
    then
        _offer_pr_merge "${_pr_branch}" "${_base_branch}"
    fi
}

# Show repository sync, highlighter, and validation status.
_cmd_status()
{
    _branch="$(_detect_branch)"

    if
        test "${_is_no_fetch}" != "true" \
        && git remote get-url "${_remote}" > /dev/null 2>&1
    then
        git fetch --quiet "${_remote}" || :
    fi

    printf "%s\n" "${_t_bold}=== notes Repository Status ===${_t_reset}"
    git status -sb
    _hl="$(_lib_md__detect_highlighter)"

    if
        test -n "${_hl}"
    then
        printf "Syntax highlighter: %s\n" "${_hl}"
    else
        printf "Syntax highlighter: none (using built-in Markdown renderer)\n"
    fi

    if
        git rev-parse --verify "${_remote}/${_branch}" > /dev/null 2>&1
    then
        "${_gitmerge_bin}" --repo "${_repo_root}" --remote "${_remote}" --branch "${_branch}" --no-fetch --status
    fi

    _run_local_validation || :
}

# Guided `update` workflow: sync -> validate -> commit -> PR or push.
_cmd_update()
{
    _branch="$(_detect_branch)"
    _sync_with_remote "${_branch}"

    if
        ! _run_local_validation
    then
        return 1
    fi

    if
        test -n "$(git status --porcelain)"
    then
        printf "\n%sUncommitted changes:%s\n" "${_t_bold}" "${_t_reset}"
        git status -sb
        printf "%s" "Stage all changes (\`git add -A\`) and create a commit? [Y/n]: "
        IFS="" read -r _stage_ans || _stage_ans=""

        if
            test "${_stage_ans}" != "n" \
            && test "${_stage_ans}" != "N"
        then
            git add -A
            printf "%s" "Commit subject (leave blank to open editor with \`.gitmessage\`): "
            IFS="" read -r _commit_subj || _commit_subj=""

            if
                test -n "${_commit_subj}"
            then
                git commit -m "${_commit_subj}"
            else
                if
                    test -f "${_repo_root}/.gitmessage"
                then
                    git commit --template="${_repo_root}/.gitmessage"
                else
                    git commit
                fi
            fi
        fi
    fi

    _target_ref="${_remote}/${_branch}"
    _ahead_to_push="0"

    if
        git rev-parse --verify "${_target_ref}" > /dev/null 2>&1
    then
        _ahead_to_push="$(git rev-list --count "${_target_ref}..HEAD")"
    fi

    if
        test "${_ahead_to_push}" -eq 0
    then
        printf "%s\n" "${_t_f_green}Done:${_t_reset} No local commits ahead of \`${_target_ref}\`."

        return 0
    fi

    _perm_rc="0"
    _can_push_directly || _perm_rc="$?"

    # Outside contributor (no direct push permission): automate fork + PR directly.
    if
        test "${_perm_rc}" -eq 1
    then
        _run_pr_workflow "${_branch}" "false"

        return 0
    fi

    # Maintainer with direct push permission: interactive PR (default) vs direct push.
    if
        test "${_perm_rc}" -eq 0
    then
        printf "%s\n" \
            "" \
            "${_t_bold}Publish ${_ahead_to_push} commit(s) from \`${_branch}\`:${_t_reset}" \
            "  0. Exit." \
            "  1. Back." \
            "  2. Create pull request from branch on \`${_remote}\` (no fork) [default]." \
            "  3. Push directly to \`${_remote}/${_branch}\`." \
            "  4. Leave committed locally."

        _mgr_read_choice 4 2 1

        if
            test "${_mgr_choice}" = "0"
        then
            exit 0
        elif
            test "${_mgr_choice}" = "1"
        then
            return 0
        elif
            test "${_mgr_choice}" = "2"
        then
            _run_pr_workflow "${_branch}" "true"

            return 0
        elif
            test "${_mgr_choice}" = "3"
        then
            printf "%s" "Push ${_ahead_to_push} commit(s) directly to \`${_remote}/${_branch}\`? [y/N]: "
            IFS="" read -r _push_ok || _push_ok=""

            if
                test "${_push_ok}" = "y" \
                || test "${_push_ok}" = "Y"
            then
                git push "${_remote}" "${_branch}"
                printf "%s\n" "${_t_f_green}Pushed:${_t_reset} Updated \`${_remote}/${_branch}\`."
            else
                printf "%s\n" "Skipped push. Commits remain local on \`${_branch}\`."
            fi

            return 0
        else
            printf "%s\n" "Left committed locally on \`${_branch}\`."

            return 0
        fi
    fi

    # Fallback when GitHub permission state cannot be determined.
    printf "%s\n" \
        "" \
        "${_t_bold}Publish ${_ahead_to_push} commit(s) from \`${_branch}\` (permission check unavailable):${_t_reset}" \
        "  0. Exit." \
        "  1. Back." \
        "  2. Push to a fork and open a pull request." \
        "  3. Push directly to \`${_remote}/${_branch}\`." \
        "  4. Leave committed locally [default]."

    _mgr_read_choice 4 4 1

    if
        test "${_mgr_choice}" = "0"
    then
        exit 0
    elif
        test "${_mgr_choice}" = "1"
    then
        return 0
    elif
        test "${_mgr_choice}" = "2"
    then
        _run_pr_workflow "${_branch}" "false"
    elif
        test "${_mgr_choice}" = "3"
    then
        printf "%s" "Push ${_ahead_to_push} commit(s) directly to \`${_remote}/${_branch}\`? [y/N]: "
        IFS="" read -r _push_ok || _push_ok=""

        if
            test "${_push_ok}" = "y" \
            || test "${_push_ok}" = "Y"
        then
            git push "${_remote}" "${_branch}"
            printf "%s\n" "${_t_f_green}Pushed:${_t_reset} Updated \`${_remote}/${_branch}\`."
        else
            printf "%s\n" "Skipped push. Commits remain local on \`${_branch}\`."
        fi
    else
        printf "%s\n" "Left committed locally on \`${_branch}\`."
    fi
}

# END Repository and GitHub helpers.

# BEGIN Dispatch subcommand or interactive menu.

if
    test "${_has_subcmd}" = "false"
then
    if
        ! test -t 0 \
        || ! test -t 1
    then
        _cmd_status

        exit 0
    fi

    while
        :
    do
        printf "%s\n" \
            "" \
            "${_t_bold}notes repository manager${_t_reset}" \
            "  0. Exit." \
            "  1. Update repository (sync, validate, commit, and publish via PR or push) [default]." \
            "  2. Sync with remote (fast-forward or gitmerge)." \
            "  3. Show repository status." \
            "  4. Run local validation checks." \
            "  5. Check or install syntax highlighters." \
            "  6. Install quick-reference CLI." \
            "  7. Uninstall quick-reference CLI."

        _mgr_read_choice 7 1 ""

        if
            test "${_mgr_choice}" = "0"
        then
            exit 0
        elif
            test "${_mgr_choice}" = "1"
        then
            _cmd_update || :
        elif
            test "${_mgr_choice}" = "2"
        then
            _sync_with_remote "$(_detect_branch)" || :
        elif
            test "${_mgr_choice}" = "3"
        then
            _cmd_status || :
        elif
            test "${_mgr_choice}" = "4"
        then
            _run_local_validation || :
        elif
            test "${_mgr_choice}" = "5"
        then
            _lib_md__offer_highlighter_install "${_repo_root}/src" || :
        elif
            test "${_mgr_choice}" = "6"
        then
            "${_script_dir}/install.sh" || :
        elif
            test "${_mgr_choice}" = "7"
        then
            "${_script_dir}/uninstall.sh" || :
        fi
    done
fi

if
    test "${_subcmd}" = "install"
then
    exec "${_script_dir}/install.sh"
elif
    test "${_subcmd}" = "uninstall"
then
    exec "${_script_dir}/uninstall.sh"
elif
    test "${_subcmd}" = "highlighters"
then
    _lib_md__offer_highlighter_install "${_repo_root}/src"

    exit 0
elif
    test "${_subcmd}" = "validate"
then
    _run_local_validation

    exit 0
elif
    test "${_subcmd}" = "status"
then
    _cmd_status

    exit 0
elif
    test "${_subcmd}" = "sync"
then
    _sync_with_remote "$(_detect_branch)"

    exit 0
elif
    test "${_subcmd}" = "update"
then
    _cmd_update

    exit 0
else
    _lib_term__print_err "Unknown command \`${_subcmd}\`."
    _lib_term__print_hint "Run \`./manage.sh --help\` to inspect supported commands."

    exit 1
fi

# END Dispatch subcommand or interactive menu.
