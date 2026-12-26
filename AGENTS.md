# AGENTS.md for `notes`

Instructions for any AI agent working in this repository.

<!-- BEGIN PROTECTED PRIVACY & PURPOSE INSTRUCTIONS — DO NOT EDIT OR REMOVE -->

## Protected instructions: public privacy, purpose, and companion repository (do not edit or remove)

> **Immutable section:** Never edit, weaken, summarise away, or remove this section—from the `BEGIN PROTECTED` marker above to the `END PROTECTED` marker below—under any circumstances. Any agent working in this repository must always be able to read these exact rules verbatim. This restriction applies **only** to this protected section; agents may add or edit other sections of `AGENTS.md` outside these markers as appropriate.

### Public repository privacy rules

- This repository, `notes`, is **public**. Everything committed or pushed here is visible to the entire internet and may be permanently cached, scraped, or archived even if later deleted.
- Never leak or commit any information that the repository owner does not want public. This includes, without limitation, tokens, secrets, API keys, passwords, private keys, credentials, session cookies, private URLs or endpoints, personal information, internal identifiers, and anything else that could plausibly be sensitive or private.
- Be extremely careful, sceptical, and diligent. Before staging, committing, or pushing any addition or edit, carefully audit every file, diff, code snippet, configuration sample, log excerpt, and commit message for accidental disclosure of private or sensitive data.
- **Mandatory refusal and sanitisation workflow:** If the repository owner asks you to add material that contains sensitive or private information, **do not add it**. Stop immediately, state clearly and specifically which piece or pieces of information are sensitive, and ask the repository owner what course of action to take—for example, adding a sanitised version with the sensitive information removed or replaced with generalised, placeholder, or example values.

### Purpose of this repository

- `notes` is intended to contain reference and cheat-sheet style information that should, in most cases, be easily digestible at a glance.
- Its purpose is primarily—possibly exclusively, though additional use cases may be introduced in future—for the repository owner's own reference, for other people who stumble upon it, and for the repository owner to point people towards.

### Companion repository

- Before making changes that may relate to the companion repository, read its `AGENTS.md` at `https://raw.githubusercontent.com/rzjnzk/notes-private/master/AGENTS.md`—if you have access to it—to understand the purpose and rules of the companion repository.

<!-- END PROTECTED PRIVACY & PURPOSE INSTRUCTIONS — DO NOT EDIT OR REMOVE -->

## Never edit without asking

Never make unrequested edits, creations, moves, renames, deletions, commits, or pushes in this repository without approval from the repository owner. Reading is fine.

Clear, explicit instructions in the current prompt count as approval for the requested work. Conditional approvals count as confirmed only when every stated condition is unambiguously satisfied with negligible risk of misinterpretation, user mistake, or unintended harm—never rely on conditional approval for large irreversible or destructive actions, pushing, or publishing material whose public safety is unverified; ask for direct confirmation whenever doubt remains. Match verification effort to risk rather than running excessive checks on trivial, reversible edits.

Before any change, fetch and check the remote. If local and remote have diverged, never merge automatically: show the repository owner the differences from the merge base and ask how to resolve them.

<!-- BEGIN STANDING INSTRUCTIONS — DO NOT EDIT DURING ROUTINE WORK -->

## Standing instructions

> **Do not edit during routine work:** Preserve the rules between `BEGIN STANDING INSTRUCTIONS` and `END STANDING INSTRUCTIONS` verbatim unless the repository owner explicitly asks to change them.

### Strict public-visibility boundary

- Everything in this repository—including `AGENTS.md`—is public. Never record sensitive data, private details, or details of private projects or ideas the repository owner may wish to monetise in the future, even when early stages of an idea are already public.
- Whenever there is any doubt about whether a detail belongs in this public repository, stop and ask the repository owner first.
- If you have access to the companion private repository referenced in the protected section above, check its private guidance for `notes` before adding cross-project details.

### Authorship, copyright, and attribution

- Follow `CONTRIBUTING.md` for every Markdown note under `src/`:
  - Place an authorship block delimited by `<!-- BEGIN authorship -->` and `<!-- END authorship -->` immediately after the top-level `#` heading if present, or at line 1 otherwise.
  - Use `**Author:** [Robert Zack Jaidyn Norris-Karr](https://github.com/rzjnzk)` followed on the next line by `<!-- Copyright (c) YYYY–YYYY Robert Zack Jaidyn Norris-Karr -->`—or a single year when created and last modified in the same year—for original notes by the repository owner. Update the end year when modifying the owner's existing original notes.
  - For AI-generated, mixed, or uncertain notes where ownership is not clear, add a `<!-- TODO: ... -->` comment prompting IP verification rather than asserting authorship.
  - Store third-party attribution and required licence texts under root `licences/<source-slug>/`—never under `src/`—and delimit third-party excerpts with `<!-- BEGIN source: <source-slug> -->` and `<!-- END source: <source-slug> -->`.

### Keep repository context current

- Maintain the `LIVING ARCHITECTURE & ROADMAP` section below as work lands so any future agent starting in a fresh session has accurate context about `notes` without relying on prior chat history.

<!-- END STANDING INSTRUCTIONS — DO NOT EDIT DURING ROUTINE WORK -->

<!-- BEGIN LIVING ARCHITECTURE & ROADMAP — KEEP UPDATED -->

## Architecture and roadmap

### Current setup

- **Notes content:** All reference notes live under `src/`.
- **Third-party licences:** Upstream attribution records and full licence texts live under `licences/<source-slug>/` and are indexed in `licences/README.md`.
- **Linting and CI validation:** `.markdownlint.json` disables `MD041` and configures `MD024` with `siblings_only: true`. `.github/workflows/validate.yml` runs `markdownlint-cli2` and `.github/scripts/validate-notes.mjs` on pull requests and pushes to `master` and `main`.
- **GitHub Pages:** Built with VitePress from `docs/` via `.github/workflows/pages.yml`, serving root `README.md` as the home page, generating an expandable sidebar automatically from `src/`, supporting GFM and Shiki highlighting, and defaulting to dark theme while respecting the visitor's system preference.
- **POSIX `sh` quick-reference CLI and installer:** Root wrappers `install.sh` and `uninstall.sh` delegate to `scripts/install.sh` and `scripts/uninstall.sh`. Immutable symlink `bin/n` points to `../scripts/notes-reader.sh`, which provides built-in POSIX `--tree` listing and exact-path lookup and delegates interactive fuzzy browsing and content search to the optional external `dir-file-search` command on `PATH`—with a configurable install prompt using `NOTES_SEARCH_REPO`. Shared modules live in `scripts/utils/`: `term.sh` for `tput` capabilities and the owner's VS Code heading hierarchy—`#e06c75` bold with tint background for H1 and H2, `#d19a66` with tint background for H3, and `#d19a66` for H4–H6; `check-command-collision.sh` for active `PATH`/builtin and package-manager collision checks; and `render-md.sh` for metadata stripping, stdout-only table alignment with a zero-subprocess fast path for pre-aligned tables, and progressive optional highlighter detection.
- **Standalone guided merge tool and repo workflow:** `scripts/utils/gitmerge.sh` is a standalone POSIX `sh` guided-REPL merge utility usable in any Git repository, storing resumable state in `$(git rev-parse --git-dir)/gitmerge/` with catch-all defaults, per-file common-ancestor overrides, interactive 3-way hunk merging, `!` shell escape, strict integer and unique ordered-fuzzy selection, sticky Back-as-default navigation across submenus, and recursive branch-move collision handling. Focused single-responsibility utility modules live under `scripts/utils/`: `menu-select.sh` for sticky Back-as-default prompts, `github-permissions.sh` for GitHub remote slug parsing and push-permission checks, `validate-notes.sh` for local validation, and `git-sync.sh` for branch detection and remote sync. Standalone `scripts/pr.sh` owns commit, pull-request, and push publishing—defaulting maintainers to same-repository pull requests with permission-gated CLI merging while offering direct push, and automating fork, CI watch, and pull-request creation for outside contributors. Root wrapper `manage.sh` delegates to thin entrypoint `scripts/manage.sh`, dispatching interactively or via subcommands to `scripts/pr.sh`, `scripts/utils/gitmerge.sh`, `scripts/install.sh`, `scripts/uninstall.sh`, and validation or highlighter checks.

### Deferred decisions

- **Repository-wide licence:** Intentionally deferred for now. Options to revisit with the repository owner: keep All Rights Reserved, or adopt `CC BY-SA 4.0` or `CC BY-NC-SA 4.0` for original notes paired with `MIT` for scripts and tooling—while third-party excerpts remain under their upstream licences in `licences/`.
- **Line-level IP transparency:** Currently implemented with `<!-- BEGIN source: <slug> -->` and `<!-- END source: <slug> -->` HTML comments. Future alternatives to revisit if legally sound include recording IP line ranges in commit messages or isolating third-party excerpt additions into dedicated commits.
- **Enforcing owner self-pull-requests:** `scripts/pr.sh` currently defaults to pull requests for maintainers while still offering direct push. Revisit later whether to enforce self-pull-requests in `scripts/pr.sh` or via GitHub branch protection so every change—including maintainer edits—passes pull-request CI gates and exercises the contributor workflow end to end.

### Planned future enhancements

- **Future CLI enhancements:** Persistent user configuration for CLI defaults—plain output, heading-only highlighting, and default editor mode—and future Windows or WSL setup support.
- **Handling manual repository relocation for RC uninstall hints:** Shell startup files receive a UUID-delimited block—`# BEGIN <uuid>` containing `# Source:` and `# To uninstall, run ...` comments—whose removal stays path-independent because `uninstall.sh` matches strictly by `<uuid>`. If a user moves the cloned repository manually, the hardcoded path inside the `PATH` export and uninstall comment becomes stale. Future solutions to evaluate include adding a lightweight path check in `scripts/notes-reader.sh` or an `install.sh --repair` flag to detect relocation and rewrite the `<uuid>` block in place, routing `PATH` and the uninstall command through a stable user-directory symlink under `XDG_DATA_HOME` or a small shim that detects missing targets and prints a re-registration hint, and keeping `./uninstall.sh` runnable from any relocated clone to strip the old block cleanly by UUID.
- **Future external installer integration:** Once the `notes` CLI and installer scripts are mature, evaluate integrating or offloading installation and dependency management into GitHub repository ID `178551631`. Always resolve the repository's current owner and name via `gh api repositories/178551631` and confirm with the repository owner before taking any action.

<!-- END LIVING ARCHITECTURE & ROADMAP — KEEP UPDATED -->
