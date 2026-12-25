<!-- TODO: Verify IP origin and add an authorship/copyright notice and CC-BY-SA attribution if retaining Stack Overflow snippet. -->

## IFS

`IFS` (Internal Field Separator) is a reserved shell variable in Unix-like systems that defines the character or characters used for word splitting, for example for the `read` command or a for-in loop.

The default value is `" "`, a space character. In many scripts the value is often changed to the a blank string, a newline, or backspace character. 

If the `IFS` is set to an empty string the whole field will be considered, meaning a single line of input.

TODO: What happens if i set `IFS` to `:` what would the field be if the input is `a:b\ncd\ne:f`.

If `IFS` is set to multiple characters, the shell will split input on any of those characters.

## Set IFS to the newline char

The conventional approach that interrupts normal indentation styling, since the closing quote must be the first character on the next line.

```sh
IFS="
"
```

Alternative approach that maintains normal indentation styling, but requires dependencies though they are expected to be installed. This may not work on very specific minimal unix-like systems. <https://stackoverflow.com/a/79228897/8292979>.

```sh
IFS="$(printf "%s" "$(printf "\nx")" | sed "s/^\\(.\\).*/\\1/")"
```

The alternative approach using legacy backtick command substitution. Untested. <https://www.shellcheck.net/wiki/SC2006>.

```sh
IFS="`printf "\nx"`"
IFS="`printf "%s" "${IFS}" | sed "s/^\\(.\\).*/\\1/"`"
```
