# Contributing

<!-- BEGIN authorship -->
**Author:** [Robert Zack Jaidyn Norris-Karr](https://github.com/rzjnzk)
<!-- Copyright (c) 2023–2026 Robert Zack Jaidyn Norris-Karr -->
<!-- END authorship -->

Contributions—including corrections, improvements to existing notes, and new concise reference notes—are welcome by pull request.

## Review and Discretion

- All pull requests are reviewed, edited, and accepted or declined at the sole discretion of the repository owner, [Robert Zack Jaidyn Norris-Karr](https://github.com/rzjnzk).
- When a new note is accepted, the repository owner may edit it for clarity, style, or accuracy and add themselves as a co-author or editor where appropriate.

## Style and Structure

- Keep every note under `src/` lean, accurate, and easily digestible at a glance.
- Preserve the existing directory layout under `src/` unless reorganising improves clarity; the GitHub Pages sidebar reflects `src/` automatically on build.
- Follow the repository's `.markdownlint.json` configuration—duplicate sibling headings trigger `MD024` via `siblings_only: true`, while top-level `#` headings are optional because `MD041` is disabled.

## Authorship and Copyright Notices

Every Markdown note under `src/` must carry an authorship block delimited by `<!-- BEGIN authorship -->` and `<!-- END authorship -->`. Place the block immediately after the top-level `#` heading if one is present, or at line 1 otherwise.

Each visible contributor line uses a bold role prefix followed by the contributor's name—optionally linked—and is followed on the very next line by a formal copyright notice inside an HTML comment. Keeping formal copyright lines in HTML comments preserves legal attribution while letting command-line quick-reference tooling strip metadata cleanly.

### Role Order

1. **`**Author:**`**—the original author of the note.
2. **`**Co-author:**`**—placed directly beneath `**Author:**`, or on its own when all authors contributed jointly, for contributors who add substantial original material to an existing note.
3. **`Other Contributors` dropdown**—a collapsed `<details>` block beneath the author and co-author lines for non-authorial contributions such as editing, reviewing, or illustrating, using the same `**Role:**` prefix. Include a blank line after `</summary>` and before `</details>` so Markdown renders inside the block.
4. **`**Source:**`**—when a note contains third-party material, linking to the source's attribution record under `licences/<source-slug>/README.md`.

### Example Authorship Block

```markdown
<!-- BEGIN authorship -->
**Author:** [Robert Zack Jaidyn Norris-Karr](https://github.com/rzjnzk)
<!-- Copyright (c) 2023–2026 Robert Zack Jaidyn Norris-Karr -->
**Co-author:** [Alex Rivera](https://github.com/alexrivera)
<!-- Copyright (c) 2026 Alex Rivera -->

<details>
<summary>Other Contributors</summary>

**Editor:** [Sam Patel](mailto:sam@example.com)
<!-- Copyright (c) 2026 Sam Patel -->

</details>
<!-- END authorship -->
```

### Optional Identity Links

Contributors may optionally link their name to one personal identity destination:

- an email address using `mailto:`;
- a GitHub profile;
- a LinkedIn profile; or
- a personal website, portfolio, or profile hub.

Links exist solely to identify the contributor. Promotional links, commercial advertising, affiliate links, and unrelated marketing destinations are not permitted.

### Updating Notices on Edits

- **New note:** Include an `<!-- BEGIN authorship -->` block naming yourself as `**Author:**` with a matching `<!-- Copyright (c) YYYY Your Name -->` comment.
- **Editing an existing note:** Add yourself as `**Co-author:**` for substantive new content, or under `Other Contributors`—for example `**Editor:**`—for fixes and refinements, unless you are already listed in the file's authorship block. Update the end year of your copyright comment when modifying your own existing work.

## Third-Party Material and Licences

- Never copy third-party text without checking its licence and complying with attribution and redistribution terms.
- Store upstream attribution records and any required licence texts in a dedicated subdirectory under root `licences/<source-slug>/`—never inside `src/`.
- Delimit every third-party excerpt inside the note with `<!-- BEGIN source: <source-slug> -->` and `<!-- END source: <source-slug> -->`, and link to `licences/<source-slug>/README.md` from the note's authorship block.

## Commit Trailers and Noreply Emails

When crediting co-authors in Git commits, include standard `Co-authored-by:` trailers:

```text
Co-authored-by: Full Name <email@example.com>
```

Contributors who prefer not to expose a personal email address in Git history may use their GitHub-provided noreply address from **GitHub Settings → Emails**. Prefer the ID-based format `<id>+<username>@users.noreply.github.com` over the legacy pre-July 2017 `<username>@users.noreply.github.com` format so commit attribution stays linked to your account if you ever change your GitHub username. GitHub noreply addresses do not forward mail; they exist strictly to associate commits with GitHub accounts privately.

## Automated Validation

GitHub Actions validates every pull request and push to `master` and `main` using `markdownlint-cli2` and `.github/scripts/validate-notes.mjs`. The checks verify:

- Markdown linting against `.markdownlint.json`;
- presence and structure of authorship and HTML copyright notices on notes under `src/`, excluding legacy notes explicitly marked with an IP-verification `TODO` comment;
- addition of contributor notices on files added or modified in pull requests;
- valid `licences/<source-slug>/README.md` targets and matching `BEGIN source:` / `END source:` delimiters; and
- valid internal relative Markdown links.
