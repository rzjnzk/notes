# Quotes

<!-- TODO: Verify IP origin and add an authorship/copyright notice or attribution; file notes AI-generated content. -->

TODO: AI generated. Verify whether exhaustive and correct.

## Double Quotes

List of all string escape sequences in shell double quotes:

1. Special Characters:
```sh
"\a" # Alert (bell).
"\b" # Backspace.
"\c" # Suppress trailing newline.
"\e" # Escape character.
"\E" # Escape character (alternative).
"\f" # Form feed.
"\n" # Newline.
"\r" # Carriage return.
"\t" # Horizontal tab.
"\v" # Vertical tab.
```

2. Quote/Control Characters:
```sh
"\\" # Backslash.
"\"" # Double quote.
"\$" # Dollar sign.
"\`" # Backtick.
"\!" # History expansion (interactive).
"\newline" # Line continuation.
```

3. Numeric Values:
```sh
"\nnn" # Octal value (1-3 digits).
"\xHH" # Hexadecimal value (1-2 digits).

# Not supported in all shells, primarily supported in bash with $'...' syntax.
"\uHHHH" # Unicode value (4 hex digits) *.
"\UHHHHHHHH" # Unicode value (8 hex digits) *.
```

4. Control Characters:
```sh
\cX  # Control character (^X) where X is uppercase letter
```

*


## Single Quotes

Double quotes can handle all cases, single quotes are a convenience.

Single quotes are used for literal strings where no character interpretation be the shell is desired.

- No escape sequences.
- No variable expansion.
- No command substitution.

All characters between the single quote delimiters are literal. Example:

```sh
# Output: `${HOME}$(whoami)\n`.
echo '${HOME}$(whoami)\n'            # Prints: $name
```

Literal single quotes must be inserted like this:

```sh
# Output: `Won't`.
echo 'Won'\''t'

# Output: Won\'t
echo 'Won\'t'   # Prints: \n \$ \` \\ \a
```



