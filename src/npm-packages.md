# npm packages

<!-- BEGIN authorship -->
**Author:** [Robert Zack Jaidyn Norris-Karr](https://github.com/rzjnzk)
<!-- Copyright (c) 2026 Robert Zack Jaidyn Norris-Karr -->
<!-- END authorship -->

## Unscoped

One segment. That name is unique on the whole registry.

```
react
react-dom
```

## Scoped

`@`, then the scope, then `/`, then the package. A name has one slash.

```
@rzjnzk/react-button
```

The scope is an npm user or an organization. Only that owner can publish under it. Account `rzjnzk` owns `@rzjnzk`. `@rzjnzk-react` is a different scope, owned by a user or organization named `rzjnzk-react`.

`@rzjnzk/react-button@0.1.0` — the `@` with no slash after it is the version.

Scoped packages can be private. Unscoped packages on the public registry are public. A free npm organization publishes public packages. Private packages are the paid plan.

Lowercase. Hyphens are normal. `react` is one word and still a valid name.

## Second slash

Not part of the package name. It picks a file inside a package that is already installed.

```
@rzjnzk/theme/styles.css
```

Package `@rzjnzk/theme`. Path `styles.css`.

```
react-dom/client
```

Package `react-dom`. Path `client`. A slash does not mean there is an `@`.

```js
import { Button } from "@rzjnzk/react";
import { Button } from "@rzjnzk/react/button";
```

The first loads `exports["."]`. The second loads `exports["./button"]`. Same file only when both entries point at the same place.

`@rzjnzk/theme` is the JavaScript. `@rzjnzk/theme/styles.css` is the CSS. `@rzjnzk/theme/scss` is the Sass. `react-dom/client` and `react-dom/server` are the same kind of split.

`npm install` still downloads the whole package.

## Separate packages

`@rzjnzk/react/button` is not its own package. Installing `@rzjnzk/react` downloads every component in that package.

One package per component installs only that component, plus its dependencies:

```
@rzjnzk/react-button
@rzjnzk/react-login-form
@rzjnzk/theme
```

`@rzjnzk/vue-button` can be published later. It does not take `@rzjnzk/react-button`.

## Paths for one package

```
npm name            @rzjnzk/react-button
repo folder         packages/react-button
installed folder    node_modules/@rzjnzk/react-button
import              @rzjnzk/react-button
subpath             @rzjnzk/theme/styles.css
registry            https://registry.npmjs.org/@rzjnzk/react-button
playground route    /react-button
```

In this repo the directory name is the package name. Type `react-` in the name when the package should use that namespace. `npm run new alert-dialog` creates `@rzjnzk/alert-dialog`. `npm run new react-alert-dialog` creates `@rzjnzk/react-alert-dialog`. Theme stays `@rzjnzk/theme`.

`workspace:*` is a pnpm link to another package in the repo. Publish replaces it with a normal version.

## Which file an import loads

The package name is not a folder search. `exports` in that package's `package.json` names the file.

```json
"exports": {
    ".": {
        "import": "./dist/index.js",
        "require": "./dist/index.cjs"
    },
    "./styles.css": "./dist/index.css"
}
```

`"."` is `import { Button } from "@rzjnzk/react-button"`. `import` loads the ESM file. `require` loads the CJS file. `"./styles.css"` is `@rzjnzk/react-button/styles.css`.

`main` and `module` are the older fields. Point them at the same files for tools that ignore `exports`.

`"files"` is the list `npm publish` uploads. `package.json` and `README.md` are uploaded too.

## Build

This repo builds. Compile `src` before publish. The app receives plain JavaScript and CSS, then its own bundler bundles those files.

`src` is JSX and Sass. Node cannot run either. A normal Vite or webpack build does not compile them inside `node_modules`. React being installed does not compile the library. React is the runtime.

```json
"main": "./dist/index.cjs",
"module": "./dist/index.js",
"exports": {
    ".": {
        "import": "./dist/index.js",
        "require": "./dist/index.cjs"
    },
    "./styles.css": "./dist/index.css"
},
"files": ["dist"]
```

The build writes `dist/index.js`, `dist/index.cjs`, and `dist/index.css`. Both JavaScript files import the CSS, so importing the component loads the styles.

```js
import "./index.css";
import "@rzjnzk/theme/styles.css";
import { forwardRef } from "react";
```

`dependencies` and `peerDependencies` stay as those imports. The build does not copy their source into `dist`. A login form that imports `@rzjnzk/react-button` keeps that import. The app bundler resolves one installed copy.

`npm run dev` in this repo loads `src` through the playground's Vite config. A published install follows `exports` and loads `dist`.

## No build

Publish `src`. Point `exports` at it. The app bundler compiles the library while it builds the app.

```json
"exports": {
    ".": "./src/index.js"
},
"files": ["src"]
```

The app must be configured to compile JSX and Sass inside `node_modules`. Stock Vite and webpack leave dependency source alone.

To compile during `npm install` instead, ship `src` plus the compiler and run the build from `postinstall`. npm runs that script unless install scripts are disabled. pnpm skips a dependency install script unless that package is allowed to build. The script writes into `node_modules`. pnpm keeps that folder as a stored package, so the write is often skipped or fails.

## Dependencies

```json
"dependencies": {
    "@rzjnzk/theme": "workspace:*"
},
"peerDependencies": {
    "react": "^18.2.0 || ^19.0.0",
    "react-dom": "^18.2.0 || ^19.0.0"
},
"devDependencies": {
    "react": "19.3.1",
    "react-dom": "19.3.1"
}
```

`dependencies` install with the package. `@rzjnzk/theme` is one of these, so the app does not install it separately.

`devDependencies` install while developing this package. They are left out of someone else's install.

`peerDependencies` are provided by the app. The library and the app then share one React. A second React inside the component package breaks hooks.

The package README shows the install that satisfies the peers:

```sh
pnpm add @rzjnzk/react-button react react-dom
```

`npm install` takes the same three names. An app that already has React installs `@rzjnzk/react-button` alone.

## README on npm

The `README.md` beside a package's `package.json` is the page on npmjs.com. The repo-root README stays on GitHub.

`description` in `package.json` is the one line under the package name.

## Theme values

A theme value is one shared design value: a color, a font, a radius, a space. Sass `$color-primary` exists only while the component builds. The published CSS contains the result as an ordinary declaration, such as `background: #4f46e5`.

The consumer overrides that declaration with their own CSS. Import the CSS in the component that renders the library component, and pass the class:

```css
.save-button {
    background: #047857;
}
```

```jsx
<Button className="save-button">Save</Button>
```

Component selectors use `:where()`, so one consumer class wins. `style` wins over both. The original declaration stays in the bundle. The browser uses the winning rule. An override does not delete the library rule.

## Dead code

One package per component means an unused component is not downloaded.

The build keeps code reachable from `src/index.js`. A sibling stays a separate package when it is a dependency import. Pasting its source into this package copies it into `dist`.

Two packages that require incompatible versions of the same sibling can install two copies.

Importing a component includes that component's whole stylesheet. Several components exported from one package share one built file, so importing one export can keep the others. One component per package avoids that.
