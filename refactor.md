# Refactor Plan

## Goals

1. Faster iteration: rebuild/switch after small changes must be quick
2. Direct editing of final config files, while home-manager still manages them

## Diagnosis (measured 2026-07-31)

- `home-manager switch` **FAILS without `--impure`**: nixGL uses `builtins.currentTime`
  and Nix 2.35 ignores `pure-eval = false` from nix.conf (verified: `nix config show`
  → `pure-eval = true`). Warm-store build with `--impure`: ~9s.
- `dontCheck` map in `modules/common.nix` wraps every package in `overrideAttrs` →
  unique drvs NOT on cache.nixos.org → every `nix flake update` = local source builds
  of firefox, podman, azure-cli, nodejs, texlive… (hours). Lock was 7 months stale
  (Dec 2025 → Jul 2026).
- `texlive.combined.scheme-full` = ~4GB + ~3000 bin symlinks re-linked on **every**
  activation.
- nixGL wrapper re-derives on every switch (impure-nvidia-version-file builds each time).
- Precedent: `users/container.nix` already uses
  `config.lib.file.mkOutOfStoreSymlink` for the repo tree.

## Plan A — Speed

- Drop the `dontCheck` map → packages come from cache.nixos.org; `nix flake update`
  becomes downloads, not local builds
- `scheme-full` → `scheme-medium` (org-mode LaTeX export still works; add `latexmk`
  explicitly if needed)
- Remove nixGL everywhere (flake input, `users/home.nix`, `ui/hyprland.nix` wrap) →
  kills the `--impure` requirement and the per-switch wrapper rebuild

## Plan B — Direct edit (still HM-managed)

- New `modules/dotfiles.nix`: option `modules.dotfiles.dir` (default
  `~/.config/home-manager/dotfiles`); consumers link repo files with
  `config.lib.file.mkOutOfStoreSymlink` → the symlink points **into the repo**,
  so editing a file = live config change + `git diff`; HM still owns packages,
  services, symlinks, and reload hooks
- Pattern 1 (programs.X stays): `extraConfig` sources the dotfile
  (tmux `source-file`, kitty `include`, vim `so`, fish `source`)
- Pattern 2 (full takeover): `xdg.configFile`/`home.file.source = mkOutOfStoreSymlink`
  (waybar, rofi, mako, hyprlock, hyprpaper)
- Edit loop becomes: edit repo file → app hot-reload (kitty Ctrl+Shift+F5,
  tmux `bind r`) → no `home-manager switch` needed for content changes

## Module migration matrix

| Module | Content → dotfiles/ | Nix keeps |
|---|---|---|
| tmux | `tmux/tmux.conf` (colors, keybinds, extraConfig blob) | enable, shell, prefix, mouse |
| kitty | `kitty/kitty.conf` (all settings + colors + font size 13) | enable |
| fish | `fish/interactive.fish` (interactiveShellInit) | aliases, plugins |
| vim | `vim/vimrc` (extraConfig) | settings |
| git | — (structured identity, keep Nix) | all |
| waybar | `waybar/config.json` + `style.css` (plain JSON, no `toJSON`) | packages |
| rofi | `rofi/config.rasi` + `catppuccin-frappe.rasi` | packages |
| mako | `mako/config` (settings + extraConfig merged) | service, packages |
| hyprland | `hypr/hyprland-extra.conf` (exec-once, binds, devices) | settings, env |
| hyprlock | `hypr/hyprlock.conf` + `hyprpaper.conf` | packages |
| gtk | — (keep Nix, structured theme) | all |
| emacs | `emacs/init.el` + `early-init.el` (extracted from generated config) | packages (epkgs list), service |

## Emacs refactor

- Retire `emacs-init.nix` (560L use-package DSL generator) + the trivialBuild
  machinery
- Extract the generated `init.el`/`early-init.el` from the store once →
  `dotfiles/emacs/` as plain editable files
- New emacs module: `home.file."emacs.d/init.el".source = mkOutOfStoreSymlink` +
  `programs.emacs.extraPackages` with the collected epkgs list (from
  core/completion/editing/development/themes/evil/haskell/vterm/languages)
- `.emacs.d/init.el` wrapper `(require 'hm-init)` goes away; init.el IS the file
- Nix emacs daemon service unchanged

## Verification

- `home-manager build --flake .#pirackr@home` WITHOUT `--impure` must succeed
- `emacs -Q --batch` loads the new init.el without errors
- `fish -c true` smoke test; `./tests/run-all-tests.sh`
- Update AGENTS.md architecture section (dotfiles/ dir, modules.dotfiles)

## Open questions

- Work machine (aarch64-darwin) gets the same migration — OK? (init.el is already
  cross-platform)
- `scheme-medium` vs explicit texlive package list — need `latexmk`?
- Whether to keep the `--impure` requirement for the container (unaffected) or
  anything else referencing nixGL

## Tasks

Task breakdown with per-task fixes and measurements: see `tasks.md`


