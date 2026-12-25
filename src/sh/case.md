<!-- TODO: Verify IP origin and add an authorship/copyright notice or attribution; file notes AI-generated content. -->

TODO: Fact check this file since some information was AI-generated.

In **UNIX Version 7 (1979)**, the `case` statement in the **Bourne shell** supports basic pattern matching using **shell wildcards**. Its capabilities are limited compared to modern shells like Bash. Here's a breakdown of what it can do:

### Matching Capabilities:

1. **Exact Match**:
   - You can check for exact strings.
   - Example:
     ```sh
     case "$var" in
         "exact_string")
             echo "Matched exact string."
             ;;
     esac
     ```

2. **Wildcard (`*`)**:
   - Matches zero or more characters.
   - Example:
     ```sh
     case "$var" in
         "prefix_*")
             echo "Matched prefix."
             ;;
         *suffix)
             echo "Matched suffix."
             ;;
         *)
             echo "Default case."
             ;;
     esac
     ```

3. **Character Sets (`[...]`)**:
   - Matches any single character within the brackets.
   - Example:
     ```sh
     case "$var" in
         "[aA]pple")
             echo "Matched Apple or apple."
             ;;
     esac
     ```

4. **Ranges in Character Sets**:
   - Matches characters in a range (e.g., `[A-Z]`, `[a-z]`, `[0-9]`).
   - Example:
     ```sh
     case "$var" in
         "[0-9]*")
             echo "Starts with a number."
             ;;
     esac
     ```

5. **Default Case (`*`)**:
   - A fallback match for any value that does not match other patterns.
   - Example:
     ```sh
     case "$var" in
         *)
             echo "Default match."
             ;;
     esac
     ```

### Limitations:
- **No Regular Expressions**: Only supports shell wildcards, not regex.
- **No Alternation (`|`)**: Cannot match multiple patterns in one case arm like `pattern1|pattern2` in modern shells.
- **No Advanced Glob Syntax**: Lacks modern globbing features like `?`, `{}` expansion, etc.

### Summary:
The `case` statement in UNIX Version 7 provides essential pattern matching with wildcards (`*`), character sets (`[...]`), and ranges. It is sufficient for simple matching tasks but lacks the flexibility and power of modern shells.

