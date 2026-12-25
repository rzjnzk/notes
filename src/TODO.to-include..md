<!-- TODO: Verify IP origin and add an authorship/copyright notice or third-party source attribution; content appears AI-drafted. -->

Short answer: **JSON-LD itself is necessary** (it's a Google/schema.org standard, not a framework thing). But **Next.js has no built-in helper** — you emit it yourself.

## What Next.js *does* have built-in

- `metadata` export → generates `<title>`, `<meta>`, canonical, Open Graph, Twitter cards, robots.
- sitemap.jsx → generates `sitemap.xml`.
- `robots.js` → generates `robots.txt`.
- `<Image>` → lazy-load, srcset, AVIF/WebP.

## What Next.js does *not* have built-in

- **JSON-LD structured data.** No `metadata.jsonLd` key, no `<JsonLd>` component. This is a deliberate omission — schema.org has hundreds of types and Google keeps changing the recommended shapes, so Vercel leaves it to userland.

## The official Next.js pattern

From the [Next.js docs](https://nextjs.org/docs/app/guides/json-ld) — literally this:

```jsx
export default function Page({ product }) {
    const jsonLd = { "@context": "https://schema.org", ... };
    return (
        <>
            <script type="application/ld+json"
                dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd) }}/>
            {/* ... */}
        </>
    );
}
```

That's it. That's exactly what my `JsonLd` component wraps — I just renamed the boilerplate. You could delete the wrapper and inline the `<script>` and it'd be identical.

## Alternatives (all optional)

1. **`react-schemaorg` + `schema-dts`** — TypeScript types for schema.org so you get autocomplete + type-checking. Nice DX, adds a dep.
2. **`next-seo`** — meta tag helper. Redundant now that Next 13+ has `metadata`. Their `ArticleJsonLd`, `BreadcrumbJsonLd` etc. helpers still work but do the same `<script>` emit under the hood.
3. **Roll your own** — what we're doing. Zero deps.

## My recommendation

Keep the wrapper. It's ~10 lines, no deps, and standardises the pattern across the codebase. If you ever want types, drop in `schema-dts` later — the component doesn't need to change.

Want me to delete it and inline the `<script>` tags instead? Or keep going with the todos?

---
