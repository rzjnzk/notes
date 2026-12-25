# React State Management: Combined vs Separate States

<!-- TODO: Verify IP origin and add an authorship/copyright notice or attribution; content appears AI-drafted. -->

## Combined State Objects: Considerations

### Advantages
- Reduces code verbosity
- Groups logically related state
- Cleaner for managing multiple related fields

### Disadvantages
1. **Update Complexity**
   - Requires spreading previous state: `setState(prev => ({...prev, field: value}))`
   - Risk of state loss if spread operator forgotten

2. **Performance Impact**
   - Object reference changes trigger re-renders for all properties
   - Cannot optimize renders for individual properties

3. **useEffect Complications**
   - Dependencies more complex with nested properties
   - Potential for unnecessary effect triggers
   - Must reference nested properties in dependency arrays

## When to Use Combined State

1. Form fields with multiple related inputs
2. States that consistently update together
3. Groups of related boolean flags (e.g., modal states)

## When to Use Separate State

1. Independent values that update separately
2. States used in different effects
3. Performance-critical properties that need granular updates

## Best Practice
Choose based on update patterns and relationships between values, not just code organization preferences.
