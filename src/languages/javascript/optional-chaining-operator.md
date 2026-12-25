# Optional Chaining Operator (`?.`)

<!-- TODO: Verify IP origin and add an authorship/copyright notice or attribution; content appears partially AI-drafted. -->

The optional chaining operator (`?.`) is a feature in JavaScript that allows you to safely access deeply nested properties of an object without having to explicitly check if each reference in the chain is valid. If any reference in the chain is `null` or `undefined`, the expression short-circuits and returns `undefined` instead of throwing an error.

Using the optional chaining operator will interfere with standard find and replace editor features.

## Syntax
```javascript
obj?.prop
obj?.[expr]
arr?.[index]
func?.(args)
```

## Use Cases

### Accessing Object Properties

```javascript
const user = { name: 'Alice', address: { city: 'Wonderland' } };

// Value: `Wonderland`.
const city = user?.address?.city;

// Value: `undefined`.
const zip = user?.address?.zip; 
```

### Accessing Array Elements

```javascript
const arr = [1, 2, 3];

// Value: `1`.
const firstElement = arr?.[0];

// Value `undefined`.
const outOfBounds = arr?.[10];
```

### Calling Functions

```javascript
const obj =
{
    greet: () => "Hello"
};

const greeting = obj.greet?.();

// Value: `undefined`.
const farewell = obj.farewell?.();
```

## Benefits
- **Prevents Errors:** Avoids runtime errors when accessing properties of `null` or `undefined`.
- **Simplifies Code:** Reduces the need for multiple `if` checks or `&&` operators.
- **Improves Readability:** Makes the code cleaner and easier to understand.

## Example
```javascript
const user = {
    profile: {
        name: 'Alice',
        contact: {
            email: 'alice@example.com'
        }
    }
};

// Without optional chaining
const email = user && user.profile && user.profile.contact && user.profile.contact.email;

// With optional chaining
const email = user?.profile?.contact?.email; // 'alice@example.com'
```

## Notes
- The optional chaining operator is supported in modern JavaScript environments (ES2020 and later).
- It can be combined with other operators like the nullish coalescing operator (`??`) for default values.

```javascript
const email = user?.profile?.contact?.email ?? 'No email provided';
```

This operator is particularly useful when working with data that may have optional or missing fields, such as data from APIs or user inputs.
