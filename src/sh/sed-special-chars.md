<!-- TODO: Verify IP origin and add an authorship/copyright notice or attribution; content appears AI-drafted. -->

Creating an exhaustive list of all special characters for `sed`'s LHS (regex) and RHS (replacement) across all implementations (GNU `sed`, BSD `sed`, POSIX-compliant `sed`, etc.) is complex, but here's the most complete list possible:

---

## **Left-Hand Side (LHS) – Regular Expressions**
The LHS uses regular expressions. Variations exist between Basic Regular Expressions (BRE), Extended Regular Expressions (ERE), and specific `sed` implementations.

### POSIX Basic Regular Expression (BRE) Special Characters
- `^` – Matches the start of a line.
- `$` – Matches the end of a line.
- `.` – Matches any single character.
- `*` – Matches zero or more occurrences of the preceding character.
- `[abc]` – Matches any single character `a`, `b`, or `c`.
- `[^abc]` – Matches any single character except `a`, `b`, or `c`.
- `[a-z]` – Matches any character in the range `a` to `z`.
- `\( \)` – Groups expressions for back-references.
- `\1`, `\2`, ... – Back-references to matched groups.
- `\{n,m\}` – Matches between `n` and `m` occurrences of the preceding character.
- `\<` – Matches the start of a word (GNU `sed`).
- `\>` – Matches the end of a word (GNU `sed`).
- `\b` – Matches a word boundary (GNU `sed`).
- `\B` – Matches a non-word boundary (GNU `sed`).

### POSIX Extended Regular Expression (ERE) Special Characters (with `-E` or `--regexp-extended`)
- All of the above (BRE), plus:
  - `?` – Matches zero or one occurrence of the preceding character.
  - `+` – Matches one or more occurrences of the preceding character.
  - `|` – Alternation (logical OR, e.g., `foo|bar`).

### GNU `sed` Extensions
- `\w` – Matches any word character (alphanumeric or `_`).
- `\W` – Matches any non-word character.
- `\d` – Matches any digit.
- `\D` – Matches any non-digit.

---

## **Right-Hand Side (RHS) – Replacement String**
The RHS is used to replace matched patterns. Special sequences are supported.

### Common Across Implementations
- `&` – Represents the entire matched pattern.
- `\n` – Refers to the nth captured group from the LHS.
- `\\` – Inserts a literal backslash.
- `/` – The delimiter (must be escaped if `/` is the delimiter).

### GNU `sed` Specific
- Escape sequences interpreted:
  - `\n` – Inserts a newline.
  - `\t` – Inserts a tab character.
  - `\r` – Inserts a carriage return.
  - `\f` – Inserts a form feed.
  - `\v` – Inserts a vertical tab.

### BSD `sed` Differences
- `\n`, `\t`, etc., may not be supported; instead, use literal characters.

---

## **Other Special Characters**
Some special characters depend on the delimiter you choose. For example:
- Using `|` as a delimiter in `s|foo|bar|`, you must escape `|` in the pattern or replacement text.
- Any chosen delimiter (`#`, `|`, `!`, etc.) must be escaped if used literally.

---

This list covers all documented features and variations of `sed` across major implementations (GNU, BSD, POSIX). If you have a specific `sed` implementation in mind, consult its manual for precise details.
