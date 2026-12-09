# Ramen

<img src="Resources/icon-256.png" width="128" alt="Ramen app icon: a window reflected in a bowl of ramen">

A tiny, UI-less macOS window manager. No menu-bar icon, no settings UI, no config files.

**Why "Ramen"?** It's a bilingual pun. In Dutch, *ramen* means "windows" (plural of *raam*), which is what this app moves around. In Japanese, ラーメン is the noodle soup. Hence the icon: a window reflected in a bowl of ramen.

Press **`⌥⌘E`** to enter ramen mode for the focused window. Chain as many moves as you like; the mode exits on `Esc`, `⌥⌘E`, `Return`, or after 3 s without a layout or nudge key.

## Keymap

| Key | Action | Mode after |
|---|---|---|
| `1` `2` `3` | Left / middle / right third (full height) | Stays open (resets 3 s timer) |
| `⇧1` `⇧2` `⇧3` | Top / middle / bottom third (full width) | Stays open (resets 3 s timer) |
| Hold a digit, press another (e.g. `2`+`3`, `⇧2`+`⇧3`) | Span the thirds between them | Stays open (resets 3 s timer) |
| `⌘←` `⌘→` `⌘↑` `⌘↓` | Left / right / top / bottom half (pressing it again moves to the adjacent display) | Stays open (resets 3 s timer) |
| `Space` or `Tab` | Fill usable screen | Stays open (resets 3 s timer) |
| `←` `→` `↑` `↓` | Nudge by one cell of a 6×4 grid (pushing past the edge moves to the adjacent display) | Stays open (resets 3 s timer) |
| `Return` | Restore frame before Ramen first touched the window | Exits |
| `Esc` or `⌥⌘E` | Leave mode | Exits |

## First-time setup

1. Install Apple Command Line Tools (`xcode-select --install`).
2. Copy `ramen-dev.p12` and `ramen-dev.passphrase` from 1Password into `~/.config/ramen/signing/` (directory mode `700`, files mode `600`).
   - Only if no shared signing identity exists yet, generate one with `scripts/make-cert.sh` and save both files to 1Password.
3. Build, sign, install, and launch:
   ```sh
   scripts/install.sh
   ```
4. Grant Accessibility permission in **System Settings → Privacy & Security → Accessibility → Ramen**.

## Everyday commands

- **Update:** `git pull && scripts/install.sh`
- **Quit:** `pkill -x Ramen`
- **Test:** `scripts/test.sh`
