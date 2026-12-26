#!/bin/sh
#
# NAME
#     manage.sh - root wrapper delegating to `scripts/manage.sh`
#
# SYNOPSIS
#     ./manage.sh [COMMAND] [OPTIONS]
#
# DESCRIPTION
#     Delegates interactive and command-line management of the `notes`
#     repository—sync, guided merge, validation, commit, push or pull request,
#     highlighter checks, and CLI install or uninstall—to `scripts/manage.sh`.
#
# OPTIONS
#     Forwarded verbatim to `scripts/manage.sh`. Pass `--help` for details.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `scripts/manage.sh`.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Always executes `scripts/manage.sh` relative to this wrapper's location.

set -e

_root_dir="$(cd -- "$(dirname -- "${0}")" && pwd)"

exec "${_root_dir}/scripts/manage.sh" "${@}"
