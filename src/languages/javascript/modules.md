# Modules

<!-- BEGIN authorship -->
**Author:** [Robert Zack Jaidyn Norris-Karr](https://github.com/rzjnzk)
<!-- Copyright (c) 2026 Robert Zack Jaidyn Norris-Karr -->
<!-- END authorship -->

## CommonJS (`.cjs`)

### Definition (`exampleModule.cjs`)

```js
let exampleObject = { foo: "bar" };

module.exports = exampleObject;
```

### Import
```js
const exampleModule = require("./exampleModule.cjs");

// Output: `bar`.
console.log(example.foo);
```

## ES (`.mjs`)

### Definition (`exampleModule.mjs`)

```js
const exampleObject = { foo: "bar" };

export default exampleObject;
```

### Import

```js
import exampleModule from "./exampleModule.mjs";

console.log(example.foo);
```
