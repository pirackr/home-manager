# Refactor Notes

## Round 1 (2026-07-31) — speed + direct-edit dotfiles

Goals were (1) faster rebuild/switch, (2) directly editable config files while
home-manager still manages them.

Outcome: T1–T3 + T1b done (pure eval restored by dropping nixGL; `dontCheck` map
dropped so packages stay substitutable; texlive `scheme-full` → `scheme-medium`;
unused UI modules removed). T4–T7 still open. Per-task detail and measurements
live in `tasks.md` — that file remains the source of truth for task status.

Corrections to round-1 notes, found while measuring round 2:

- "Nix 2.35 ignores `pure-eval = false`" — the running nix is **2.25.3**
  (`/nix/var/nix/profiles/default/bin/nix`). The conclusion still holds:
  `~/.config/nix/nix.conf` does contain `pure-eval = false`, but
  `nix config show` reports `pure-eval = true`, so `modules/common.nix:148` is
  inert. The reason is that pure eval is the flake default, not a nix.conf miss.
- T2's "0 local package source builds" is true for `pirackr@home`'s nixpkgs
  packages, but **two local builds remain**: `rq-cli` (`buildRustPackage` over a
  private src) and `catppuccin-gtk` (`.override` → distinct drv, never cached).
- T3's texlive win (3.9 GiB → 785 MiB) was measured on **x86_64-linux**. On
  aarch64-darwin `texlive.combined.scheme-medium` is still a **3.2 GiB closure**
  (Perl/Python/ghostscript), so the work machine barely benefited.

---

## Round 2 audit (2026-07-31)

Full-repo review. Everything with a number below was measured on this machine
(aarch64-darwin, 12 cores, nix 2.25.3, daemon install) against the current
`pirackr@work` config. Items marked *(unmeasured)* are reasoned, not verified.

> **T6 landed while this audit was running** (commit `8b7a3f7`, "retire
> use-package DSL for directly-editable init.el"). `emacs-init.nix` and all 10
> sub-modules are deleted; `modules/emacs/` is now a single `default.nix`, and
> `dotfiles/emacs/{init,early-init}.el` are linked via `mkOutOfStoreSymlink`.
> All measurements above predate that commit and still describe the DSL build.
>
> **Resolved by it** (verified): the six broken `:mode` declarations (P1.1) — all
> of `.nix`, `.tf`, `.tfvars`, `.hcl`, `.scala`, `.sbt`, `.sc` now resolve
> correctly, with no use-package errors; the `emacs-init.nix` dead-code item in
> P2; and lever #2 in its entirety — editing `init.el` is now zero derivations.
>
> **Carried over unchanged** (verified still present): corfu never loading
> (P1.2 — `global-corfu-mode: nil` on the new init.el too), `dap-mode`
> (lever #7), `pkgs.cmake`, `EGLOT_BOOTSTRAP_EXEC`, inert `treesit-auto`,
> `hm-command-timer-mode`, eager `consult-hoogle` (lever #9), and the
> `haskell-tools` buildEnv (lever #5). The haskell/scala toolchains are now
> inside the `mkIf config.modules.emacs.enable` block, so the missing-guard
> concern is structurally fixed — but they still install whenever emacs is
> enabled, which is the work profile, so lever #5 still applies and needs its
> own sub-option.
>
> **Worth re-measuring** now that `init.el` is out of the store: the 53.1 s
> "touch one emacs option" figure, and whether the emacs derivation still
> changes often enough to keep triggering the daemon restart in #10.
>
> **Reading the line references below**: anything citing
> `modules/emacs/{completion,core,editing,development,evil,vterm,haskell,themes,languages/*}.nix`
> or `emacs-init.nix` is a **pre-T6 citation**. The equivalent code now lives in
> `dotfiles/emacs/init.el` (all elisp) or `modules/emacs/default.nix`
> (`extraPackages` + toolchain `home.packages`). The findings still hold where
> marked "carried over"; only the paths moved.

### Measured baseline — `pirackr@work`

| Metric | Value |
|---|---|
| Activation closure | **19.42 GiB across 3392 store paths** |
| Derivations in build graph | **~11,000** (10,103 by `--requisites`, 10,982 `.drv`s written) |
| Eval time, `pirackr@work` | **16–17 s** (does not warm up — see #3) |
| Eval time, `pirackr@home` | **9.6 s** (evals fine on darwin; only *building* needs a linux builder) |
| Switch, **no change at all** | **20.7 s** |
| Switch, **dotfile-only change** (3 drvs) | **20.4 s** — already cheap |
| Switch, **+1 package**, man caches on | **82.0 s** |
| Switch, **+1 package**, man caches off | **25.3 s** |
| Rebuild after touching one emacs option | **53.1 s** |
| `man-cache` derivation alone | **33–51 s** (mandb over 1879 pages, single-threaded, 0–10% CPU) |
| `nix build` once everything is cached | **1.49 s** |
| `home.path` | 514 entries in `bin`, 897 paths at depth ≤3 |
| `~/.nix-profile/bin` | 517 entries |
| HM generations retained | **35**, back to 2026-04-14 |
| `/nix/store` | **59 GB, 59,498 paths** |
| Flake input source trees | **1207 MiB**, of which **~1.09 GiB is 6 duplicate nixpkgs checkouts** |

Largest single paths (self size, not closure):

```
1398.9 MiB  ghc-9.10.3            410.4 MiB  lsp-types-2.3.0.1
 752.9 MiB  ghc-9.10.3-doc        382.5 MiB  emacs-30.2
 616.4 MiB  ghc-lib-parser        380.4 MiB  llvm-21.1.8-lib   (x2)
 458.9 MiB  apple-sdk-15.5        346.1 MiB  apple-sdk-14.4    (x2)
 340.8 MiB  zulu-ca-jdk-21.0.8    288.6 MiB  clang-21.1.8-lib  (x2)
```

Aggregates: `-doc` outputs **2.10 GiB / 418 paths**; duplicate-name paths (same
package built twice from different nixpkgs) **1.70 GiB**; `home-manager-path`
alone **17.1 GiB**.

The dominant contributor, measured by **config counterfactual** (disable the
module, rebuild, compare) rather than by name-matching:
**`modules/emacs/haskell.nix` = 9.2 GiB / 868 paths, 47% of the closure.**
Removing it takes the closure to **10.2 GiB / 2524 paths**. Per tool: HLS
8.8 GiB / 726 paths (327 `-doc`), hoogle 5.1 GiB / 497 paths (220 `-doc`),
ormolu 5.2 GiB, cabal-install 4.7 GiB, ghc 3.3 GiB. (These overlap heavily —
they share the GHC package db, which is what references all the haddock
outputs.)

Note on attribution: naive set arithmetic over the closure **does not work**
here, because `man-paths` and the fish-completions symlinkJoin reference *every*
package, so everything is reachable from them. Use the counterfactual.

---

## Round 2 outcome (2026-07-31)

Landed in `0b1866f`, `5fec519`, `bc7bd1e`, `8f3005a`, `2fdee2f`. Measured
before → after on `pirackr@work`:

| Metric | Before | After |
|---|---|---|
| Activation closure | 19.4 GiB / 3392 paths | **8.4 GiB / 2436 paths** |
| Eval | 16–17 s | **12.8 s** |
| No-op rebuild | 20.7 s | **15.3 s** |
| Switch touching the package set | 82.0 s (12 drvs) | **~25 s (2 drvs)** |
| Flake input trees | 1207 MiB / 22 paths | **821 MiB / 19 paths** |
| Duplicate-name closure paths | 1.70 GiB | **0.45 GiB** |
| `flake.lock` nodes | 28 | **25** |

**Done**: lever #1 (mandb off), #4 (nixpkgs dedup — except `mac-app-util`, see
below), #5 (toolchains gated), #9 in part (`consult` is now lazy), P1.2 (corfu
loads), and the mechanical P2 cleanups. `AGENTS.md` was corrected rather than
deleted, since T6 showed it is actively maintained.

**Found while doing it — `follows` is not universally safe.** `mac-app-util`
deliberately does *not* follow root nixpkgs: it is Common Lisp via `cl-nix-lite`
and `system-fare-quasiquote_fare-quasiquote-readtable` aborts compilation
against our rev. It pins nixpkgs 2024-11-26 where its Lisp deps build. Cost of
the exception: 2 extra nixpkgs checkouts + a duplicate `sbcl` (~106 MiB ×2).
Retry after a nixpkgs bump. Documented inline in `flake.nix`.

**Still open**: P0 (rotate the four credentials — nothing else here matters as
much), #3 (`rq-cli` → flake input, which also unblocks CI), #6 (substituters),
#7 (drop `dap-mode`), #8 (texlive/azure-cli/mermaid-cli/awscli2 as devShell
members — note `texlive` is what drags in the 341 MiB `zulu-ca-jdk`, via
`texplate`), kitty/tmux not enabled on work, `portalPackage = null` on home,
the `common.nix` → `base.nix` restructure, and T7 (`nix flake update`).

---

## Part 1 — What can be improved

### P0 — Secrets are readable by every local user *(fix first)*

`users/work.nix:10-18` puts four live credentials in `home.sessionVariables`:
`QUIP_TOKEN`, `SPLUNK_TOKEN` (JWT, `exp` ≈ 2027), `GRAFANA_PASSWORD`,
`TOKENS_GALORE_API_KEY`. Home Manager renders those into a **world-readable
store path**:

```
-r--r--r-- root wheel  …-hm-session-vars.sh/etc/profile.d/hm-session-vars.sh
```

Transcrypt protects them *in git*, not at runtime. They are also plaintext in the
working tree, retained in all 35 past generations until GC, and exported into
every child process — including the unpinned `npx`-fetched agents in
`modules/fish.nix:16-23`.

**Rotate all four.** Then pick a pattern that never puts a secret value in a Nix
string: `modules/scripts/splunk-query:28` already reads `~/.splunk-query-cli/.env`
(mode 0600) — extend that idea; or adopt sops-nix/agenix so modules reference a
*path* decrypted at activation; or read from macOS Keychain in fish.

Also: `git-crypt-key` lives in the repo root (gitignored, so untracked) — key and
ciphertext travel together on any `cp -a`/rsync of the directory. And
`.gitattributes:12` covers `users/skills/**`, which does not exist on this branch.

### P1 — Live functional bugs

1. ~~**Six `use-package :mode` declarations are silently dropped.**~~
   **RESOLVED by `8b7a3f7`** — retained here because it explains why the
   extraction had to fix them, and it is the kind of bug the DSL made invisible.
   Verified after the fix: all six extensions now resolve
   (`a.nix → nix-mode`, `a.tf → terraform-mode`, `a.hcl → hcl-mode`,
   `a.scala`/`a.sbt`/`a.sc → scala-ts-mode`), and the two stacked `:mode`
   keywords on `scala-ts-mode` merge correctly rather than one shadowing the
   other. Original diagnosis follows.

   *Independently
   verified.* `emacs-init.nix:234` interpolates the value raw, so the value must
   already contain elisp quotes. These omit them — `languages/nix.nix:11`,
   `python.nix:10`, `scala.nix:19-23`, `scala.nix:45`, `terraform.nix:11`,
   `terraform.nix:19` — and generate `:mode \.nix\'` instead of
   `:mode ("\\.nix\\'" . nix-mode)`. The reader parses that as one escaped symbol
   and use-package aborts the whole form at build time, with no runtime warning:

   ```
   Error (use-package): Failed to parse package nix-mode: Wrong type argument: sequencep, \.nix\'
   a.nix -> nil    a.tf -> nil    a.hcl -> nil    a.scala -> nil
   ```

   Consequence: `.nix`, `.tf`, `.tfvars`, `.hcl`, `.scala`, `.sbt`, `.sc` open in
   `fundamental-mode` with no LSP, no formatter, no indent settings. `nix-mode`,
   `terraform-mode`, `hcl-mode`, `scala-ts-mode` are built and never wired up.
   The go/haskell/yaml entries use the correct cons form and work.

   **This blocks T6**: extracting the current generated `init.el` would bake in
   the `nil` expansions and lose those six declarations permanently. Fix first.

2. **Corfu never loads**, so there is no in-buffer completion.
   `completion.nix:112-165` has `defer = true` and the only trigger is
   `:bind (:map corfu-map …)` — a keymap that doesn't exist until corfu loads.
   `(global-corfu-mode 1)` sits in `:config`, which runs only *after* load.
   Verified on the live build: `global-corfu-mode active: nil`. `cape` and
   `kind-icon` are `:after corfu`, so three packages are built and never loaded.
   Fix: move `global-corfu-mode` to `:init`.

3. **kitty and tmux are never enabled on `pirackr@work`.** `programs.kitty.enable
   == false` by eval; `~/.config/kitty/` has no `kitty.conf`. So
   `users/work.nix:41-44`'s `mkForce` font override is inert and the work
   machine's kitty is unconfigured. Same for tmux (imported, never enabled, not
   on PATH). Add `kitty.enable = true; tmux.enable = true;` to work's `modules`
   block, or stop importing them on darwin.

4. **`kind` is installed twice on work** — `modules/k8s.nix:10` and
   `users/work.nix:22`. Introduced by the package-split commit (`b6b9c7c`);
   `kind` was already covered by `modules.k8s.enable`. Remove it from `work.nix`.

5. **`catppuccin` packages installed twice, with mismatched cursor variants.**
   `modules/ui/gtk.nix:9-13` adds `catppuccin-gtk`, `papirus-icon-theme`,
   `catppuccin-cursors` to `home.packages`, and :20-36 adds them again via
   `gtk.{theme,iconTheme,cursorTheme}.package`. Bare `pkgs.catppuccin-cursors`
   resolves to **frappeBlue** while `cursorTheme.package` and `XCURSOR_THEME`
   (gtk.nix:65) use **frappeDark** — the blue set is dead weight. Delete :9-13.

6. **`org-agenda` scan can block on SSH.** `editing.nix:308` runs
   `(my/org-files-up-to-depth org-directory 3)` synchronously in org's `:config`.
   `pirackr@home`'s `orgDirectory` defaults to `/ssh:org.pirackr.xyz:/data/org/`
   (`default.nix:20`) → a blocking tramp round-trip per directory level on first
   org file open. Guard it to local paths or defer to `org-agenda-mode-hook`.

7. **`workspace` script portability + a generated-file bug.**
   `modules/scripts/default.nix:13` declares `runtimeInputs = [ stow git
   coreutils ]`, but the script uses `find` (9 sites) and `grep` (3 sites), which
   are in neither — and `writeShellApplication` *prepends* to PATH, so those
   resolve to BSD `find`/`grep` on darwin. Add `findutils` and `gnugrep`.
   Separately, `cmd_init` writes an `.envrc` calling `w sync` and usage says
   `Usage: w …`, but the installed binary is `workspace` — every `workspace init`
   produces a broken `.envrc` (and emits `use nix`, not `use flake`).

8. **`wayland.windowManager.hyprland.package = null` still pulls a portal.**
   `modules/hypr.nix:52-54` deliberately lets the system own the compositor, but
   HM's hyprland module gates `xdg.portal.enable` on `portalPackage`, which stays
   non-null. Measured on home: `xdg.portal.enable = true`,
   `extraPortals = [xdg-desktop-portal-hyprland-1.3.11]`, `configPackages = []`
   — so Nix owns a portal built against nixpkgs' hyprland while the compositor is
   the system's 0.56. Set `portalPackage = null` if the system provides xdph.
   **Do not "clean up" `users/home.nix:28`** (`xdg.portal.config.common.default`)
   — it is the only thing suppressing HM's portal warning, precisely because
   `configPackages` is forced empty here. Both profiles currently eval with
   `config.warnings == []`; keep it that way.

### P2 — Dead code and structure

- **`superpowers` is an entirely unused flake input.** Declared
  (`flake.nix:13-16`) and threaded through `extraSpecialArgs` to all three
  profiles (:45, :61, :78), but no module takes it as an argument. Same for
  `nixpkgs` in `extraSpecialArgs`. Only `dms` is actually consumed
  (`modules/hypr.nix:1`). Drop both — one fewer input to fetch and lock.
- ~~**~440 of `emacs-init.nix`'s 560 lines are dead.**~~ **RESOLVED by `8b7a3f7`**
  — the file is deleted. Kept as the rationale for why retiring it was low-risk.
  It was a vendored fork of an
  upstream HM module. Only `bind`, `bindLocal`, `command`, `config`, `init`,
  `custom`, `hook`, `mode`, `after`, `defer`, `package`, `enable` are ever used.
  Unused: `defines`, `demand`, `diminish`, `chords`, `functions`, `bindKeyMap`,
  `extraConfig`, per-package `earlyInit`, `extraPackages`, `recommendedGcSettings`
  (→ 33-line `gcSettings` dead), `startupTimer`, `usePackageVerbose`,
  `usePackageStr`. This substantially **de-risks T6**: the surface actually in use
  is small, and retiring the DSL removes the hand-escaping footgun that caused
  P1.1.
- **`modules.ui.enable` has never fired.** `ui/default.nix:14-19` fans out via
  `mkDefault`, but work sets it `false` and home bypasses it by setting the leaves
  directly. After T1b, `ui/` holds only `gtk.nix` + `rofi.nix` — both
  Hyprland-adjacent, while `hypr.nix` sits outside `ui/`. Consolidate to
  `modules/desktop/{default,gtk,rofi,hypr}.nix` behind one working
  `modules.desktop.enable`; that also collapses the three hand-synced flags at
  `users/home.nix:47-53`.
- **`git.nix` ships placeholder identity at normal priority**
  (`name = "username"`, `email = "user@mail.com"`, :15-17), which is why both
  users need `mkForce`. Use `mkDefault` or drop the placeholders → four `mkForce`s
  disappear.
- **`common.nix` isn't common**: it unconditionally imports three Linux-only
  modules (`fcitx.nix`, `ui`, `hypr.nix`). Safe today (all `mkIf`-gated, and HM's
  own `assertPlatform` would catch a mistake) but it forces `work.nix:68-70` to
  restate three `false`s that are already the default. Prefer
  `++ lib.optionals pkgs.stdenv.isLinux [ … ]`.
- **`dev@container` imports nothing from `modules/`** — 14 lines, so a dev
  container gets no fish/git/vim/tmux/scripts, and it duplicates
  `home.stateVersion` and `programs.home-manager.enable` from `common.nix` (they
  can silently diverge). Either split `common.nix` into `base.nix`
  (cross-platform programs + stateVersion + direnv) and `workstation.nix` (fonts,
  texlive, podman, nix settings, emacs service) and have the container import
  `base.nix`, or state in a comment that the bare mount-point is intentional.
- **Catppuccin Frappe palette is hand-copied into three files** —
  `tmux.nix:58-77`, `kitty.nix:43-114`, `ui/rofi.nix:37-63`. They currently agree
  by luck. A shared `modules/theme.nix` exposing `config.theme.colors.*` makes a
  palette change one edit.
- **`cargoHash` is pinned to a `src` the module doesn't own.**
  `rq-cli.nix:12` hardcodes the vendor hash while `src` is caller-supplied
  (:28-31) — bumping the rev in `work.nix:65` yields a confusing mismatch. Make
  `cargoHash` an option, or use `cargoLock.lockFile = "${cfg.src}/Cargo.lock"`.
- **Empty `devShell`.** `flake-utils` (`flake.nix:10`) exists only to produce
  `devShells.default` with `buildInputs = [ ]`, and `.envrc` is `use flake` — so
  entering the repo gives you nothing. Populate it (`nixpkgs-fmt`, `nixd`,
  `statix`, `home-manager`). `.envrc` is itself gitignored, so the setup isn't
  shared across machines.
- **Smaller dead bits**: `scripts/default.nix:5` `scriptsPath` (unused, and
  hardcodes the repo location); `common.nix:144` `nix.enable = true` (already the
  default); `common.nix:148` `pure-eval = false` (inert, see round-1 correction);
  `development.nix:105` `EGLOT_BOOTSTRAP_EXEC` (eglot-booster uses
  `executable-find`, not this var); `vterm.nix:5-8` installs `pkgs.cmake` on a
  claim that's false for nixpkgs' prebuilt `vterm-module`; `core.nix:129-147`
  `treesit-auto` configured but `global-treesit-auto-mode` never called;
  `evil.nix:8` hook whose lambda body is a bare variable reference;
  `default.nix:106-148` `hm-command-timer-mode`, per-keystroke instrumentation
  left enabled by default; `.devcontainer/` is an empty directory;
  `common.nix:26` typo "Please rea the comment".
- **Duplicated/contradictory emacs settings**: `gc-cons-threshold` set three
  times (100MB → 50MB → 16MB), `backup-directory-alist` twice (conflicting),
  `tab-always-indent`/`vertico-cycle`/`savehist-mode` twice each,
  `(setq evil-want-C-i-jump nil)` in *org's* `:config` where it can never take
  effect, `tramp` force-loaded at startup by a `with-eval-after-load` wrapper
  placed inside its own `:config`.
- **No tests, no CI.** `AGENTS.md` documents a `tests/run-all-tests.sh` and five
  per-module scripts that don't exist. Note the work profile **cannot** be
  CI-checked until the `rq-cli` fetch below is fixed (eval needs SSH to a private
  repo). `modules/scripts/workspace` already has a `--source-only` mode built for
  testing — a bats/shellcheck suite there would pay for itself given P1.7.
- **Delete `AGENTS.md`.** Beyond `tests/`, it describes `secrets/` + sops,
  `modules/agents/`, `quip2markdown`, the `dontCheck` map, nixGL, a straight.el
  bootstrap in `prelude.el` (there is none), and `company`/`fzf`/`which-key` in
  `completion.nix`/`core.nix` (none present). `CLAUDE.md` already supersedes it;
  keeping it is a trap. `docs/superpowers/specs/…-agent-feature-import-design.md`
  likewise describes `modules/agents/default.nix`, which exists only in the
  `.worktrees/agent-feature-import` branch. `users/home.nix:52`'s comment points
  at `dotfiles/hypr/`, which no longer exists.

---

## Part 2 — How to make each switch faster

Ranked by measured wall-clock saved per switch.

### 1. Turn off the mandb cache — **−56.7 s per package-touching switch** *(biggest single win, one line)*

`programs.man.generateCaches` evaluates to `true`, and it is **not set in this
repo**: Home Manager's own fish module does it —
`modules/programs/fish.nix:683`, `programs.man.generateCaches = lib.mkDefault
true`, commented *"Support completion for `man` by building a cache for
`apropos`"*. HM's own default is `false`. So `modules.fish.enable = true`
(`users/work.nix:58`) is what silently turns this on.

Measured end-to-end A/B, "add one package":

| | wall clock | derivations rebuilt |
|---|---|---|
| man caches **on** | **82.0 s** | 12 |
| man caches **off** | **25.3 s** | **2** |

`mandb` runs over **1879 man pages**, single-threaded, at **0–10% CPU on a
12-core box** — three forced rebuilds measured 50.7 s / 48.2 s / 33.1 s. It
depends on `home.packages`, so it rebuilds on *any* package-set change,
including every emacs config edit (that changes `emacs-with-packages` →
`home.path`). Turning it off also removes `man-paths` and `hm_.manpath`, and
every remaining derivation is bit-identical.

```nix
programs.man.generateCaches = false;   # overrides HM fish's mkDefault
```

Cost: `apropos` / `man -k` and fish's `man` completion stop working.

### 2. ~~Get emacs config edits off the critical path~~ — **DONE by `8b7a3f7` (T6)**

`init.el` is now an out-of-store symlink into `dotfiles/emacs/`, so editing it
rebuilds **nothing**. The analysis below is kept as the record of what the DSL
cost, and because one part still matters: with `hm-init` gone, the remaining
per-emacs-edit cost is whatever still changes `programs.emacs.extraPackages`
(i.e. adding a *package*, not editing config) — and that still triggers
`home.path` → `man-cache` (#1) and the daemon restart (#10).

<details>
<summary>Original measurement (pre-T6)</summary>

**~34 s per emacs edit**

Measured: no-op rebuild **19.0 s**, rebuild after changing one emacs option
**53.1 s**. The delta is the `hm-init` `trivialBuild` plus the man-cache rebuild
it triggers. Inside `hm-init` (~28 s of local CPU):

| Step | Time |
|---|---|
| `batch-byte-compile` (init 35 KB + **quickstart 483 KB**) | 10.9 s |
| `batch-native-compile`, cold eln cache | 15.5 s |
| `package-quickstart-refresh` | 1.1 s |
| cosmetic `indent-region` (`emacs-init.nix:527-531`) | 0.3 s |

It is also `preferLocalBuild = true; allowSubstitutes = false`
(`emacs-init.nix:512-513`, `524-525`) — always local, never substituted, never
offloaded to a remote builder.

The 483 KB `hm-package-quickstart.el` is ~93% of the compiled bytes and depends
only on the **package list**, yet it is regenerated and recompiled when a comment
in `languages/yaml.nix` changes. Two options:

- **Cheap:** split quickstart into its own `trivialBuild` keyed on
  `packageRequires` alone → a config-text edit drops from ~28 s to ~4 s, and
  quickstart becomes cacheable across config iterations. Orthogonal to T6.
- **Proper (T6):** move `init.el` to `mkOutOfStoreSymlink` under `dotfiles/emacs/`
  → a config edit becomes **zero derivations**. T6's stated worry about losing
  `package-quickstart` (`tasks.md:115`) is avoidable: nixpkgs' `site-start.el`
  adds each elpa dir to `package-directory-list`, which is exactly how
  `package-quickstart-refresh` finds all 100 packages under `emacs -Q` at build
  time. Either accept plain `package-activate-all`, or keep the standalone
  quickstart derivation and `(load "hm-package-quickstart")`.

**Fix P1.1 before extracting init.el.** ← this was done.

</details>

One open question the extraction leaves behind: `package-quickstart` is gone with
the DSL, so startup now activates ~100 packages the ordinary way. Worth checking
the `[perf]` timer against the pre-T6 **2.49 s** baseline before assuming it was
free.

### 3. Shrink evaluation — currently **~16 s of every 20.7 s no-op switch**

Eval is the dominant cost — a zero-change switch is 20.7 s, of which the actual
`nix build` is **1.49 s**. Where the 16 s goes, measured per attribute:

| attribute | time |
|---|---|
| `config.home.username` | 0.93 s |
| `config.home.packages` (length only, unforced) | 1.03 s |
| **`config.home.path.drvPath`** | **13.05 s** |
| `config.home-files.drvPath` | 13.59 s |

So it is almost entirely **instantiating the 66 packages into 10,982 `.drv`
files**, not the module system. `NIX_SHOW_STATS`: 8.29 s cpuTime, 16.9 M thunks,
9.58 M function calls, 2.0 GiB heap. Eval sits at only 50–60% CPU because the
rest is the daemon writing `.drv`s. Sub-costs isolated: texlive 1.79 s, emacs
`finalPackage` 2.38 s, the `rq-cli` ssh fetch 1.36 s.

Consequences for what actually helps:

- **The eval cache is genuinely irrelevant here — don't chase it.** Measured with
  `--option eval-cache false`: 15.20 s, i.e. no difference.
  `homeConfigurations.<x>.activationPackage` is not a cached flake output, so
  there is nothing to cache. (An earlier draft of this note blamed the dirty git
  tree and claimed committing would speed up eval — **that was wrong**.)
  `--offline` saves only ~1.5 s.
- **The only real lever on eval is fewer/smaller packages.** Dropping
  `haskell.nix` takes eval from 16 s to **13.2 s**. This is why #5 and #8 below
  matter for iteration speed and not just disk.
- **`builtins.fetchGit` runs git during eval.** `users/work.nix:63-66` fetches
  the private `rq-cli` repo over SSH. Measured **1.36 s on every eval even when
  cached** (and ~6.9 s when timed as a standalone forced fetch from
  `~/.cache/nix/gitv3`); a cold cache is a full non-shallow clone. It is lazy, so
  `pirackr@home` is unaffected. It also (a) requires an SSH agent at eval time,
  which is what makes the work profile unevaluable in CI/containers, (b) is
  invisible to `flake.lock` — no `narHash`, no `nix flake update`, rev bumped by
  hand, (c) is added via `addToStore`, so it can **never** come from a binary
  cache, and (d) defeats `--offline`.

  Fix as a flake input (client-side fetch, so your SSH agent still works, and it
  gets locked):

  ```nix
  inputs.rq-cli-src = {
    url = "git+ssh://git@github.com/axon-playground/rq-cli.git?rev=48df09e…";
    flake = false;
  };
  ```

  Better still: have `rq-cli` expose `packages.default` in its own flake and
  consume that — deletes `modules/rq-cli.nix`'s `buildRustPackage` + `cargoHash`
  and lets upstream cache binaries. **Do not** switch to
  `pkgs.fetchgit`/`fetchFromGitHub`: that becomes a fixed-output derivation built
  by the daemon as `nixbld`, which has no SSH agent or deploy key.

### 4. Collapse the duplicate nixpkgs — **~900 MiB of fetch, plus closure dedup**

`flake.lock` has 28 nodes including `nixpkgs`, `nixpkgs_2` … `nixpkgs_7` plus
`nixpkgs-lib`. Only `home-manager` uses `follows` (`flake.nix:8`). Measured: the
flake's input source trees total **1207 MiB**, of which **six nixpkgs checkouts
of 181–199 MiB each ≈ 1.09 GiB** are redundant.

This is visible in the closure too — packages built twice against different
stdenvs: `llvm-21.1.8-lib` ×2 (760 MiB), `apple-sdk-14.4` ×2 (692 MiB),
`clang-21.1.8-lib` ×2 (577 MiB), `texlive-combined-medium` ×2, `doctest` ×2,
`ormolu-bin` ×2 — **1.70 GiB in duplicate-name paths** total.

```nix
inputs.mac-app-util.inputs.nixpkgs.follows = "nixpkgs";
inputs.peon-ping.inputs.nixpkgs.follows    = "nixpkgs";
inputs.dms.inputs.nixpkgs.follows          = "nixpkgs";
```

Trade-off: `dms`'s prebuilt binaries in its own cachix stop matching. Add their
substituter (see #6) or accept the build. `mac-app-util` also drags in
`treefmt-nix`, `cl-nix-lite`, `flake-compat`, `flake-utils`, `systems`.

### 5. Stop installing 9.2 GiB of Haskell toolchain unconditionally — 47% of the closure

**Now at `modules/emacs/default.nix:100-118`** (post-T6): the `haskell-tools`
`buildEnv` (`ghc ormolu hoogle cabal-install haskell-language-server`) plus
`pkgs.metals`, `pkgs.sbt` and `pkgs.cmake` sit in one `home.packages` list. T6
moved these inside `mkIf config.modules.emacs.enable` (`default.nix:30`), which
fixes the missing-guard defect — but emacs *is* enabled on the macOS work
profile, so the 9.2 GiB still ships. It needs its own sub-option
(`modules.emacs.haskell.enable`, `modules.emacs.scala.enable`), not just the
emacs gate.

<details>
<summary>Pre-T6 form</summary>

`modules/emacs/haskell.nix:4` had **no `mkIf` guard** at all — `config = {
home.packages = [ (buildEnv { … }) ]; }` applied whenever
`modules/emacs/default.nix` was imported.

</details>

Measured by counterfactual: **9.2 GiB / 868 paths, 47% of the closure**;
disabling it takes the closure to **10.2 GiB / 2524 paths** and eval from 16 s to
**13.2 s**. It is also what you re-download on any `nix flake update`, and it
inflates `man-paths`.

The `-doc` outputs are unavoidable *given* these tools: `nix why-depends` shows
ghc's own wrapper hardcodes `docdir=…-ghc-9.10.3-doc`, and `hoogle` exists
precisely to consume haddock output (220 of its 497 paths are `-doc`).

Make it an option (`modules.emacs.haskell.enable`, default `false`) and enable it
only where Haskell is actually used. Dropping just `hoogle` + `ormolu` would
recover most of it if `ghc` itself is needed. Same treatment for the Scala stack
if it isn't in use (`zulu-ca-jdk` 341 MiB + `sbt` 162 MiB).

Related: `common.nix:155-158` still enables `services.emacs` outside the
`modules.emacs.enable` gate (latent — all profiles enable emacs). The companion
`evil.nix:4` missing-`mkIf` defect is gone with T6's single `mkIf`.

### 6. Add the substituters you're missing

`nix config show` reports `substituters = https://cache.nixos.org/` only. Nothing
for nix-community or hyprland/dms. On the Linux box that means dms-adjacent
packages build from source.

Caveat: user-level `nix.settings` is **ignored for substituters** unless the user
is in `trusted-users`. This is a daemon install (`/etc/nix/nix.conf` has only
`build-users-group = nixbld`), so this has to be set system-wide or the user
added to `trusted-users` — outside home-manager's reach either way.

### 7. Drop `dap-mode` — second LSP client in an eglot-only config

`development.nix:83-99` transitively pulls `lsp-mode`, `lsp-treemacs`,
`lsp-docker`, `bui`, `posframe`, `ht`, `f`, `s`, `dash` (verified via
`nix-store -q --references`). Nothing else in the config uses lsp-mode; eglot is
the client everywhere. Also `dap-auto-configure-mode` (:97) is a minor mode —
`setq`-ing the variable neither enables it nor survives load.

### 8. Reconsider four very large profile members

Measured closures on aarch64-darwin: `texlive-combined-medium` **3.2 GiB**
(`common.nix:65` — so the Linux box pays too), `azure-cli` **2.4 GiB**,
`mermaid-cli` **1.7 GiB** (bundles Chromium via puppeteer), `awscli2`
**1.5 GiB**. All four exist for occasional use and are good `nix shell` / devShell
candidates rather than permanent profile members. Also `podman`
(`common.nix:67`) on darwin installs only the client — without
`podman-machine`/`qemu` it isn't usable standalone, so it likely wants
`lib.optionals pkgs.stdenv.isLinux`.

### 9. Defer the eagerly-loaded emacs packages — 2.49 s startup, 204 features

Not switch time, but it is the cost you pay every `emacsclient` cold start.
Loaded on every startup with no `:defer`/`:hook`/`:mode`/`:commands` trigger:
`haskell-mode` (11 submodules, and zero config — `haskell-ts-mode` handles `.hs`),
`consult-hoogle` (the *only* reason all of `consult` is eager despite
`:defer t`), `tramp` + `tramp-sh`, `vterm` (loads the native module),
`exec-path-from-shell` (spawns a login shell synchronously), plus `evil` with 26
`evil-collection-*` submodules.

### 10. Activation itself is *not* the problem — measured, so don't optimise it

The 526-line `activate` script was profiled step by step. The usual suspects are
all cheap here, which is worth recording so nobody spends time on them:

| step | measured |
|---|---|
| `installPackages` (`nix profile remove` + `install`) | **0.08–0.10 s** — a non-issue despite the 17 GiB closure |
| `checkLinkTargets` (95 files) | < 0.3 s |
| `linkGeneration` (`cleanOldGen` + `linkNewGen`, 95 links) | < 1 s |
| `onFilesChange` → `rsync` 168 MB / 240 fonts to `~/Library/Fonts` | 0.51 s |
| `trampolineApps` (`mac-app-util sync-trampolines`, codesigns) | 1.17 s — 1 app today, would scale badly |
| `setupLaunchAgents` | 1–2 s, **and it restarts the Emacs daemon** |

`home-manager-files` is 95 symlinks (134 entries), `home-manager-path/bin` is 514.
There is **no fontconfig cache rebuild** at activation on darwin — only the
`.conf` file plus the rsync.

Two things do stand out:

- **`setupLaunchAgents` kills and restarts your Emacs daemon** (`launchctl
  bootout` → hardcoded `sleep 1` → `bootstrap`) whenever the emacs store path
  changes — i.e. on every emacs config edit. That, not the build, is the
  disruption you feel when iterating on emacs config. Another argument for T6:
  moving `init.el` out of the store means the emacs derivation stops changing.
- **Dotfile-only changes already cost 20.4 s vs 20.7 s for no change at all** —
  i.e. the T4/T5 "direct edit" work buys nothing on *build* time; its value is
  purely skipping the switch entirely. Worth knowing before investing more there.

### 11. Housekeeping

- **HM's fish module builds one completions derivation per package** — 66 of them,
  0.4–1.2 s each, joined by a symlinkJoin. They're cached individually, but a
  nixpkgs bump rebuilds all of them: ~5–10 s at `max-jobs=12`. Scales with package
  count, so #8 helps here too.
- **35 HM generations** back to 2026-04-14, each pinning its closure;
  `/nix/store` is **59 GB / 59,498 paths**. `home-manager expire-generations
  '-30 days'` + `nix store gc` is the cheap disk win.
- **`RUSTC_WRAPPER=sccache` (`common.nix:113`) does nothing for `rq-cli`.** Nix
  builds don't inherit the user environment, so sccache never accelerates the one
  Rust package this repo builds; it only helps ad-hoc `cargo` in shells.
- **`nix.package` pins nix 2.31.4 while the running nix is 2.25.3.** Measured:
  `nix-2.31.4` is a runtime reference of the generation via the activation
  script's PATH (`nix why-depends`), so it can't be dropped without
  `nix.enable = false` — and the generated `nix.conf` *is* load-bearing
  (`/etc/nix/nix.conf` lacks `nix-command flakes`). `nix.checkConfig = false`
  avoids running a *different, newer* nix as the validator, though **measured: it
  does not change the closure** (`nix store diff-closures` empty). Separately,
  `nix-2.31.4-dev` is pulled in by `pkgs.nix-prefetch-github`
  (`common.nix:32`) via `propagated-build-inputs` — dropping that package removes
  it. Upgrading the actual daemon nix (outside HM) is the real eval-speed lever:
  2.25.3 predates several flake-eval improvements. *(Speedup unmeasured.)*
- `nixpkgs-fmt` is installed (`common.nix:33`) but clearly not run —
  `scripts/default.nix:11` has column-0 indentation, `ui/default.nix:21` has no
  trailing newline.
- **`flake.lock` is ~3.5 months stale**: root nixpkgs 2026-04-11, home-manager
  2026-04-14, mac-app-util **2025-12-27** (7 months), flake-utils 2024-11-13.
  `dms` alone is fresh (2026-07-30) and drags a *newer* nixpkgs (2026-07-05) than
  root's — another reason to add `follows` (#4) before T7's `nix flake update`.
- `flake.nix` repeats the `import nixpkgs { … }` block three times; a
  `mkHome = { system, modules, extraArgs }: …` helper would collapse it.
  `flake.nix:34` also hardcodes `peon-ping.packages.aarch64-darwin.default`
  inside an overlay where `final.stdenv.hostPlatform.system` is available.
- `hypr.nix:27` round-trips the 741-line `dotfiles/dms/settings.json` through
  `fromJSON`/`toJSON`, losing key order and formatting on every switch — and
  `tasks.md` T1 notes DMS rewrites that file live. `types.attrs` (:26) also
  merges shallowly, so overriding one nested key means restating its subtree.
  Prefer `(pkgs.formats.json {}).type`, or `mkOutOfStoreSymlink` for a
  tool-owned file.

---

## Suggested order

Updated for the post-`8b7a3f7` (T6-landed) state.

1. **Rotate the four credentials**; move them out of `home.sessionVariables` (P0).
   Nothing else in this list matters as much.
2. **`programs.man.generateCaches = false`** — one line, −56.7 s on every
   package-touching switch (#1).
3. **Fix corfu** in `dotfiles/emacs/init.el` — move `global-corfu-mode` out of
   `:config`. Three packages are built and never loaded (P1.2). Verified still
   broken after T6.
4. **`modules.rq-cli.src` → flake input** — removes 1.36 s from every work eval,
   gets a locked `narHash`, and is what unblocks CI (#3).
5. **One-liners**: duplicate `kind` (`users/work.nix`, already in `k8s.nix:10`),
   duplicate GTK packages + wrong cursor variant, `pure-eval`, `nix.enable`,
   `scriptsPath`, `EGLOT_BOOTSTRAP_EXEC`, `pkgs.cmake`, the redundant `false`
   flags, and the four `mkForce`s (via `git.nix` defaults).
6. **`inputs.{dms,peon-ping,mac-app-util}.inputs.nixpkgs.follows`**; drop the
   unused `superpowers` input and `nixpkgs` from `extraSpecialArgs` (#4).
7. **Split the toolchains out of `modules.emacs.enable`** —
   `modules.emacs.haskell.enable` / `.scala.enable`, default `false`. Biggest
   closure and eval win available: −9.2 GiB, −2.8 s eval (#5).
8. **Enable `kitty`/`tmux` on work** (currently imported but never enabled, so
   the work kitty is unconfigured); `portalPackage = null` on home, and **keep**
   `users/home.nix:28`.
9. **Restructure**: `common.nix` → `base.nix` + platform-gated imports; wire
   `dev@container` to `base.nix`; fold `ui/` into `desktop/`; extract
   `theme.nix` for the thrice-copied palette.
10. **Docs/hygiene**: delete `AGENTS.md` (T6 already trimmed it, but it still
    describes `tests/`, `secrets/`, `modules/agents/`) and the empty
    `.devcontainer/`; fix the stale `dotfiles/hypr/` comment at
    `users/home.nix:52`; `home-manager expire-generations`. Then T7
    (`nix flake update`) — after step 6, so it doesn't pull 6 nixpkgs trees.

Deferred / no longer needed: lever #2 (done by T6), the `:mode` fix (done by
T6). Re-measure the emacs-edit switch cost and emacs startup time against the
pre-T6 2.49 s baseline before deciding whether losing `package-quickstart` cost
anything.

## Measurement methodology

- Eval: `time nix eval .#homeConfigurations."<p>".activationPackage.drvPath --raw`.
  Note `nix eval -f file.nix` bypasses the flake eval cache — don't compare the two.
- Closure: `nix path-info -rS --json <out>`, summed per path (`narSize` = self
  size; `-S` alone is *closure* size and double-counts shared deps).
- Per-derivation timing: `nix build --rebuild <drv>^out --no-link` forces a
  rebuild of an already-built path.
- A/B variants without editing the repo: re-call
  `home-manager.lib.homeManagerConfiguration` from a scratch file with one extra
  module, then `nix store diff-closures`. Verify the baseline `drvPath` matches
  the real flake's before trusting any comparison — **an early version of this
  audit compared against a stale `./result` symlink and wrongly attributed a
  3.7 GiB texlive difference to `nix.checkConfig`.**
- Attribution: `nix why-depends --precise <out> <path>` to find *why* something
  is in the closure before assuming which module to blame.
- **Closure attribution must use a config counterfactual**, not set arithmetic:
  `man-paths` and the fish-completions symlinkJoin reference every package, so
  everything is reachable from them. Disable the module, rebuild, diff the totals.
- Eval breakdown: time individual attributes (`config.home.path.drvPath` vs
  `config.home.username`) to separate module-system cost from package
  instantiation. `NIX_SHOW_STATS=1` for thunk/allocation counts.
- **Don't assume the eval cache matters** — verify with
  `--option eval-cache false`. Here it made no difference, because
  `homeConfigurations.<x>.activationPackage` isn't a cached flake output. A
  draft of this note wrongly blamed the dirty git tree for that.
- Per-step activation cost: read `<generation>/activate` and time each step
  against a temp target. Do **not** run `home-manager switch` to measure — it
  mutates the live environment.
