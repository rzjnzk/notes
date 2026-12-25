<!-- TODO: Verify IP origin and add an authorship/copyright notice and Wikibooks CC-BY-SA attribution if applicable; file notes partially AI-sourced content. -->

TODO: Partially sourced from AI, fact check.

https://en.wikibooks.org/wiki/Bourne_Shell_Scripting/Variable_Expansion

## Exhaustive List of Parameter Expansions in the original Bourne Shell of Unix Version 7.

```sh
# Expands to the value of var.
${var}

# If var is unset or null, expands to word; otherwise, expands to the value of var.
# Does not change the value of var.
${var:-word}

# If var is unset or null, sets it to word and then expands to the value of var.
# Changes the value of var if it is unset or null.
${var:=word}

# If var is unset or null, prints word and exits the script; otherwise, expands to the value of var.
# Useful for error messages.
# https://www.shellcheck.net/wiki/SC2115
${var:?word}

# If var is set and not null, expands to word; otherwise, expands to nothing.
# Does not change the value of var.
${var:+word}
``````
