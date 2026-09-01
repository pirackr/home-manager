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
    if not type -q tmux
        echo "tmuxify: tmux is not available on PATH" >&2
        return 1
    end

    # Classify the invocation. Only an exact first argument of `pi` selects the
    # Pi convention; everything else stays generic so tmuxify stays non-Pi.
    set -l prefix tmuxify
    if test $argv[1] = pi
        set prefix pi
    end

    # Keep the requested command in a separate login Fish so shell-terminating
    # builtins such as `exit` and `exec` cannot bypass the lifecycle owner. The
    # outer Fish owns an EXIT trap that tears down the whole tmux session while
    # preserving the requested command's status. A missing session is already
    # clean, so cleanup output/status is intentionally ignored.
    set -l command_script '$argv'
    set -l lifecycle_script (string join '; ' \
        'set -l command_script $argv[1]' \
        'set -g __tmuxify_cleanup_session $argv[2]' \
        'trap "tmux kill-session -t $__tmuxify_cleanup_session >/dev/null 2>&1" EXIT' \
        'fish -l -c "$command_script" $argv[3..-1]' \
        'exit $status')

    set -l session_id ""
    set -l session_name ""
    while true
        set session_id (printf '%04x' (random))
        set session_name "$prefix-$session_id"

        # Pass every wrapper token separately, then escape only for the tmux
        # shell-command boundary. Raw user argv is never flattened into eval.
        set -l wrapper_argv fish -c "$lifecycle_script" "$command_script" "$session_name" $argv
        if test $prefix = pi
            # `grc` installs an `env` function that pipes its child through a
            # formatter, so Pi no longer sees a TTY. Bypass it to preserve
            # Pi's interactive TUI in the new pane.
            set wrapper_argv command env "PI_SESSION_ID=$session_id" $wrapper_argv
        end
        set -l escaped_wrapper
        for _arg in $wrapper_argv
            set escaped_wrapper $escaped_wrapper (string escape -- "$_arg")
        end
        set -l wrapper (string join ' ' -- $escaped_wrapper)

        # Use tmux new-session itself as the atomic collision check. Retry only
        # on a duplicate-session error; report any other creation failure now.
        set -l err
        set err (tmux new-session -d -s "$session_name" -n main "$wrapper" 2>&1)
        if test $status -eq 0
            break
        end
        if not string match -qr "duplicate" -- "$err"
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
