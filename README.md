# `notes`

<!-- BEGIN authorship -->
**Author:** [Robert Zack Jaidyn Norris-Karr](https://github.com/rzjnzk)
<!-- Copyright (c) 2023–2026 Robert Zack Jaidyn Norris-Karr -->
<!-- END authorship -->

Concise technical reference and cheat-sheet notes structured for quick lookup at a glance. All notes live under `src/` and are published as a browsable static site on GitHub Pages.

## Table of Contents

- [Languages](src/languages/README.md)
  - [JavaScript](src/languages/javascript/README.md)
  - [SQL](src/languages/sql.md)
- [Git](src/git.md)
- [GitHub](src/github.md)
- [POSIX Shell Notes](src/sh/logging.md)—see `src/sh/` for shell redirection, quoting, `sed`, `IFS`, subshells, and traps
- [Basic Regular Expressions](src/bre.md)
- [Filesystem Hierarchy Standard](src/filesystem-hierarchy-standard.md)
- [`npm` Packages](src/npm-packages.md)
- [`tput` Colour Reference](src/tput-color.md)
- [ANSI Colour Sequences](src/ansi-color.md)
- [Terminal Keyboard and Mouse Capabilities](src/terminal-input-capabilities.md)
- [Third-Party Licences and Attribution Disclaimer](licences/README.md#attribution-disclaimer)
- [Contributing Guide](CONTRIBUTING.md)

## Command-Line Quick Reference

Install the POSIX `sh` quick-reference CLI interactively with `./install.sh`, or reverse the installation with `./uninstall.sh`:

```sh
./install.sh
```

Once installed—using the default `n` command or a custom name chosen during setup—print any note cleanly from the terminal without authorship blocks, HTML comments, or single-note titles:

```sh
n --tree
n git
n sh/logging --authorship --comments --title
n git github
n --plain git
n --headings-only git
n --editor git
```

Interactive fuzzy browsing—running `n` with no arguments on a terminal—and content search via `n --search <query>` delegate to the optional standalone `dir-file-search` command when installed on `PATH`, and offer a guided install prompt or degrade cleanly to built-in `--tree` listing and exact-path lookup when absent.

## Repository Management and Guided Merge

Run `./manage.sh` with no arguments for a unified interactive entrypoint delegating to `scripts/pr.sh`, `scripts/utils/gitmerge.sh`, `scripts/install.sh`, `scripts/uninstall.sh`, validation, and highlighter checks:

```sh
./manage.sh
./manage.sh status
./manage.sh sync
./manage.sh validate
./manage.sh pr
```

When local and remote branches have diverged, `./manage.sh` and `scripts/pr.sh` launch `scripts/utils/gitmerge.sh`, a standalone POSIX `sh` guided-REPL merge utility that also works in any other Git repository:

```sh
./scripts/utils/gitmerge.sh --repo /path/to/any-repo
```

## External Resources

- [GitHub Markdown Docs](https://docs.github.com/en/get-started/writing-on-github/getting-started-with-writing-and-formatting-on-github/basic-writing-and-formatting-syntax#relative-links)
