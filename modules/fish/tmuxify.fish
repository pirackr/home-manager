# tmuxify — run a command inside a fresh, session-scoped tmux session.
#
# `tmuxify` is a generic temporary-session launcher. It wraps any command in a
# brand-new tmux session so the command gets a self-contained pane and, unlike
# the old behaviour, leaves no interactive shell behind: the session is
# destroyed as soon as the wrapped command exits.
#
# `tmuxify pi ...` is the single Pi-specific form. It runs `pi` in a `pi-<id>`
# session whose initial window is `main` and whose child environment carries
# `PI_SESSION_ID=<id>` so the subagent extension can adopt the session. Every
# other first argument stays generic and uses a `tmuxify-<id>` session.
#
# See modules/fish.nix for how this file is installed.

# No-op when invoked with no command, e.g. a bare `tmuxify`.
function tmuxify
    if test (count $argv) -lt 1
        return 0
    end

    # Classify the invocation. Only an exact first argument of `pi` selects the
    # Pi convention; everything else stays generic so tmuxify stays non-Pi.
    set -l prefix tmuxify
    if test $argv[1] = pi
        set prefix pi
    end

    # Escape each argument with Fish before joining the wrapper command. The
    # escaped tokens round-trip through the child shell byte-for-byte, so
    # whitespace, quotes, semicolons, dollar signs, and globs arrive intact.
    set -l invocations
    for _arg in $argv
        set invocations $invocations (string escape $_arg)
    end
    set invocations (string join ' ' $invocations)

    # Inner command the child shell runs: run argv (function-aware) when
    # present, then tear down the session idempotently. Kept free of single
    # quotes because it is single-quoted when embedded in the wrapper.
    set -l script "if test (count \$argv) -ge 1; \$argv; end; tmux kill-session -t"

    set -l session_id ""
    set -l session_name ""
    while true
        set session_id (printf '%04x' (random))
        set session_name "$prefix-$session_id"
        if test $prefix = pi
            set wrapper "env PI_SESSION_ID=$session_id fish -l -c '$script $session_name' $invocations"
        else
            set wrapper "fish -l -c '$script $session_name' $invocations"
        end

        # Use tmux new-session itself as the atomic collision check. Retry only
        # on a duplicate-session error; report any other creation failure now.
        set -l err
        set err (tmux new-session -d -s "$session_name" -n main "$wrapper" 2>&1)
        if test $status -eq 0
            break
        end
        if not string match -r "duplicate" -- "$err"
            echo "tmuxify: could not start tmux session $session_name: $err" >&2
            return 1
        end
    end

    # Route the client, then destroy the session if routing fails so we never
    # leave the new session hidden behind a broken client.
    if test -n "$TMUX"
        tmux switch-client -t "$session_name"
        if test $status -ne 0
            tmux kill-session -t "$session_name"
            return 1
        end
    else
        tmux attach-session -t "$session_name"
        if test $status -ne 0
            tmux kill-session -t "$session_name"
            return 1
        end
    end
end
