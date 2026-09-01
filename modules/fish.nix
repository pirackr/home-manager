{ config, pkgs, lib, ... }:

{
  options.modules.fish = {
    enable = lib.mkEnableOption "Fish shell configuration";
  };

  config = lib.mkIf config.modules.fish.enable {
    home.packages = with pkgs; [
      grc
    ];

    # Home Manager's fish module sets `programs.man.generateCaches = mkDefault
    # true' to support `apropos' completion. That runs mandb over every man page
    # in the profile (~1900 of them), single-threaded, on every switch that
    # touches the package set: measured 33-51s, i.e. ~70% of such a switch
    # (82.0s with it on vs 25.3s off). Not worth it -- we don't use `apropos'.
    # Plain `false' overrides the mkDefault; no mkForce needed.
    programs.man.generateCaches = false;

    # Fish does not source /etc/profile.d automatically. Load Nix from an
    # early conf.d file so the profile is available before plugin-*.fish runs,
    # including in non-interactive SSH/SFTP sessions.
    xdg.configFile."fish/conf.d/00-nix-profile.fish".text = ''
      if test -n "$HOME"; and not set -q __ETC_PROFILE_NIX_SOURCED; and test -f /etc/profile.d/nix-daemon.fish
        source /etc/profile.d/nix-daemon.fish
      end
    '';

    # The `tmuxify` launcher lives in a directly testable Fish file so it can
    # be unit-tested (see tests/tmuxify.fish) instead of living embedded in this
    # Nix module. Home Manager's fish module can only install functions whose
    # body is inlined, so install the .fish file directly into fish/functions.
    xdg.configFile."fish/functions/tmuxify.fish".source = ../modules/fish/tmuxify.fish;

    programs.fish = {
      enable = true;
      shellAliases = {
        gemini = "npx https://github.com/google-gemini/gemini-cli";
        ccusage = "npx ccusage";
        claude = "npx @anthropic-ai/claude-code";
        codex = "npx  @openai/codex";
        opencode = "npx  opencode-ai@latest";
        openspec = "npx @fission-ai/openspec";
        devcontainer = "npx @devcontainers/cli";
        e = "emacsclient -nw";
      };
      functions = {
        pi = "npx @earendil-works/pi-coding-agent $argv";
      };
      interactiveShellInit = ''
        set fish_greeting # Disable greeting

        # Why don't it do this itself?
        if test -f /etc/profile.d/nix-daemon.fish
          source /etc/profile.d/nix-daemon.fish
        end
      '' + lib.optionalString pkgs.stdenv.isDarwin ''
        # Ensure homebrew bin comes first for FIDO2-enabled SSH on macOS
        fish_add_path --prepend /opt/homebrew/bin
      '';

      plugins = [
        { name = "grc"; src = pkgs.fishPlugins.grc.src; }
        { name = "plugin-git"; src = pkgs.fishPlugins.plugin-git.src; }
        {
          name = "foreign-env";
          src = pkgs.fetchFromGitHub {
            owner = "oh-my-fish";
            repo = "plugin-foreign-env";
            rev = "7f0cf099ae1e1e4ab38f46350ed6757d54471de7";
            hash = "sha256-4+k5rSoxkTtYFh/lEjhRkVYa2S4KEzJ/IJbyJl+rJjQ=";
          };
        }
        {
          name = "theme-l";
          src = pkgs.fetchFromGitHub {
            owner = "oh-my-fish";
            repo = "theme-l";
            rev = "4aadb2649fd3420e6515016f869eb79455807aaa";
            hash = "sha256-cuCZjISIsAahZ3lDFnjCcawrEOdsFXgI8+slzv2LyGc=";
          };
        }
      ];
    };
  };
}
