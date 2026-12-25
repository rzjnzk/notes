import path from 'node:path';
import process from 'node:process';
import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vitepress';
import { buildSidebar } from './sidebar.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, '../..');

function resolveBase() {
    if (process.env.VITEPRESS_BASE) {
        return process.env.VITEPRESS_BASE;
    }
    const repoEnv = process.env.GITHUB_REPOSITORY;
    if (repoEnv && repoEnv.includes('/')) {
        const [owner, repo] = repoEnv.split('/');
        if (repo.toLowerCase() === `${owner.toLowerCase()}.github.io`) {
            return '/';
        }
        return `/${repo}/`;
    }
    return '/notes/';
}

// Default to dark theme unless the visitor has a stored preference or explicitly prefers light mode.
const themePreferenceScript = `(() => {
    try {
        const key = 'vitepress-theme-appearance';
        const stored = localStorage.getItem(key);
        if (!stored || stored === 'auto') {
            const prefersLight = window.matchMedia && window.matchMedia('(prefers-color-scheme: light)').matches;
            document.documentElement.classList.toggle('dark', !prefersLight);
        }
    } catch {}
})();`;

export default defineConfig({
    title: 'notes',
    description: 'Concise technical reference and cheat-sheet notes.',
    base: resolveBase(),
    srcDir: '..',
    srcExclude: [
        'AGENTS.md',
        'CHANGELOG.md',
        'docs/**',
        'node_modules/**',
        '.github/**',
    ],
    rewrites: {
        'README.md': 'index.md',
    },
    appearance: 'dark',
    cleanUrls: false,
    head: [
        ['script', {}, themePreferenceScript],
    ],
    markdown: {
        gfmAlerts: true,
        languageAlias: {
            mjs: 'javascript',
        },
        theme: {
            light: 'github-light',
            dark: 'github-dark',
        },
        // Escape bare Vue interpolation syntax in Markdown text so shell or code examples never fail Vue compilation.
        config(md) {
            const defaultText = md.renderer.rules.text;
            md.renderer.rules.text = (tokens, idx, options, env, self) => {
                const rendered = defaultText
                    ? defaultText(tokens, idx, options, env, self)
                    : md.utils.escapeHtml(tokens[idx].content);
                return rendered.replace(/\{\{/g, '&#123;&#123;').replace(/\}\}/g, '&#125;&#125;');
            };
        },
    },
    themeConfig: {
        search: {
            provider: 'local',
        },
        nav: [
            { text: 'Home', link: '/' },
            { text: 'Contributing', link: '/CONTRIBUTING' },
            { text: 'Licences', link: '/licences/README' },
        ],
        sidebar: buildSidebar(repoRoot),
        socialLinks: [
            { icon: 'github', link: 'https://github.com/rzjnzk/notes' },
        ],
        outline: {
            level: [2, 3],
        },
    },
});
