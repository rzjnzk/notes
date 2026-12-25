# sed

<!-- BEGIN authorship -->
**Author:** [Robert Zack Jaidyn Norris-Karr](https://github.com/rzjnzk)
<!-- Copyright (c) 2026 Robert Zack Jaidyn Norris-Karr -->
<!-- END authorship -->

TODO: Check accuracy of information.
TODO: Make explanations clearer if needed.
TODO: Make notes on portability.
## Special characters

### Substitution LHS
    - `.`: Matches any single character.
    - `*`: Matches zero or more of the preceding character.
    - `[...]`: Matches any one character enclosed in the square brackets.
    - `[^...]`: Matches any one character not enclosed in the square brackets.
    - `^`: Matches the beginning of the line.
    - `$`: Matches the end of the line.
    - `\`: Escapes any of the special characters to remove their special meaning.

### Substitution RHS
    - `&`: Represents the exact string of characters matched on the LHS.
    - `\1` to `\9`: Refers to the nth grouped subexpression (n is a digit from 1 to 9).
    - `\0`: Represents the entire matched pattern from the LHS, including any characters matched by grouped expressions.
    - `\`: Escapes any of the special characters to remove their special meaning.

The delimiter character---usually `/`, but can be any character---used to separate the LHS and RHS in a `sed` substitution command is also a special character and needs to be escaped if it appears in the LHS or RHS.
