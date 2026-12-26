#!/bin/sh
#
# NAME
#     pr.sh - guided sync, commit, pull-request, and push workflow for `notes`
#
# SYNOPSIS
#     scripts/pr.sh [OPTIONS]
#
# DESCRIPTION
#     Reconciles local changes with the remote (via fast-forward or
#     `scripts/utils/gitmerge.sh`), runs local validation checks, stages and
#     commits working-tree edits if requested, and publishes commits safely:
#         - When authenticated with write access (`permissions.push == true`),
#           prompts interactively between opening a same-repository pull
#           request on `origin` (default, with permission-gated CLI merge
#           confirmation after creation), pushing directly, or leaving commits
#           local.
#         - When authenticated without write access (`permissions.push == false`),
#           skips the direct-push prompt and automates fork creation, pushing,
#           CI workflow watch, and pull-request submission.
#
# OPTIONS
#     --remote NAME
#         Remote name to use (default: `origin`).
#     --no-fetch
#         Skip `git fetch` during remote sync.
#     --no-sync
#         Skip remote sync before validating and publishing.
#     --no-validate
#         Skip local note validation before committing and publishing.
#     --no-color
#         Disable `tput` colours.
#     -h, --help
#         Print this help text and exit.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `git`, `sed`, `wc`.
#     - `scripts/utils/gitmerge.sh`, `scripts/utils/term.sh`,
#       `scripts/utils/menu-select.sh`, `scripts/utils/github-permissions.sh`,
#       `scripts/utils/validate-notes.sh`, `scripts/utils/git-sync.sh`.
#     - Optional `node` for local validation and `gh` for GitHub workflows.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Never pushes, creates pull requests, or merges pull requests without
#     explicit interactive confirmation.

if
    ! test -f "${0}"
then
    printf "%s\n" "Error: Execute \`scripts/pr.sh\` as a file rather than sourcing or piping it." 1>&2

    # shellcheck disable=SC2317
    return 1 2> /dev/null || exit 1
fi

set -e

# BEGIN Locate paths and load shared modules.

_script_dir="$(cd -- "$(dirname -- "${0}")" && pwd)"
_repo_root="$(cd -- "${_script_dir}/.." && pwd)"
_utils_dir="${_script_dir}/utils"
_gitmerge_bin="${_utils_dir}/gitmerge.sh"

# shellcheck source=scripts/utils/term.sh
\. "${_utils_dir}/term.sh"
# shellcheck source=scripts/utils/menu-select.sh
\. "${_utils_dir}/menu-select.sh"
# shellcheck source=scripts/utils/github-permissions.sh
\. "${_utils_dir}/github-permissions.sh"
# shellcheck source=scripts/utils/validate-notes.sh
\. "${_utils_dir}/validate-notes.sh"
# shellcheck source=scripts/utils/git-sync.sh
\. "${_utils_dir}/git-sync.sh"

# END Locate paths and load shared modules.

# BEGIN Parse options.

_remote="origin"
_is_no_fetch="false"
_is_no_sync="false"
_is_no_validate="false"
_color_mode="auto"

while
    test "${#}" -gt 0
do
    if
        test "${1}" = "-h" \
        || test "${1}" = "--help"
    then
        _lib_term__print_help "${_script_dir}/pr.sh"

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
        test "${1}" = "--no-sync"
    then
        _is_no_sync="true"
    elif
        test "${1}" = "--no-validate"
    then
        _is_no_validate="true"
    elif
        test "${1}" = "--no-color"
    then
        _color_mode="never"
    else
        _lib_term__init "${_color_mode}"
        _lib_term__print_err "Unknown option \`${1}\`."

        exit 1
    fi

    shift
done

_lib_term__init "${_color_mode}"
cd -- "${_repo_root}"

# END Parse options.

# BEGIN Pull-request and direct-push workflow utils.

# Watch the latest GitHub Actions validation run for a pushed branch.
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

    _lib_menu__read_choice 5 5 1

    if
        test "${_lib_menu__choice}" = "0"
    then
        exit 0
    elif
        test "${_lib_menu__choice}" = "1" \
        || test "${_lib_menu__choice}" = "5"
    then
        printf "%s\n" "Left pull request #${_pr_num} open for review."

        return 0
    fi

    _merge_flag="--merge"

    if
        test "${_lib_menu__choice}" = "3"
    then
        _merge_flag="--squash"
    elif
        test "${_lib_menu__choice}" = "4"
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

# Run the pull-request flow (`_is_owner_pr="true"` uses origin + CLI merge prompt).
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

# Prompt and execute a confirmed direct push to the target branch.
_run_direct_push()
{
    _branch="${1}"
    _ahead_count="${2}"

    printf "%s" "Push ${_ahead_count} commit(s) directly to \`${_remote}/${_branch}\`? [y/N]: "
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
}

# END Pull-request and direct-push workflow utils.

# BEGIN Main publish workflow.

_branch="$(_lib_gitsync__detect_branch)"

if
    test "${_is_no_sync}" != "true"
then
    _lib_gitsync__sync_remote "${_repo_root}" "${_remote}" "${_branch}" "${_is_no_fetch}" "${_gitmerge_bin}"
fi

if
    test "${_is_no_validate}" != "true"
then
    if
        ! _lib_val__run_local "${_repo_root}"
    then
        exit 1
    fi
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

    exit 0
fi

_perm_rc="0"
_lib_ghperm__can_push_directly "${_remote}" || _perm_rc="$?"

# Outside contributor without direct push permission: automate fork + PR.
if
    test "${_perm_rc}" -eq 1
then
    _run_pr_workflow "${_branch}" "false"

    exit 0
fi

# Maintainer with direct push permission: interactive PR (default) vs push.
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

    _lib_menu__read_choice 4 2 1

    if
        test "${_lib_menu__choice}" = "0" \
        || test "${_lib_menu__choice}" = "1"
    then
        exit 0
    elif
        test "${_lib_menu__choice}" = "2"
    then
        _run_pr_workflow "${_branch}" "true"
    elif
        test "${_lib_menu__choice}" = "3"
    then
        _run_direct_push "${_branch}" "${_ahead_to_push}"
    else
        printf "%s\n" "Left committed locally on \`${_branch}\`."
    fi

    exit 0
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

_lib_menu__read_choice 4 4 1

if
    test "${_lib_menu__choice}" = "0" \
    || test "${_lib_menu__choice}" = "1"
then
    exit 0
elif
    test "${_lib_menu__choice}" = "2"
then
    _run_pr_workflow "${_branch}" "false"
elif
    test "${_lib_menu__choice}" = "3"
then
    _run_direct_push "${_branch}" "${_ahead_to_push}"
else
    printf "%s\n" "Left committed locally on \`${_branch}\`."
fi

# END Main publish workflow.
