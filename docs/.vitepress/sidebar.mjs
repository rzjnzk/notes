// Auto-generate the VitePress sidebar hierarchy directly from the repository src/ directory.

import fs from 'node:fs';
import path from 'node:path';

function formatSegment(name) {
    return name
        .replace(/\.md$/i, '')
        .replace(/[-_.]+/g, ' ')
        .trim()
        .replace(/\b\w/g, (char) => char.toUpperCase());
}

function extractTitle(filePath, fallbackName) {
    try {
        const content = fs.readFileSync(filePath, 'utf8');
        const match = content.match(/^#\s+(.+)$/m);
        if (match) {
            return match[1].replace(/`/g, '').trim();
        }
    } catch {
        // Fall back to filename formatting if the file cannot be read.
    }
    return formatSegment(fallbackName);
}

function toRoute(repoRoot, absPath) {
    const rel = path.relative(repoRoot, absPath).split(path.sep).join('/');
    return `/${rel.replace(/\.md$/i, '')}`;
}

function buildDirectoryItems(repoRoot, dirPath, depth) {
    if (!fs.existsSync(dirPath)) {
        return [];
    }

    const entries = fs
        .readdirSync(dirPath, { withFileTypes: true })
        .sort((a, b) => {
            if (a.isDirectory() && !b.isDirectory()) {
                return -1;
            }
            if (!a.isDirectory() && b.isDirectory()) {
                return 1;
            }
            return a.name.localeCompare(b.name, 'en', { sensitivity: 'base' });
        });

    const items = [];

    for (const entry of entries) {
        if (entry.name.startsWith('.')) {
            continue;
        }
        const fullPath = path.join(dirPath, entry.name);

        if (entry.isDirectory()) {
            const readmePath = path.join(fullPath, 'README.md');
            const hasReadme = fs.existsSync(readmePath);
            const children = buildDirectoryItems(repoRoot, fullPath, depth + 1);
            if (!hasReadme && children.length === 0) {
                continue;
            }
            const dirItem = {
                text: hasReadme ? extractTitle(readmePath, entry.name) : formatSegment(entry.name),
                collapsed: depth > 0,
                items: children,
            };
            if (hasReadme) {
                dirItem.link = toRoute(repoRoot, readmePath);
            }
            items.push(dirItem);
        } else if (entry.isFile() && entry.name.endsWith('.md')) {
            if (entry.name.toLowerCase() === 'readme.md') {
                continue;
            }
            items.push({
                text: extractTitle(fullPath, entry.name),
                link: toRoute(repoRoot, fullPath),
            });
        }
    }

    return items;
}

export function buildSidebar(repoRoot) {
    const srcDir = path.join(repoRoot, 'src');
    const srcItems = buildDirectoryItems(repoRoot, srcDir, 0);

    return [
        {
            text: 'Notes',
            collapsed: false,
            items: srcItems,
        },
        {
            text: 'Repository',
            collapsed: true,
            items: [
                { text: 'Overview', link: '/' },
                { text: 'Contributing', link: '/CONTRIBUTING' },
                { text: 'Third-Party Licences', link: '/licences/README' },
            ],
        },
    ];
}
