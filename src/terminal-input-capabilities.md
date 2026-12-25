# Terminal Keyboard and Mouse Capabilities

<!-- TODO: Verify technical accuracy across target terminals and add authorship or source attribution. -->

## POSIX Compliance Scope

POSIX—from IEEE Std 1003.1-1988, `POSIX.1-1988`, through IEEE Std 1003.1-2024, `POSIX.1-2024` Issue 8—does **not** standardise ANSI or VT100 escape sequences for function keys, arrow keys, modifier encoding, or terminal mouse tracking.

What POSIX specifies across `POSIX.1-1988`–`POSIX.1-2024`:

- **`termios` and `stty`:** Canonical versus non-canonical raw byte input, echo control, and line-discipline control characters—`VINTR` for `Ctrl+C`, `VQUIT` for `Ctrl+\`, `VERASE`, `VKILL`, `VEOF` for `Ctrl+D`, `VSUSP` for `Ctrl+Z`, `VSTART` for `Ctrl+Q`, and `VSTOP` for `Ctrl+S`.
- **X/Open Curses Issue 4–7 paired with `POSIX.1-2001`–`POSIX.1-2024`:** Symbolic `terminfo` capability names resolved through `tput` and `TERM`—such as `kcuu1` for Up Arrow—rather than fixed wire byte sequences.

All keyboard escape sequences and mouse protocols below come from ECMA-48, DEC VT, `xterm`, and Kitty conventions implemented by physical terminals, operating-system kernel consoles, and GUI terminal emulators.

## Tier 0: Universal Raw Byte Baseline

- **Applies to:** Every POSIX environment—physical serial terminals, headless Linux and BSD kernel virtual consoles such as `/dev/tty1`–`/dev/tty6`, FreeBSD `vt(4)`, OpenBSD and NetBSD `wscons`, serial ports such as `/dev/ttyS0`, BusyBox `ash`, minimal SSH and container sessions, `TERM=dumb`, and every GUI terminal emulator.
- **POSIX standard:** `POSIX.1-1988`–`POSIX.1-2024` via `termios` and `stty`.

### Guaranteed Keys and Byte Equivalences

Legacy terminals encode control keys by clearing bits 5 and 6 of ASCII, so the following keys emit identical bytes and cannot be distinguished at Tier 0:

| Physical Key | Control Equivalent | Byte (Hex) | Notes |
|---|---|---|---|
| `Tab` | `Ctrl+I` | `0x09` | Indistinguishable |
| `Enter` / `Return` | `Ctrl+M` | `0x0D` | Translated to `0x0A` unless `stty -icrnl` is set |
| Line Feed | `Ctrl+J` | `0x0A` | Indistinguishable from LF |
| `Backspace` | `Ctrl+H` or `DEL` | `0x08` or `0x7F` | Varies by terminal; handle both |
| `Esc` | `Ctrl+[` | `0x1B` | Also the prefix byte of every escape sequence |
| `Ctrl+Space` | `Ctrl+@` or `Ctrl+2` | `0x00` | NUL byte; unreliable in POSIX `sh` string variables |

### Modifiers and Signals at Tier 0

- **`Shift`:** Alters printable characters only, such as `a` to `A` and `1` to `!`, with no separate modifier bit; `Ctrl+Shift+A` equals `Ctrl+A`.
- **`Ctrl`:** Emits bytes `0x01`–`0x1A` for `A`–`Z` case-insensitively plus `0x1B`–`0x1F`.
- **`Alt`, `Option`, `Super`, and `Cmd`:** Not reliably distinguishable at Tier 0.
- **Intercepted by `termios` unless disabled via `stty`:** `Ctrl+C` for `SIGINT`, `Ctrl+\` for `SIGQUIT`, `Ctrl+Z` for `SIGTSTP`, `Ctrl+S` and `Ctrl+Q` for flow control—disable with `stty -ixon`—and `Ctrl+D` for EOF in canonical mode.
- **Safe `Ctrl+<letter>` bindings in raw mode with `stty -echo -icanon`:** `Ctrl+A`, `B`, `E`, `F`, `G`, `K`, `L`, `N`, `O`, `P`, `R`, `T`, `U`, `V`, `W`, `X`, and `Y`.
- **Mouse:** None.

## Tier 1: VT100, VT220, and Kernel Virtual Consoles

- **Applies to:** Headless Linux kernel virtual consoles—`TERM=linux`, Linux kernels 2.x–6.x—FreeBSD `vt(4)` with `TERM=xterm`, OpenBSD and NetBSD `wscons` with `TERM=vt220`, PuTTY, BusyBox on VT-compatible consoles, GNU Screen, `tmux`, and all modern GUI terminal emulators.
- **POSIX standard:** Outside POSIX; `tput` and `terminfo` under X/Open Curses Issue 4–7 abstract these through `TERM`.

### Additional Keyboard Capabilities

- **Arrow keys:** `ESC [ A/B/C/D` in normal cursor mode or `ESC O A/B/C/D` in application cursor mode via `smkx`; accept both.
- **Navigation keys:** `Home`, `End`, `Insert` as `ESC [ 2 ~`, `Delete` as `ESC [ 3 ~`, `Page Up` as `ESC [ 5 ~`, and `Page Down` as `ESC [ 6 ~`.
- **Function keys:** `F1`–`F12`; `F1`–`F4` vary between `ESC O P`–`S`, `ESC [ 1 1 ~`–`1 4 ~`, and Linux console `ESC [ [ A`–`E`, whereas `F5`–`F12` are largely consistent.
- **`Shift+Tab`:** `ESC [ Z` on VT220-compatible and modern consoles, though not on every legacy VT100 terminal.

### Mouse Capabilities

- Kernel TTYs have no portable escape-sequence mouse reporting. On Linux virtual consoles, the external `gpm` daemon offers only copy-and-paste or a Linux-specific socket interface.

## Tier 2: Classic `xterm` Extensions

- **Applies to:** `xterm`, macOS `Terminal.app`, older VTE and `gnome-terminal` releases prior to 0.36, `rxvt` and `urxvt`, `st`, PuTTY, ConEmu, legacy Windows `conhost` and WSL, `tmux`, GNU Screen, and all modern GUI terminal emulators.
- **POSIX standard:** Not specified in POSIX.

### Additional Keyboard Capabilities

- **`Alt+<key>`:** Sent as `ESC`, byte `0x1B`, immediately followed by `<key>`, or high-bit-set `0x80+` in legacy 8-bit Meta mode. Applications must use a short read timeout—typically 50–100 ms—to distinguish bare `Esc` from `Alt+<key>`. On macOS `Terminal.app`, `Option` emits accented characters unless 'Use Option as Meta key' is enabled.
- **Modified arrow and navigation keys:** `ESC [ 1 ; <mod> A/B/C/D`, where `<mod>` equals `1 + Shift(1) + Alt(2) + Ctrl(4)`—`2` for `Shift`, `3` for `Alt`, `5` for `Ctrl`, `6` for `Ctrl+Shift`, `7` for `Ctrl+Alt`, and `8` for `Ctrl+Alt+Shift`. Modified ASCII letters such as `Ctrl+Shift+A` remain indistinguishable from `Ctrl+A`.

### Mouse Capabilities

- **Alternate Scroll Mode via `ESC [ ? 1007 h` without mouse tracking:** The terminal converts wheel up and down into plain Up and Down arrow keys on the alternate screen, `smcup`. No pointer coordinates are sent, so the application cannot determine which pane lies beneath the cursor.
- **X10 Mouse via `ESC [ ? 9 h`:** Reports left, middle, and right button presses only—no release events, no scroll wheel, and no modifier bits—encoding 1-based cell coordinates `(col, row)` as single bytes with a `+32` offset, capped at column and row 223.
- **Normal Tracking via `ESC [ ? 1000 h`:** Reports button press and release—left `0`, middle `1`, right `2`, and release `3`—scroll wheel up `64` and down `65` with `(col, row)` cell coordinates enabling pane-aware scrolling under the cursor, and modifier bits—`Shift` `+4`, `Meta`/`Alt` `+8`, and `Ctrl` `+16`. Default X10 byte encoding still caps coordinates at 223.

## Tier 3: Modern `xterm` Protocols

- **Applies to:** `xterm` 277+, VTE 0.36+—including `gnome-terminal`, Tilix, XFCE Terminal, and MATE Terminal—Konsole, Windows Terminal 1.0+, iTerm2, Alacritty, Kitty, WezTerm, Ghostty, Foot, Rio, Warp, VS Code integrated terminal via `xterm.js`, and `tmux` 1.9+ with `set -g mouse on`.
- **POSIX standard:** Not specified in POSIX.

### Additional Keyboard and Window Events

- **`xterm` `modifyOtherKeys` via `ESC [ > 4 ; 1 m` or `ESC [ > 4 ; 2 m`:** Disambiguates modified keys such as `Ctrl+Enter`, `Shift+Enter`, `Ctrl+Shift+<letter>`, and `Ctrl+1` using `ESC [ 27 ; <mod> ; <codepoint> ~`. Supported in `xterm`, `tmux` with `extended-keys on`, iTerm2, WezTerm, Kitty, Ghostty, and Windows Terminal.
- **Bracketed paste via `ESC [ ? 2004 h`:** Wraps pasted text in `ESC [ 200 ~` and `ESC [ 201 ~` so embedded newlines do not prematurely execute commands.
- **Focus reporting via `ESC [ ? 1004 h`:** Emits `ESC [ I` on focus gain and `ESC [ O` on focus loss.

### Mouse Capabilities

- **SGR Extended Encoding via `ESC [ ? 1006 h`, paired with Mode `1000`, `1002`, or `1003`:** Encodes events as decimal `ESC [ < btn ; col ; row M` on press and `... m` on release, removing the 223-coordinate cap and identifying which button was released.
- **Button-Event Drag Tracking via `ESC [ ? 1002 h`:** Reports press, release, scroll wheel, and cell-by-cell pointer motion while any button is held, encoding `btn + 32`.
- **Any-Event Hover Tracking via `ESC [ ? 1003 h`:** Reports all pointer motion across cells even with no button pressed, enabling hover feedback and pointer-targeted scrolling.
- **Horizontal scroll and extra buttons:** Wheel left `66`, wheel right `67`, and extended mouse buttons 8–11—codes `128`–`131`—where forwarded by the emulator.
- **Pointer-aware scrolling:** Every click, drag, hover, and wheel event carries `(col, row)` cell coordinates so split-pane TUI layouts can scroll only the region under the pointer.

## Tier 4: Kitty Keyboard Protocol and SGR-Pixel Mouse

- **Applies to:** Kitty 0.20+, Ghostty 1.0+, WezTerm, Alacritty 0.13+, Foot, Rio, iTerm2 3.6.9+, recent Windows Terminal releases, Warp, and recent VS Code / `xterm.js` builds. Applications probe support at runtime with `ESC [ ? u` alongside Primary Device Attributes `ESC [ c`.
- **POSIX standard:** Not specified in POSIX.

### Kitty Keyboard Protocol (`CSI u`)

Enabled progressively via a mode stack—`ESC [ > <flags> u` to push and `ESC [ < u` to pop on exit:

- **Flag `1`—disambiguate:** Eliminates Tier 0 collisions completely: `Tab` differs from `Ctrl+I`, `Enter` differs from `Ctrl+M`, `Backspace` differs from `Ctrl+H`, `Esc` differs from `Ctrl+[` and `Alt+<key>`, and `Ctrl+Shift+A` differs from `Ctrl+A`. Also reports `Super`/`Cmd`, `Hyper`, and `Meta` modifiers unless intercepted by the operating system or terminal shortcut layer.
- **Flag `2`—event types:** Distinguishes key press, repeat, and release lifecycle events.
- **Flag `4`—alternate keys:** Reports both shifted and base-layout keys alongside the produced character for layout-independent shortcuts.
- **Flag `8`—all keys as escape codes:** Reports unmodified printable keys and standalone modifier keypresses—`Shift`, `Ctrl`, `Alt`, or `Super` pressed alone—as structured `CSI u` sequences.
- **Flag `16`—associated text:** Attaches the generated Unicode text directly inside the structured key event.

### SGR-Pixel Mouse

- **SGR-Pixel Encoding via `ESC [ ? 1016 h`, layered on `1006` plus `1000`, `1002`, or `1003`:** Replaces 1-based cell coordinates with exact pixel `(x, y)` coordinates inside the terminal viewport for sub-cell hit testing and smooth drag gestures. Supported in `xterm` 369+, Kitty, Ghostty, WezTerm, Foot, iTerm2, and `xterm.js`.
