#!/usr/bin/env fish
# Regression tests for modules/fish/tmuxify.fish.
#
# Self-contained: builds a fake `tmux` and fake `pi` on PATH, sources the
# function under test, and drives every scenario from the spec. Run with:
#     fish tests/tmuxify.fish
#
# Exit status is non-zero if any assertion fails.

# --- fixtures -------------------------------------------------------------
set -gx bindir (mktemp -d)
cp tests/fake_tmux "$bindir/tmux"
chmod +x "$bindir/tmux"

set -gx fake_pi_home (mktemp -d)
cp tests/fake_pi "$bindir/pi"
chmod +x "$bindir/pi"

set -gx call_log "$bindir/tmux_calls.log"
set -gx ns_count "$bindir/ns_count"
set -gx pi_out "$bindir/pi_args.txt"
set -gx empty_home (mktemp -d)
mkdir -p "$empty_home/.config/fish/functions"
printf '%s\n' \
    'function tmuxify_exec_false' \
    '    exec false' \
    'end' > "$empty_home/.config/fish/functions/tmuxify_exec_false.fish"

# Everything runs with the fake binaries first on PATH.
set -x PATH "$bindir" "$PATH"
set -x TMUX_CALL_LOG "$call_log"
set -x TMUX_NS_COUNT "$ns_count"
set -x FAKE_PI_OUT "$pi_out"

# Load the function under test (overrides any profile-provided tmuxify).
source modules/fish/tmuxify.fish

# --- assertion helpers ----------------------------------------------------
set -g __failures 0
set -g __checks 0
function ok
    set -g __checks (math $__checks+1)
    echo "ok   - $argv[1]"
end
function fail
    set -g __checks (math $__checks+1)
    set -g __failures (math $__failures+1)
    echo "not ok - $argv[1]"
end
function reset
    : > "$call_log"
    echo 0 > "$ns_count"
    rm -f "$pi_out"
    set -e TMUX_FAIL
    set -e TMUX_DUPLICATE
    set -e TMUX_KILL_MISSING
    set -e TMUX
end
# has <pattern> : true if any recorded tmux call matches the regex.
function has
    set -l pat $argv[1]
    for line in (cat "$call_log" 2>/dev/null)
        if string match -rq "$pat" $line
            return 0
        end
    end
    return 1
end
# has_not <pattern> : true if no recorded tmux call matches the regex.
function has_not
    if has "$argv[1]"
        return 1
    end
    return 0
end
# matches <pattern> <lines...> : true if any line matches the regex.
function matches
    set -l pat $argv[1]
    for l in $argv[2..-1]
        if string match -rq "$pat" $l
            return 0
        end
    end
    return 1
end
# wrap : print the wrapper string passed to the most recent new-session call.
function wrap
    set -l lines (string match -r '^new-session.*' < "$call_log")
    if test (count $lines) -eq 0
        return 1
    end
    string replace -r '^.+ -n main ' '' -- "$lines[-1]"
end
# extract the session id advertised inside a wrapper (PI_SESSION_ID=).
function wrapped_id
    set -l wrapped (wrap)
    if test $status -ne 0
        return 1
    end
    set -l hit
    set hit (string match -r 'PI_SESSION_ID=[0-9a-f]{4}' -- "$wrapped")
    if test (count $hit) -eq 0
        return 1
    end
    string replace -r '^PI_SESSION_ID=' '' -- "$hit[1]"
end
# Execute a captured wrapper with an isolated HOME and return its status.
function run_wrapper
    set -l saved_home $HOME
    set -x HOME "$empty_home"
    fish -c "$argv[1]"
    set -l wrapper_status $status
    set -e HOME
    set -x HOME "$saved_home"
    return $wrapper_status
end

# --- 1. no arguments is a no-op ------------------------------------------
reset
tmuxify
if not has 'new-session'
    ok 'no arguments: no tmux call'
else
    fail 'no arguments: expected no tmux call'
end

# --- 2. generic command names the session and window ---------------------
reset
tmuxify echo hello world
if has '^new-session -d -s tmuxify-[0-9a-f]{4} -n main '
    ok 'generic: creates a tmuxify-<id> session with window main'
else
    fail 'generic: expected a tmuxify-<id> session with window main'
end
if has '^attach-session -t tmuxify-[0-9a-f]{4}$'
    ok 'generic: outside tmux routes with attach-session'
else
    fail 'generic: expected attach-session routing'
end

# --- 3. escaping: the preserved wrapper survives a fake-pi execution ------
reset
tmuxify pi 'arg with spaces' "it's quoted" 'a$b;c' 'star*glob'
set -l wrapped (wrap)
if test $status -eq 0
    ok 'escaped: wrapper was captured'
else
    fail 'escaped: could not capture wrapper'
    echo "captured: $wrapped"
end
if has_not 'eval'
    ok 'escaped: wrapper does not use eval'
else
    fail 'escaped: wrapper must not use eval'
end
if not string match -rq ';[[:space:]]*fish[[:space:]]*$' -- "$wrapped"
    ok 'escaped: no trailing interactive fish'
else
    fail 'escaped: wrapper must not end in a bare interactive fish'
end
set -l id (wrapped_id)
if test -n "$id"
    ok 'escaped: wrapper advertises a PI_SESSION_ID'
else
    fail 'escaped: wrapper has no PI_SESSION_ID'
end
if string match -rq '(^|[[:space:]])command[[:space:]]+env[[:space:]]+PI_SESSION_ID=' -- "$wrapped"
    ok 'pi: wrapper bypasses a shell env wrapper'
else
    fail 'pi: wrapper must invoke env via command for TTY safety'
end
if has "^new-session -d -s pi-$id -n main "
    ok 'pi: session name and PI_SESSION_ID use the same id'
else
    fail 'pi: expected a pi-<id> session with window main'
end
# Execute the wrapper in isolation and confirm argument fidelity and cleanup.
: > "$call_log"
run_wrapper "$wrapped"
set -l wrapper_status $status
if test $wrapper_status -eq 0
    ok 'pi: wrapper preserves successful command status'
else
    fail "pi: wrapper returned $wrapper_status after successful command"
end
if has "^kill-session -t pi-$id\$"
    ok 'pi: wrapper destroys its session after command exit'
else
    fail 'pi: wrapper did not issue an actual kill-session call'
end
if test -f "$pi_out"
    set -l pi_lines (cat "$pi_out")
    if matches "SESSION=$id" $pi_lines
        ok 'pi: PI_SESSION_ID exported inside the wrapper'
    else
        fail "pi: PI_SESSION_ID mismatch ($(head -1 "$pi_out"))"
    end
    if matches 'ARG\[0\]=arg with spaces' $pi_lines
        ok 'pi: whitespace argument preserved'
    else
        fail 'pi: whitespace argument not preserved'
    end
    if matches "ARG\[1\]=it's quoted" $pi_lines
        ok 'pi: single-quote argument preserved'
    else
        fail 'pi: single-quote argument not preserved'
    end
    if matches 'ARG\[2\]=a\$b;c' $pi_lines
        ok 'pi: dollar/semicolon argument preserved'
    else
        fail 'pi: dollar/semicolon argument not preserved'
    end
    if matches 'ARG\[3\]=star\*glob' $pi_lines
        ok 'pi: glob argument preserved'
    else
        fail 'pi: glob argument not preserved'
    end
else
    fail 'pi: fake pi did not run (args file missing)'
end

# Only the exact first argument `pi` selects the Pi contract.
for command_name in pip /usr/bin/pi npx
    reset
    tmuxify "$command_name"
    if has '^new-session -d -s tmuxify-[0-9a-f]{4} -n main '; and has_not 'PI_SESSION_ID='
        ok "classification: $command_name stays generic"
    else
        fail "classification: $command_name must not select Pi behavior"
    end
end

# --- 4. cleanup runs for every command exit -------------------------------
for scenario in succeed fail missing exit exec
    reset
    set -l expected_status 0
    switch $scenario
        case succeed
            tmuxify true
        case fail
            set expected_status 1
            tmuxify false
        case missing
            set expected_status 127
            tmuxify def-not-real-cmd-zzz
        case exit
            set expected_status 7
            tmuxify exit 7
        case exec
            set expected_status 1
            tmuxify tmuxify_exec_false
    end
    set -l wrapped (wrap)
    : > "$call_log"
    run_wrapper "$wrapped" >/dev/null 2>&1
    set -l wrapper_status $status
    if has '^kill-session -t tmuxify-[0-9a-f]{4}$'
        ok "cleanup: $scenario issues an actual kill-session call"
    else
        fail "cleanup: $scenario did not destroy the session"
    end
    if test $wrapper_status -eq $expected_status
        ok "cleanup: $scenario preserves command status $expected_status"
    else
        fail "cleanup: $scenario returned $wrapper_status, expected $expected_status"
    end
end

# --- 5. missing session during cleanup is accepted -----------------------
reset
tmuxify true
set -l wrapped (wrap)
: > "$call_log"
# Real tmux returns 1 for an already-missing target. Cleanup must suppress that
# expected failure and preserve the successful command's status.
set -x TMUX_KILL_MISSING 1
set -l cleanup_output (run_wrapper "$wrapped" 2>&1)
set -l wrapper_status $status
set -e TMUX_KILL_MISSING
if has '^kill-session -t tmuxify-[0-9a-f]{4}$'
    ok 'cleanup: attempted cleanup of the already-missing session'
else
    fail 'cleanup: expected an actual kill-session call'
end
if test $wrapper_status -eq 0; and test (count $cleanup_output) -eq 0
    ok 'cleanup: missing session is silently accepted'
else
    fail "cleanup: missing session changed status/output ($wrapper_status: $cleanup_output)"
end

# --- 6. duplicate session retries with a new id --------------------------
reset
set -x TMUX_DUPLICATE 1
set -g __random_values 1 2
function random
    echo $__random_values[1]
    set -e __random_values[1]
end
tmuxify echo retry
functions -e random
set -e __random_values
set -l new_calls
for l in (cat "$call_log")
    if string match -rq 'new-session' $l
        set new_calls $new_calls $l
    end
end
if test (count $new_calls) -eq 2; and string match -rq '^new-session -d -s tmuxify-0001 ' "$new_calls[1]"; and string match -rq '^new-session -d -s tmuxify-0002 ' "$new_calls[2]"
    ok 'collision: retried with a different session id'
else
    fail "collision: expected tmuxify-0001 then tmuxify-0002"
end
if has '^attach-session -t tmuxify-0002$'
    ok 'collision: attached after the retry succeeded'
else
    fail 'collision: did not attach after retry'
end
set -e TMUX_DUPLICATE

# --- 7. missing tmux returns non-zero with no attach ---------------------
reset
set -l nobin (mktemp -d)
set -l saved_path $PATH
set -x PATH "$nobin"
set -l failure_output (tmuxify echo nope 2>&1)
set -l st $status
set -x PATH $saved_path
if test $st -ne 0
    ok 'missing tmux: non-zero exit'
else
    fail 'missing tmux: expected non-zero exit'
end
if has_not '^attach-session'
    ok 'missing tmux: no attach attempted'
else
    fail 'missing tmux: must not attempt to attach'
end
if matches '^tmuxify: tmux is not available on PATH$' $failure_output
    ok 'missing tmux: reports a clear availability error'
else
    fail 'missing tmux: expected a clear availability error'
end

# --- 8. non-collision new-session failure returns non-zero, no attach ----
reset
set -x TMUX_FAIL new-session
set -l failure_output (tmuxify echo nope 2>&1)
set -l st $status
set -e TMUX_FAIL
if test $st -ne 0
    ok 'creation failure: non-zero exit'
else
    fail 'creation failure: expected non-zero exit'
end
if has_not '^attach-session'
    ok 'creation failure: no attach attempted'
else
    fail 'creation failure: must not attempt to attach'
end
if matches '^tmuxify: could not start tmux session tmuxify-[0-9a-f]{4}:' $failure_output
    ok 'creation failure: reports a clear error'
else
    fail 'creation failure: expected a clear error'
end

# --- 9. inside tmux routes with switch-client ----------------------------
reset
set -x TMUX 1
tmuxify echo inside
if has '^switch-client -t tmuxify-[0-9a-f]{4}$'
    ok 'inside tmux: routes with switch-client'
else
    fail 'inside tmux: expected switch-client routing'
end
if has_not '^attach-session'
    ok 'inside tmux: did not fall back to attach-session'
else
    fail 'inside tmux: must not use attach-session inside tmux'
end
set -e TMUX

# --- 10. attach failure requests cleanup of the new session --------------
reset
set -x TMUX_FAIL attach-session
tmuxify echo nope >/dev/null 2>&1
set -e TMUX_FAIL
if has '^kill-session -t tmuxify-[0-9a-f]{4}$'
    ok 'attach failure: requests cleanup of the new session'
else
    fail 'attach failure: expected cleanup of the new session'
end

# --- summary ------------------------------------------------------------
echo ""
echo "ran $__checks checks, $__failures failure(s)."
if test $__failures -gt 0
    exit 1
end
