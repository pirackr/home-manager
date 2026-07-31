# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Home Manager configuration (Nix flakes) for declarative user environments across three targets:
- `pirackr@work` (aarch64-darwin) — macOS work machine, `/Users/user`
- `pirackr@home` (x86_64-linux) — Linux home machine, Hyprland desktop, `/home/pirackr`
- `dev@container` (aarch64-linux) — devcontainer profile, `/home/dev`, mounts the host tree at `/mnt/home-manager` via `mkOutOfStoreSymlink`

## Build & Test Commands

```bash
home-manager switch --flake .#pirackr@work    # apply work config
home-manager switch --flake .#pirackr@home    # apply home config
home-manager build --flake .#pirackr@home     # build without switching

nix build .#homeConfigurations."pirackr@home".activationPackage   # equivalent explicit build
nix build .#homeConfigurations."pirackr@home".activationPackage --dry-run   # check what would be built/fetched (no local source builds is the target state — see tasks.md T2)

nix flake update      # bump inputs
nix flake check       # eval-check all configurations
```

There is no `tests/` directory and no CI — validation is manual: run a `build`/`--dry-run`, then a real `switch`, and spot-check the affected app.

## Architecture

### Flake structure

`flake.nix` defines the three `homeConfigurations` above. Only `pirackr@work` and `pirackr@home` import `./modules/common.nix`; `dev@container` uses `./users/container.nix` standalone. `superpowers` (flake=false) and `dms` (DankMaterialShell) are passed to modules via `extraSpecialArgs`; `dms` is only wired to the `pirackr@home` config.

### Module system

Every file in `modules/` follows the same shape:
```nix
{
  options.modules.<name>.enable = lib.mkEnableOption "...";
  config = lib.mkIf config.modules.<name>.enable { ... };
}
```
Modules are enabled per-user in `users/*.nix` under a `modules = { ... }` block, not in `common.nix`.

`modules/common.nix` is the shared base (imported by both non-container users): package list, direnv, sccache systemd service, `nix.settings`, emacs daemon service. Platform-specific packages use `lib.optionals pkgs.stdenv.isLinux [ ... ]`.

Key modules:
- `git.nix`, `fish.nix`, `vim.nix`, `tmux.nix`, `kitty.nix` — one file each, `programs.<x>` wrapped in the enable-option pattern
- `k8s.nix`, `fcitx.nix`, `rq-cli.nix` (builds a Quip API CLI from `rustPlatform.buildRustPackage`, source passed via `modules.rq-cli.src`)
- `hypr.nix` — Hyprland + DankMaterialShell. `installHyprland`/`installDms` default to `false`: the system (not Nix) owns those binaries; HM only manages config, symlinked out-of-store into `dotfiles/`. Do NOT flip these defaults without checking `refactor.md`/`tasks.md` — a prior `!builtins.pathExists` auto-detect never worked under pure eval and was replaced with explicit flags for exactly this reason.
- `emacs/` — split by concern (`core`, `completion`, `editing`, `development`, `themes`, `evil`, `haskell`, `vterm`, `languages/*`), all imported by `emacs/default.nix`. This is mid-migration to plain editable dotfiles (see `tasks.md` T6) — check current state before assuming the DSL in `emacs-init.nix` is still authoritative.
- (`scripts/` — utility scripts packaged with `writeScriptBin`/`writeShellApplication` — was removed entirely on 2026-07-31, along with its `splunk-query` and `workspace` scripts)
- `ui/` — `default.nix` imports `gtk.nix` + `rofi.nix` only; other UI pieces (waybar/mako/hyprlock) were removed once DMS took over those responsibilities (see `tasks.md` T1b) — don't re-add them without checking why they were dropped

### Dotfiles / editable-config pattern

There is an active migration (see `refactor.md`, `tasks.md`) away from generating config content inside Nix (`extraConfig` strings, `toJSON`) and toward plain files under `dotfiles/` linked with `config.lib.file.mkOutOfStoreSymlink`, so edits land directly in the repo without a full `switch`. Precedent: `users/container.nix`. Status per module differs — `tasks.md` is the source of truth for what's done vs. pending (e.g. kitty/tmux were migrated to dotfiles and then explicitly reverted back to HM-generated `programs.*` per user request — check the T5b note before "fixing" that).

When editing a module, check `tasks.md` for an in-flight task touching it before assuming its current shape is final.

### Secrets

`users/work.nix` and `users/skills/**` are encrypted at rest via **transcrypt** (`filter=crypt diff=crypt merge=crypt` in `.gitattributes`, key in `git-crypt-key` — despite the filename this repo uses transcrypt, not git-crypt, for actual encryption; `git-crypt` the package is only in the `home.packages` list as a tool). Never commit decrypted contents of these paths.

## Commit convention

Conventional commits, `type(scope): description` — types `feat`/`chore`/`fix`, scope = module name. Example: `fix(hypr): migrate device + windowrules to Hyprland 0.56 syntax`.

## Other docs in this repo

- `refactor.md` — current refactor goals/diagnosis/plan (speed + direct-edit dotfiles migration)
- `tasks.md` — per-task breakdown of that refactor with pass/fail measurements; check this before touching a module under active migration
- `AGENTS.md` — an older, now partially stale architecture doc (references a `tests/` dir, `secrets/`+sops, and a `modules/agents/` that don't exist in this branch); this file supersedes it for day-to-day guidance
