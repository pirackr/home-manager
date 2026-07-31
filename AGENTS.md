# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is a Home Manager configuration using Nix flakes for declarative user environment management across macOS (darwin) and Linux systems. It supports two user profiles:
- `pirackr@work` (aarch64-darwin): macOS work machine at /Users/user
- `pirackr@home` (x86_64-linux): Linux home machine at /home/pirackr

## Building and Testing

### Build Commands

Build a specific configuration:
```bash
home-manager switch --flake .#pirackr@work
home-manager switch --flake .#pirackr@home
```

Build without switching (test only):
```bash
nix build .#homeConfigurations."pirackr@work".activationPackage
nix build .#homeConfigurations."pirackr@home".activationPackage
```

Update flake inputs:
```bash
nix flake update
```

### Testing

There is no test suite and no CI. Validation is manual:

```bash
# 1. does it eval + what would rebuild?
nix build .#homeConfigurations."pirackr@work".activationPackage --dry-run

# 2. any option warnings? (should print [ ])
nix eval .#homeConfigurations."pirackr@work".config.warnings

# 3. build without switching
home-manager build --flake .#pirackr@work
```

Note `pirackr@home` *evaluates* fine on darwin (only building it needs a Linux
builder), so both profiles can be eval-checked from either machine.

### Development Shell

Enter development environment:
```bash
nix develop
```

## Architecture

### Flake Structure

- **flake.nix**: Entry point defining three homeConfigurations
  (`pirackr@work` aarch64-darwin, `pirackr@home` x86_64-linux,
  `dev@container` aarch64-linux)
- **users/**: Per-user configuration files (work.nix is transcrypt-encrypted)
  - `work.nix`: macOS work profile with API keys (encrypted at rest in git)
  - `home.nix`: Linux home profile with the Hyprland/DMS desktop
  - `container.nix`: devcontainer profile; imports nothing from `modules/`
- **modules/**: Modular configuration split by functionality
  - `common.nix`: Shared configuration imported by both `pirackr@*` profiles
- **dotfiles/**: Plain, directly-editable config files symlinked into
  place via `config.lib.file.mkOutOfStoreSymlink` (e.g. `dotfiles/emacs/`,
  `dotfiles/dms/settings.json`). Edits apply on app reload without a
  `home-manager switch`.

### Module System

All modules follow the pattern:
```nix
{
  options.modules.<name>.enable = lib.mkEnableOption "...";
  config = lib.mkIf config.modules.<name>.enable { ... };
}
```

Enable modules in user files:
```nix
modules = {
  vim.enable = true;
  emacs.enable = true;
  # ... etc
};
```

### Core Modules (in modules/)

- **common.nix**: Base packages, tmux, kitty terminal, direnv, fonts, sccache
- **git.nix**: Git configuration
- **fish.nix**: Fish shell with plugins (grc, plugin-git, theme-l)
- **vim.nix**: Vim editor setup
- **k8s.nix**: Kubernetes tools (kubectl, k9s, etc.)
- **fcitx.nix**: Input method configuration (Linux only)
- **emacs/**: Emacs configuration
  - `default.nix`: Enables Emacs, installs the package set via
    `programs.emacs.extraPackages`, and symlinks `~/.emacs.d/init.el` +
    `early-init.el` into the repo via `config.lib.file.mkOutOfStoreSymlink`
  - The actual config lives in `dotfiles/emacs/` (`init.el`, `early-init.el`)
    as plain directly-editable files — no `home-manager switch` needed for
    content edits, just restart Emacs. Previously this was a generated
    use-package DSL (`emacs-init.nix` + sub-modules) which is now retired.
- **scripts/**: Utility scripts
  - `splunk-query`: Query Splunk API
  - `workspace`: Multi-repo workspace manager with stow and git
- **ui/**: Linux desktop bits that are not the compositor
  - `gtk.nix`: GTK theme with Catppuccin
  - `rofi.nix`: Application launcher
- **hypr.nix**: Hyprland + DankMaterialShell. The system owns the binaries
  (`installHyprland`/`installDms` default `false`); this module owns the config.
  DMS provides the bar, notifications and lock screen, which is why the old
  `ui/{mako,waybar,hyprlock}.nix` modules were removed.

### Package Management

Packages are installed unmodified so they stay substitutable from
cache.nixos.org. A `dontCheck` overlay used to wrap every package here; it made
every derivation unique and therefore uncached, turning each `nix flake update`
into hours of local source builds. Do not reintroduce it.

Platform-specific packages are added conditionally:
```nix
++ lib.optionals pkgs.stdenv.isLinux [ ... ]
```

### Security

- **transcrypt** (not git-crypt, despite the `git-crypt-key` filename) encrypts
  files matched in `.gitattributes` — currently `users/work.nix`.
- Encryption is **at rest in git only**. The working tree is plaintext, and
  anything in `home.sessionVariables` is rendered into a world-readable store
  path (`hm-session-vars.sh`, mode 444) and retained in every past generation.
  Do not put secrets in `sessionVariables`; read them from a mode-0600 file at
  runtime instead (see `modules/scripts/splunk-query`, which reads
  `~/.splunk-query-cli/.env`).
- Never commit unencrypted secrets or API keys.

### Key Technologies

- **sccache**: Rust compilation cache (configured with 20G cache, auto-starts on Linux via systemd)
- **direnv**: Automatic environment loading with nix-direnv integration
- **tmux**: Terminal multiplexer with Catppuccin Frappe theme
- **kitty**: GPU-accelerated terminal with Catppuccin Frappe theme
- **Emacs daemon**: Auto-starts with user session via systemd/launchd

### Environment Variables

Set in common.nix sessionVariables:
- `EDITOR=vim`
- `RUSTC_WRAPPER=sccache` for Rust build caching
- `SCCACHE_DIR` and `SCCACHE_CACHE_SIZE`

User-specific variables go in users/*.nix (e.g., ANTHROPIC_API_KEY in work.nix).

## Common Patterns

### Adding a New Package

Add to common.nix for all users:
```nix
home.packages = [
  pkgs.your-package
  ...
];
```

Or add to specific user file (users/work.nix or users/home.nix).

### Adding a New Module

1. Create modules/yourmodule.nix with enable option pattern
2. Import in common.nix imports list
3. Enable in user files: `modules.yourmodule.enable = true;`

### macOS-Specific Configuration

The work profile (macOS) uses mac-app-util for proper application integration and sets Option key as Alt for Emacs keybindings in kitty.

### Linux-Specific Configuration

The home profile (Linux) uses:
- Hyprland + DankMaterialShell (system-provided binaries), GTK, rofi
- systemd services for background tasks
- xdg-portal configuration

## Commit Convention

This repo uses conventional commits: `type(scope): description`
- Types: `feat`, `chore`, `fix`
- Scope is the module name (e.g., `agent`, `scripts`, `emacs`)
- Examples: `feat(agent): add support for codex`, `chore(scripts): remove grafana-cli`

## Nix Configuration

User-level nix.conf is generated at ~/.config/nix/nix.conf with:
- Experimental features: nix-command, flakes
- Parallelism: max-jobs = auto, cores = 0 (use all available)

## File Notes

- `CLAUDE.md` and `AGENTS.md` at root are both real files with overlapping
  content. `refactor.md` holds the current audit + speed notes; `tasks.md`
  tracks the refactor task status.
- No CI/CD pipeline and no test suite; validation is manual (see Testing above)
