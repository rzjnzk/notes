# Modules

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