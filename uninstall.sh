#!/bin/sh
#
# NAME
#     uninstall.sh - root wrapper delegating to `scripts/uninstall.sh`
#
# SYNOPSIS
#     ./uninstall.sh [OPTIONS]
#
# DESCRIPTION
#     Delegates uninstallation of the `notes` quick-reference CLI to
#     `scripts/uninstall.sh` so repository root stays minimal and uniform.
#
# OPTIONS
#     Forwarded verbatim to `scripts/uninstall.sh`. Pass `--help` for details.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `scripts/uninstall.sh`.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Always executes `scripts/uninstall.sh` relative to this wrapper's location.

set -e

_root_dir="$(cd -- "$(dirname -- "${0}")" && pwd)"

exec "${_root_dir}/scripts/uninstall.sh" "${@}"
