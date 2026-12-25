#!/usr/bin/env node
// Validate note authorship blocks, third-party licence delimiters, PR contributor notices, and relative links.

import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import process from 'node:process';

const repoRoot = process.cwd();
const srcRoot = path.join(repoRoot, 'src');
const licencesRoot = path.join(repoRoot, 'licences');

const errors = [];
const warnings = [];
const info = [];

function addError(file, message) {
    errors.push(`${file}: ${message}`);
}

function addWarning(file, message) {
    warnings.push(`${file}: ${message}`);
}

function walkMarkdown(dir) {
    const results = [];
    if (!fs.existsSync(dir)) {
        return results;
    }
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, entry.name);
        if (entry.isDirectory()) {
            if (entry.name === 'node_modules' || entry.name === '.git' || entry.name === '.vitepress') {
                continue;
            }
            results.push(...walkMarkdown(full));
        } else if (entry.isFile() && entry.name.endsWith('.md')) {
            results.push(full);
        }
    }
    return results.sort();
}

function toRel(absPath) {
    return path.relative(repoRoot, absPath).split(path.sep).join('/');
}

function stripCodeFences(text) {
    const lines = text.split(/\r?\n/);
    const out = [];
    let fence = null;
    for (const line of lines) {
        const match = line.match(/^\s*(`{3,}|~{3,})/);
        if (match) {
            const marker = match[1][0];
            const len = match[1].length;
            if (!fence) {
                fence = { marker, len };
                out.push('');
                continue;
            }
            if (fence.marker === marker && len >= fence.len && /^\s*(`{3,}|~{3,})\s*$/.test(line)) {
                fence = null;
                out.push('');
                continue;
            }
        }
        out.push(fence ? '' : line);
    }
    return out.join('\n');
}

function hasTodoIpComment(text) {
    return /<!--\s*TODO:[^>]*(?:IP|authorship|copyright|attribution)/i.test(text);
}

function validateAuthorshipBlock(relFile, text, { allowTodoBypass }) {
    const beginRe = /^<!-- BEGIN authorship -->$/m;
    const endRe = /^<!-- END authorship -->$/m;
    const beginMatch = beginRe.exec(text);
    const endMatch = endRe.exec(text);

    if (!beginMatch && !endMatch) {
        if (allowTodoBypass && hasTodoIpComment(text)) {
            info.push(`${relFile}: skipped authorship requirement because an IP-verification TODO comment is present.`);
            return { present: false, todoBypassed: true, block: '' };
        }
        addError(
            relFile,
            'Missing authorship block (`<!-- BEGIN authorship -->` ... `<!-- END authorship -->`). See `CONTRIBUTING.md`.'
        );
        return { present: false, todoBypassed: false, block: '' };
    }

    if (!beginMatch || !endMatch || endMatch.index < beginMatch.index) {
        addError(relFile, 'Unmatched or out-of-order `<!-- BEGIN authorship -->` / `<!-- END authorship -->` markers.');
        return { present: false, todoBypassed: false, block: '' };
    }

    // Verify header position: line 1 or immediately after the top H1 heading.
    const before = text.slice(0, beginMatch.index).trim();
    if (before.length > 0 && !/^# [^\r\n]+$/.test(before)) {
        addError(
            relFile,
            'Authorship block must appear at line 1 or immediately after the top-level `#` heading.'
        );
    }

    const block = text
        .slice(beginMatch.index + beginMatch[0].length, endMatch.index)
        .replace(/^\r?\n/, '')
        .replace(/\r?\n$/, '');
    const lines = block.split(/\r?\n/);

    let inDetails = false;
    let sawPrimaryRole = false;
    let sawDetails = false;
    let sawSummary = false;
    let summaryLineIdx = -1;

    for (let i = 0; i < lines.length; i += 1) {
        const line = lines[i];

        if (line === '<details>') {
            if (inDetails) {
                addError(relFile, 'Nested `<details>` inside authorship block is not allowed.');
            }
            inDetails = true;
            sawDetails = true;
            continue;
        }
        if (line === '</details>') {
            if (!inDetails) {
                addError(relFile, 'Unexpected `</details>` inside authorship block.');
            }
            if (i > 0 && lines[i - 1].trim() !== '') {
                addError(relFile, 'Insert a blank line before `</details>` inside the authorship block.');
            }
            inDetails = false;
            continue;
        }
        if (inDetails && line.startsWith('<summary>')) {
            if (line !== '<summary>Other Contributors</summary>') {
                addError(relFile, 'Contributor dropdown summary must be `<summary>Other Contributors</summary>`.');
            }
            sawSummary = true;
            summaryLineIdx = i;
            if (i + 1 >= lines.length || lines[i + 1].trim() !== '') {
                addError(
                    relFile,
                    'Insert a blank line directly after `<summary>Other Contributors</summary>` so Markdown renders inside `<details>`.'
                );
            }
            continue;
        }

        const roleMatch = line.match(/^\*\*([A-Z][A-Za-z0-9 -]*):\*\* (.+)$/);
        if (roleMatch) {
            const role = roleMatch[1];
            const value = roleMatch[2].trim();

            if (!inDetails) {
                if (role !== 'Author' && role !== 'Co-author' && role !== 'Source') {
                    addError(
                        relFile,
                        `Unexpected top-level authorship role '${role}'; place non-authorial roles inside '<details><summary>Other Contributors</summary>'.`
                    );
                } else {
                    sawPrimaryRole = true;
                }
            }

            // Require formal copyright comment directly on the next line.
            const nextLine = lines[i + 1] ?? '';
            if (!/^<!-- Copyright .+ -->$/.test(nextLine)) {
                addError(
                    relFile,
                    `Role line '${line}' must be followed immediately by a '<!-- Copyright ... -->' comment.`
                );
            } else if (role !== 'Source') {
                if (!/^<!-- Copyright \(c\) \d{4}(?:–\d{4})? .+ -->$/.test(nextLine)) {
                    addError(
                        relFile,
                        `Copyright comment '${nextLine}' must match '<!-- Copyright (c) YYYY Name -->' or '<!-- Copyright (c) YYYY–YYYY Name -->' using an en dash.`
                    );
                }
            }

            if (role === 'Source') {
                const linkMatch = value.match(/\[[^\]]+\]\(([^)]+)\)/);
                if (!linkMatch) {
                    addError(relFile, `'**Source:**' line must link to a record under 'licences/<source-slug>/README.md'.`);
                } else {
                    const targetAbs = path.resolve(path.dirname(path.join(repoRoot, relFile)), linkMatch[1]);
                    const targetRel = toRel(targetAbs);
                    if (!targetRel.startsWith('licences/') || !targetRel.endsWith('/README.md')) {
                        addError(
                            relFile,
                            `'**Source:**' link '${linkMatch[1]}' must point to 'licences/<source-slug>/README.md'.`
                        );
                    } else if (!fs.existsSync(targetAbs)) {
                        addError(relFile, `'**Source:**' target '${targetRel}' does not exist.`);
                    }
                }
            }
            continue;
        }

        if (line.trim() === '' || /^<!--.*-->$/.test(line.trim())) {
            continue;
        }

        addError(relFile, `Unrecognised line inside authorship block: '${line}'.`);
    }

    if (inDetails) {
        addError(relFile, 'Unclosed `<details>` tag inside authorship block.');
    }
    if (sawDetails && (!sawSummary || summaryLineIdx === -1)) {
        addError(relFile, '`<details>` inside authorship block must contain `<summary>Other Contributors</summary>`.');
    }
    if (!sawPrimaryRole) {
        addError(relFile, 'Authorship block must declare at least one `**Author:**`, `**Co-author:**`, or `**Source:**` entry.');
    }

    return { present: true, todoBypassed: false, block };
}

function validateSourceDelimiters(relFile, text) {
    const stripped = stripCodeFences(text);
    const re = /<!-- (BEGIN|END) source: ([a-z0-9-]+) -->/g;
    const stack = [];
    let match;
    while ((match = re.exec(stripped)) !== null) {
        const [, kind, slug] = match;
        if (kind === 'BEGIN') {
            stack.push(slug);
            const licenceReadme = path.join(licencesRoot, slug, 'README.md');
            if (!fs.existsSync(licenceReadme)) {
                addError(relFile, `Source delimiter '${slug}' is missing 'licences/${slug}/README.md'.`);
            }
        } else {
            const top = stack.pop();
            if (top !== slug) {
                addError(
                    relFile,
                    `Mismatched '<!-- END source: ${slug} -->' delimiter${top ? `; expected '${top}'` : ''}.`
                );
            }
        }
    }
    for (const unclosed of stack) {
        addError(relFile, `Unclosed '<!-- BEGIN source: ${unclosed} -->' delimiter.`);
    }
}

function validateRelativeLinks(relFile, text) {
    const stripped = stripCodeFences(text).replace(/`[^`\n]+`/g, '');
    const linkRe = /!?\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)/g;
    const baseDir = path.dirname(path.join(repoRoot, relFile));
    let match;
    while ((match = linkRe.exec(stripped)) !== null) {
        let target = match[1];
        if (target.startsWith('<') && target.endsWith('>')) {
            target = target.slice(1, -1);
        }
        if (
            target.startsWith('#') ||
            target.startsWith('http://') ||
            target.startsWith('https://') ||
            target.startsWith('mailto:') ||
            target.startsWith('//')
        ) {
            continue;
        }
        const cleanTarget = decodeURIComponent(target.split('#')[0].split('?')[0]);
        if (!cleanTarget) {
            continue;
        }
        const resolved = cleanTarget.startsWith('/')
            ? path.join(repoRoot, cleanTarget.slice(1))
            : path.resolve(baseDir, cleanTarget);
        if (!fs.existsSync(resolved)) {
            addError(relFile, `Broken relative link target '${target}'.`);
        }
    }
}

function getPrChangedFiles(baseRef) {
    try {
        const output = execFileSync(
            'git',
            ['diff', '--name-status', '--diff-filter=AM', `${baseRef}...HEAD`],
            { cwd: repoRoot, encoding: 'utf8' }
        );
        return output
            .split(/\r?\n/)
            .filter(Boolean)
            .map((line) => {
                const [status, ...rest] = line.split('\t');
                return { status: status.trim(), file: rest.join('\t').trim() };
            });
    } catch {
        return [];
    }
}

function getFileDiff(baseRef, relFile) {
    try {
        return execFileSync(
            'git',
            ['diff', `${baseRef}...HEAD`, '--', relFile],
            { cwd: repoRoot, encoding: 'utf8' }
        );
    } catch {
        return '';
    }
}

function run() {
    const eventName = process.env.GITHUB_EVENT_NAME || '';
    const prBaseRef = process.env.VALIDATE_BASE_REF || (process.env.GITHUB_BASE_REF ? `origin/${process.env.GITHUB_BASE_REF}` : '');
    const prActor = (process.env.VALIDATE_PR_ACTOR || process.env.GITHUB_ACTOR || '').toLowerCase();
    const repoOwner = (process.env.VALIDATE_REPO_OWNER || process.env.GITHUB_REPOSITORY_OWNER || 'rzjnzk').toLowerCase();
    const isPr = eventName === 'pull_request' || Boolean(process.env.VALIDATE_BASE_REF);

    const changedMap = new Map();
    if (isPr && prBaseRef) {
        for (const item of getPrChangedFiles(prBaseRef)) {
            changedMap.set(item.file, item.status);
        }
    }

    // 1. Validate root documentation files.
    for (const rootDoc of ['README.md', 'CONTRIBUTING.md']) {
        const abs = path.join(repoRoot, rootDoc);
        if (fs.existsSync(abs)) {
            const text = fs.readFileSync(abs, 'utf8');
            validateAuthorshipBlock(rootDoc, text, { allowTodoBypass: false });
            validateRelativeLinks(rootDoc, text);
        }
    }

    // 2. Validate licences markdown files.
    for (const abs of walkMarkdown(licencesRoot)) {
        const rel = toRel(abs);
        const text = fs.readFileSync(abs, 'utf8');
        validateRelativeLinks(rel, text);
    }

    // 3. Validate all notes under src/.
    const noteFiles = walkMarkdown(srcRoot);
    let authoredCount = 0;
    let todoCount = 0;

    for (const abs of noteFiles) {
        const rel = toRel(abs);
        const text = fs.readFileSync(abs, 'utf8');
        const prStatus = changedMap.get(rel);
        const allowTodoBypass = prStatus !== 'A';

        const result = validateAuthorshipBlock(rel, text, { allowTodoBypass });
        if (result.present) {
            authoredCount += 1;
        } else if (result.todoBypassed) {
            todoCount += 1;
        }

        validateSourceDelimiters(rel, text);
        validateRelativeLinks(rel, text);

        // On PRs from external contributors modifying an existing note, verify they added themselves or updated the authorship block.
        if (isPr && prBaseRef && prStatus === 'M' && prActor && prActor !== repoOwner) {
            const alreadyListed = result.block.toLowerCase().includes(`github.com/${prActor}`);
            const diff = getFileDiff(prBaseRef, rel);
            const addedContributorLine = /^\+\*\*(Author|Co-author|Editor|Reviewer|Illustrator|[A-Z][A-Za-z0-9 -]*):\*\* /m.test(
                diff
            );
            if (!alreadyListed && !addedContributorLine) {
                addError(
                    rel,
                    `Pull request modifies '${rel}' without listing contributor '${prActor}' in the authorship block. Add a '**Co-author:**' line or an entry under 'Other Contributors' per 'CONTRIBUTING.md'.`
                );
            }
        }
    }

    console.log(
        `Validated ${noteFiles.length} notes under src/ (${authoredCount} with authorship blocks, ${todoCount} legacy IP-TODO).`
    );

    if (warnings.length > 0) {
        console.warn('\nWarnings:');
        for (const w of warnings) {
            console.warn(`  - ${w}`);
        }
    }

    if (errors.length > 0) {
        console.error('\nValidation errors:');
        for (const e of errors) {
            console.error(`  - ${e}`);
        }
        process.exit(1);
    }

    console.log('All note validation checks passed.');
}

run();
