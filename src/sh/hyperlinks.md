<!-- TODO: Verify IP origin and add an authorship/copyright notice or attribution; file notes AI-generated content. -->

TODO: Fact check this file since some information was AI-generated.

The `--hyperlink` option in `eza` adds clickable links in terminal environments that support hyperlinks, such as some modern terminal emulators. If you want to implement similar functionality in your POSIX script, you can use ANSI escape codes that some terminal emulators recognize to create hyperlinks.

### Creating Hyperlinks in POSIX Scripts
You can create hyperlinks using ANSI escape codes of the form:

```
\033]8;;<URL>\033\\<TEXT>\033]8;;\033\\
```

Where:
- **`\033`**: Represents the escape character (octal).
- **`8;;<URL>`**: Opens a hyperlink.
- **`<TEXT>`**: The text that will be hyperlinked.
- **`\033]8;;\033\\`**: Closes the hyperlink.

Here’s an example of how to create a hyperlink in a POSIX shell script:

```sh
#!/bin/sh

# URL and label for the hyperlink
url="https://example.com"
text="Click here"

# Print the hyperlink using ANSI escape codes
printf "\033]8;;%s\033\\%s\033]8;;\033\\\n" "$url" "$text"
```

### Explanation:
1. **`\033]8;;<URL>\033\\`**: Starts the hyperlink.
   - **`\033`**: The escape character.
   - **`]8;;<URL>`**: Starts the hyperlink with the URL specified.
   - **`\033\\`**: Ends this part of the sequence.
   
2. **`<TEXT>`**: The text that will appear in the terminal, linked to the URL.

3. **`\033]8;;\033\\`**: Closes the hyperlink, ending the escape sequence.

### Example Usage in a Script:
```sh
#!/bin/sh

# Define a file path or URL and label for your hyperlink
file_path="/some/interesting/file.txt"
label="Open file.txt"

# Print the hyperlink in the terminal
printf "\033]8;;file://%s\033\\%s\033]8;;\033\\\n" "$file_path" "$label"
```

### Terminal Compatibility
- **Supported Terminals**: Not all terminal emulators support clickable links using this ANSI escape code. Terminals like **iTerm2**, **GNOME Terminal**, and **Kitty** typically support it.
- **Fallback**: If you're unsure whether a terminal supports hyperlinks, consider providing a visible URL as a fallback that users can copy manually.

### Important Note:
- This method relies on terminal support for ANSI escape codes and hyperlinks.
- Hyperlinks will not appear clickable in environments like **plain SSH sessions** or **less feature-rich terminals**.

This way, you can achieve similar behavior to `eza --hyperlink` for adding clickable links in terminal outputs, making navigation easier in supported environments.
