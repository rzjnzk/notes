# Node.js Deprecations

<!-- BEGIN authorship -->
**Author:** [Robert Zack Jaidyn Norris-Karr](https://github.com/rzjnzk)
<!-- Copyright (c) 2026 Robert Zack Jaidyn Norris-Karr -->
<!-- END authorship -->

## Resources

- [Node.js Deprecation Policy](https://nodejs.org/en/docs/guides/deprecation-policy/)
- [List of deprecated APIs](https://nodejs.org/api/deprecations.html)
- [Releases](https://nodejs.org/en/blog/release/)

## The Node.js team's approach to deprecation

The Node.js team has a strong focus on maintaining backward compatibility.

Deprecation in Node.js often serves as a warning to encourage developers to adopt newer practices, but removal is rare and typically happens only after a long transition period.

In Node.js, and many other ecosystems, deprecation means that a feature is no longer recommended for use and may eventually be removed, but it doesn't guarantee removal. In the case of Node.js, removal typically happens in a major version release.

---

## Core module import namespace

NOTE: Fact check.

### Module types affected

CommonJS ".cjs": true.
ES Modules ".mjs": true.

### Status

Introduced in Node.js v14.18.0 and Node.js v16.0.0.

Recommended for future-proofing.

May become deprecated, or may remain supported for backward compatibility as the Node.js team has a strong focus on maintaining backward compatibility.

### Change

Use

```js
import url from "node:url";
```

instead of

```mjs
import url from "url";
```

### Reason

To make core modules more explicit and avoid naming conflicts with user-defined modules.

---

## Buffer constructor

NOTE: To write.
