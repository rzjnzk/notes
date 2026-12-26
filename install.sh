#!/bin/sh
#
# NAME
#     install.sh - root wrapper delegating to `scripts/install.sh`
#
# SYNOPSIS
#     ./install.sh [OPTIONS]
#
# DESCRIPTION
#     Delegates installation of the `notes` quick-reference CLI to
#     `scripts/install.sh` so repository root stays minimal and uniform.
#
# OPTIONS
#     Forwarded verbatim to `scripts/install.sh`. Pass `--help` for details.
#
# DEPENDENCIES
#     - POSIX-compliant shell.
#     - `scripts/install.sh`.
#
# AUTHORS
#     Robert Zack Jaidyn Norris-Karr <https://github.com/rzjnzk>
#
# NOTES
#     Always executes `scripts/install.sh` relative to this wrapper's location.

set -e

_root_dir="$(cd -- "$(dirname -- "${0}")" && pwd)"

exec "${_root_dir}/scripts/install.sh" "${@}"
