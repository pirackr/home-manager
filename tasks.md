# Refactor Tasks

Each task resolves exactly 1 problem. Status tracked by completion.

## T1 — Switch works without `--impure` ✅ DONE
- **Problem**: nixGL's `builtins.currentTime` breaks pure eval (Nix 2.35 ignores
  `pure-eval = false` from nix.conf); every switch currently requires `--impure`
- **Fix**: removed nixGL input from flake.nix, wrapper from users/home.nix; deleted
  `modules/ui/hyprland.nix` (HM hyprland config); system hyprland config now tracked
  in the repo at `dotfiles/hypr/` (hyprland.lua + dms/) and linked via
  `modules/hypr.nix` + `mkOutOfStoreSymlink`
- **Measure**: `home-manager build --flake .#pirackr@home` (no flags) exits 0;
  `nix build .#homeConfigurations."pirackr@home".activationPackage --dry-run`
  succeeds — **passes** (16s build, 11s switch)
- **Notes**: 
  - removed dangling `agents.enable = true` from home.nix (module doesn't exist)
  - `dconf.enable = false` in home.nix — no /etc/dbus-1 on this machine, dconf
    activation aborted every switch
  - gitbutler dropped from common.nix (blocked): crates.io API 403s non-browser
    UAs, pkg not on cache.nixos.org at current rev → see T7 (nixpkgs update)
  - live rofi config preserved as `~/.config/rofi/config.rasi.backup` (HM now
    manages rofi — migrate to dotfiles/ in T5e)
  - DMS (DankMaterialShell): `~/.config/hypr/dms/*.lua` are tool-generated
    outputs (do not edit); the real config is `~/.config/DankMaterialShell/
    settings.json` — default source `dotfiles/dms/settings.json`, managed via
    `modules.hypr.dms.settings` option (fromJSON default, toJSON output).
    NOTE: DMS runs live and may rewrite settings.json on save (clobbers the
    HM-managed file until next switch).
    Note: DMS migrated its config dir `~/.config/dms/` → `~/.config/
    DankMaterialShell/`

## T1b — Nix fallback for hyprland + dms; UI module audit ✅ DONE
- **Problem**: fresh machine without hyprland/dms would be broken; unused UI
  modules (mako/waybar/hyprlock) still active despite DMS providing dock,
  notifications, and lock screen itself
- **Fix**:
  - added `dms` flake input (`github:AvengeMedia/DankMaterialShell`), passed via
    extraSpecialArgs to `pirackr@home`
  - `modules/hypr.nix`: `installHyprland` / `installDms` options — NOTE: the
    original `!builtins.pathExists` auto-detect NEVER worked (pure flakes eval
    returns false for absolute paths, same impure-builtin class as nixGL's
    `currentTime`); defaults are now explicit `false` — system owns the
    binaries (hyprland via nixGL wrapper); set true only on machines lacking
    system packages
  - deleted `modules/ui/{mako,waybar,hyprlock}.nix`; trimmed ui/default.nix
    imports + mkDefault list and `users/home.nix` ui block
- **Measure**: `home-manager build --flake .#pirackr@home` + switch exit 0;
  hyprland.lua + settings.json resolve to HM store paths (configs now fully
  HM-managed via `builtins.readFile`); profile bin no longer contains
  mako/waybar/hyprlock AND no longer shadows system hyprland/dms — **passes**
- **Notes**: corrected claim — kitty AND hyprland both need OpenGL (kitty
  dlopens system `libGL.so.1` for its renderer; hyprland renders via EGL/DRM).
  They run from nix on non-NixOS because nixpkgs links them against its own
  mesa, as long as the system provides the GPU/driver stack (/dev/dri). nixGL
  exists for exactly this class of GL app (X11/GLX and others that can't reach
  the system GL); kitty was previously nixGL-wrapped. nixGL was removed for
  `builtins.currentTime` breaking pure eval (T1), NOT because GL isn't needed —
  if kitty/hyprland break after a system GL change, restore a pure-safe wrapper
  (e.g. `pkgs.kitty` + `libGL` via ld-library-path override) rather than nixGL.
  Kept gtk + rofi (rofi bound in hyprland.lua MOD+D; gtk themes
  rofi/firefox/fcitx5)

## T2 — No more source rebuilds after flake update ✅ DONE
- **Problem**: `dontCheck` map wraps every package in `overrideAttrs` → drvs not on
  cache.nixos.org → hours of local builds (firefox, podman, azure-cli, nodejs…)
  after every nixpkgs bump
- **Fix**: dropped the `dontCheck` helper + map in modules/common.nix; packages
  now build unmodified → all substitutable
- **Measure**: `nix build ... --dry-run` shows 0 local package source builds
  (only cheap per-user `*-fish-completions.drv` + activation plumbing);
  28 paths fetched (197 MiB) — **passes**; after `nix flake update` a full
  `home-manager switch` finishes < 15 min

## T3 — Trim texlive activation bloat ✅ DONE
- **Problem**: `scheme-full` = ~4GB + ~3000 bin symlinks re-linked on every switch
- **Fix**: `scheme-medium` (+ `latexmk` explicitly if org-export needs it)
- **Measure**: `ls ~/.nix-profile/bin | wc -l` drops by thousands; store size of
  texlive `nix path-info -Sh` shrinks by GB; activation wall-time drops —
  **passes**: `texlive-combined-full` 3.9 GiB → `-medium` 785 MiB (-3.1 GiB);
  profile bin count 724 → 537; latexmk present in scheme-medium (no explicit
  add needed); full `home-manager switch` ok

## T4 — Config files directly editable (dotfiles machinery)
- **Problem**: all config content generated into the store → cannot edit final
  files; every tweak requires a full switch
- **Fix**: `modules/dotfiles.nix` (option `modules.dotfiles.dir`) +
  `mkOutOfStoreSymlink` links pointing into the repo
- **Measure**: edit a repo dotfile → app hot-reloads (tmux `bind r`, kitty
  Ctrl+Shift+F5) with NO `home-manager switch`; `git diff` shows the edit;
  symlink still re-created by switch

## T5 — Per-module migration to dotfiles/
- **Problem**: modules still generate content in Nix (not editable)
- **Fix** (1 problem per module, each independently verifiable):
  - T5a tmux: `extraConfig` blob → `dotfiles/tmux/tmux.conf` + `source-file`
  - T5b kitty: ⏪ REVERTED (2026-07-31) — kitty + tmux moved back to
    home-manager-managed per user request: `programs.kitty` (package = null on
    Linux, system /usr/bin/kitty) + `programs.tmux` restored in
    modules/{kitty,tmux}.nix; dotfiles/{kitty,tmux}/ deleted; hypr stays
    symlinked (lua config + tool-generated DMS outputs cannot be HM-generated)
  - T5c fish: `interactiveShellInit` → `dotfiles/fish/interactive.fish` + `source`
  - T5d vim: `extraConfig` → `dotfiles/vim/vimrc` + `so`
  - T5e ui: waybar/rofi/mako/hyprlock/hyprpaper full takeover via
    `mkOutOfStoreSymlink`; hyprland extraConfig → `source`
- **Measure**: config file is a symlink into the repo (`readlink -f`), app loads it
  identically (diff generated content vs file content = empty), edit-then-reload
  works per app

## T6 — Emacs to plain editable init.el ✅ DONE
- **Problem**: `emacs-init.nix` (560L DSL) generates init.el into the store;
  editing requires regenerating via Nix
- **Fix**: retired the DSL + trivialBuild machinery; extracted the generated
  init.el/early-init.el → `dotfiles/emacs/` as plain editable files; new
  `modules/emacs/default.nix` keeps only the epkgs list
  (`programs.emacs.extraPackages`), toolchain home.packages (cmake, scala,
  haskell-tools), `EGLOT_BOOTSTRAP_EXEC`, and links `~/.emacs.d/init.el` +
  `early-init.el` via `config.lib.file.mkOutOfStoreSymlink` with an absolute
  *string* path (a path value would be copied into the store, defeating
  direct editing)
- **Measure**: `emacs --batch -l init.el` loads with 0 errors; daemon starts
  (`emacs --daemon`), `(emacs-init-time)` = 0.44s; `package-alist` = 100;
  symlink chain resolves to the live repo file — **passes**
- **Notes**:
  - `orgDirectory`/`orgRoamDirectory` module options kept but deprecated
    (work.nix is git-crypt encrypted; values are baked into init.el now)
  - Fixed pre-existing `:mode` syntax bugs in init.el (old DSL emitted
    unquoted `:mode \.hcl\'` → use-package parse errors; now `:mode "\\.hcl\\'"`)

## T7 — Refresh stale flake.lock cheaply
- **Problem**: lock is 7 months stale; updating was punishing due to T2/T3
- **Fix**: after T1–T3, `nix flake update` + switch is cheap
- **Measure**: full update+switch cycle < 15 min; spot-check home config still
  builds on darwin (`nix flake check` / dry-run for `pirackr@work`)

## Measurement methodology

- Build/eval time: `time home-manager build --flake .#pirackr@home`
- What would build: `nix build ... --dry-run` (count "building" lines)
- Activation time: between "Starting Home Manager activation" and
  "Activation finished!" log lines
- Store/link size: `nix path-info -Sh` per package; `ls ~/.nix-profile/bin | wc -l`
- Emacs startup: existing `[perf]` startup timer message
- Direct edit: manual test per app (edit → reload → confirm)
- Optional: a `tests/bench.sh` capturing the above into a before/after table
