<!-- TODO: Verify IP origin and add an authorship/copyright notice or attribution; file mixes personal notes with AI-generated excerpts. -->

## Doom Emacs: Bookmarks/links/commandss on default initial doom emacs page

Recently opened files: SPC f r
Reload last session: SPC q l
Open org-agenda: SPC o A
Open project: SPC p p
Jump to bookmark: SPC RET
Open private configuration: SPC f P
Open documentation: SPC h d h

## Emacs Global Keybinding Prefixes

M-x -> `execute-extended-command`: Run any command by name (interactive functions).
C-x -> Prefix for file, buffer, window, and session management.
C-c -> Prefix for user-defined bindings and mode-specific commands.
C-h -> Help prefix:	access Emacs help system and documentation.
C-u -> Universal argument: prefix to modify behavior or pass arguments to commands.

## Splitting the init file

Loading another file with (require 'my‑bootstrap) or (load "my‑bootstrap") simply executes its top‑level forms in the same global environment—exactly as if you had pasted them at that point. Therefore:

elisp
Copy
Edit
;; init.el
(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))
(require 'bootstrap)    ; package archives, use‑package setup
(require 'keys)         ; all your key‑binding code
(require 'ui)           ; fonts, themes, UI toggles
Inside lisp/keys.el you could place the use‑package ergoemacs-mode block above, finish the file with (provide 'keys), and nothing else changes.

No extra scoping rules, no wrappers required: Emacs just reads and evals the forms in order.

That should give you durable keybindings, keep the file readable, and stay fully portable to a blank install. Let me know if anything still acts up after you switch to ergoemacs-fixed-key.

## Hosting Your Own Archive for Free

You can host your own Emacs package archive for free using GitHub (or any static file host).
The archive is just a directory with a packages/ subdirectory and an archive-contents file.
You can use quelpa or straight.el to install directly from a git repo.
For a full archive, see MELPA’s guide to creating your own archive.
You can have one repo as the archive, and each package as a separate repo (pointed to by recipes).

## Conditional Code for GUI/Terminal/Both

;; GUI only
(when (display-graphic-p)
  ;; code for GUI Emacs
  )

;; Terminal only
(unless (display-graphic-p)
  ;; code for terminal Emacs
  )

;; Both: just write code outside those blocks

## The timing of enabling modes in `use-package`

### Option 1

```emacs-lisp
(use-package company
    :config
    (global-company-mode 1))
```

- **Enables company-mode globally** as soon as the package is loaded and configured.
- This is the most common and straightforward way.
- Works well for most cases.
- Usually sufficient.

### Option 2

```emacs-lisp
(use-package company
    :hook (after-init . global-company-mode))
```

- **Enables company-mode globally after Emacs finishes initializing.**
- Useful if you want to ensure all other initialization (including customizations and package setups) happens before company is enabled.
- Slightly delays enabling company-mode until after all init files are loaded.

##

TODO: Fact check AI.

1. Where to put each setting, and what each does
Best in early-init.el
(Put here for earliest effect, before frames/packages load.)

debug-on-error
    Show error backtraces immediately when errors occur (useful for debugging).

load-prefer-newer
    Prefer newer .el files over .elc (byte-compiled) files when loading.

package-enable-at-startup
    Prevent Emacs from auto-initializing packages before your config runs.

inhibit-startup-message
    Suppress the initial message in the *scratch* buffer.

inhibit-startup-screen
    Disable the Emacs splash/startup screen.

initial-scratch-message
    Set the initial message in the *scratch* buffer (often blank).

inhibit-startup-echo-area-message
    Suppress the minibuffer startup message ("For more information about GNU Emacs...").

inhibit-default-init
    Prevent loading the default default.el file.

frame-inhibit-implied-resize
    Prevent Emacs from resizing the frame implicitly at startup (improves startup visuals).

use-dialog-box
    Disable GUI dialog boxes; use minibuffer for prompts.

use-file-dialog
    Disable file selection dialogs; use minibuffer instead.

use-short-answers
    Allow y/n instead of yes/no for prompts.

package-quickstart
    Prevents package.el from preloading packages before your config runs.

custom-file
    Set a separate file for Emacs customizations (keeps your config clean).

    Can be in either, but often in early-init.el for performance:
auto-mode-case-fold
    Make auto-mode-alist case-sensitive (slightly faster file mode detection).

fast-but-imprecise-scrolling
    Speeds up scrolling by not fontifying unscrolled regions immediately.

ffap-machine-p-known
    Prevents Emacs from trying to ping hostnames that look like files (faster file finding).

idle-update-delay
    Increases the delay before Emacs updates the UI when idle (can improve performance).

inhibit-compacting-font-caches
    Disables font cache compaction for better performance with many fonts.

read-process-output-max
    Increases the amount of data Emacs reads from subprocesses at once (improves LSP and other integrations).

redisplay-skip-fontification-on-input
    Skips fontification when user input is detected (improves scrolling performance).
    Best in init.el
    (These are less critical for startup visuals and can be set after Emacs loads.)

auto-save-list-file-prefix
    Disables auto-save file creation.

create-lockfiles
    Disables creation of .#lock files.

make-backup-files
    Disables creation of backup files (~).

vc-follow-symlinks
    Automatically follow symlinks in version-controlled files.

---

`neotree` lines only get taller when Emacs decides a line needs extra pixels for one of three reasons:

| why the line expands                                                                                                | what fixes it                                                               |
| ------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------- |
| **`line-spacing`** – any non‑nil/non‑0 value adds extra pixels under every line in that buffer                      | keep it `nil` or `0`                                                        |
| **a face has `:height` ≠ 1.0** – Emacs enlarges the whole line to fit the tallest glyph                             | make every neotree face inherit `default` with `:height 1.0`                |
| **icon glyphs are physically higher than the default font** – happens when the icon font’s ascent/descent is bigger | scale the icon fonts down until their pixel height matches the default font |

Put those three rules in code and nothing else is needed:

```emacs-lisp
;; Icons ──────────────────────────────────────────────────────────
(use-package nerd-icons
  :config
  (unless (find-font (font-spec :name "Symbols Nerd Font Mono"))
    (nerd-icons-install-fonts t))
  ;; Tweak until the icons are the same pixel height as normal text.
  (setq nerd-icons-scale-factor 0.90               ;≈ default font height
        all-the-icons-scale-factor nerd-icons-scale-factor))

;; Neotree ────────────────────────────────────────────────────────
(use-package neotree
  :custom
  (neo-window-position 'left)
  (neo-show-hidden-files t)
  (neo-theme (if (display-graphic-p) 'icons 'arrow))
  (neo-window-width 40)
  (neo-window-fixed-size nil)

  :config
  ;; 1. Remove any extra inter‑line padding.
  (add-hook 'neo-after-create-hook (lambda () (setq-local line-spacing 0)))

  ;; 2. Force every Neotree face to exactly the same height as `default`.
  (dolist (face '(neo-button-face
                  neo-dir-link-face
                  neo-file-link-face
                  neo-root-dir-face
                  neo-expand-btn-face))
    (set-face-attribute face nil :inherit 'default :height 1.0))

  ;; 3. Optional – open tree at startup.
  (defun my/neotree-startup ()
    (neotree-dir "/")
    (neotree-show))
  (add-hook 'emacs-startup-hook #'my/neotree-startup))
```

**Why each line matters**

* `nerd-icons-scale-factor` / `all-the-icons-scale-factor` – reduces icon glyph height.
* `line-spacing` – set to `0` (or `nil`) so no blank pixels are inserted.
* `set-face-attribute … :height 1.0` – prevents any Neotree face from requesting extra vertical space.

After evaluating this, every Neotree row will be exactly the same pixel height as a line in your main text buffer.

---
