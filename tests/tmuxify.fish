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
    set -e TMUX_FAIL
    set -e TMUX_DUPLICATE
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
    set -l line
    for l in (cat "$call_log" 2>/dev/null)
        if string match -rq 'new-session' $l
            set line $l
        end
    end
    if test -z "$line"
        return 1
    end
    string replace -r '^.+ -n main ' '' -- "$line"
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
if has 'new-session -d -s tmuxify-.... -n main '
    ok 'generic: creates a tmuxify-<id> session with window main'
else
    fail 'generic: expected a tmuxify-<id> session with window main'
end
if has 'attach-session -t tmuxify-'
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
if has_not '; fish'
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
# Execute the wrapper in isolation and confirm argument fidelity.
set -l saved_home $HOME
set -x HOME "$empty_home"
fish -c "$wrapped"
set -e HOME
set -x HOME "$saved_home"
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

# --- 4. cleanup runs for successful, failing, and missing commands --------
for scenario in succeed fail missing
    reset
    switch $scenario
        case succeed
            tmuxify true
        case fail
            tmuxify false
        case missing
            tmuxify def-not-real-cmd-zzz
    end
    if has 'kill-session -t '
        ok "cleanup: $scenario destroys the session"
    else
        fail "cleanup: $scenario did not destroy the session"
    end
end

# --- 5. missing session during cleanup is accepted -----------------------
reset
tmuxify true
set -l wrapped (wrap)
# With TMUX_KILL_MISSING=1 the fake reports a missing session on kill-session
# yet still exits zero, proving the idempotent cleanup is treated as done.
set -x TMUX_KILL_MISSING 1
set -l saved_home $HOME
set -x HOME "$empty_home"
fish -c "$wrapped"
set -e HOME
set -e TMUX_KILL_MISSING
set -x HOME "$saved_home"
if has 'kill-session -t '
    ok 'cleanup: missing session during cleanup is accepted'
else
    fail 'cleanup: expected a kill-session after a successful command'
end

# --- 6. duplicate session retries with a new id --------------------------
reset
set -x TMUX_DUPLICATE 1
tmuxify echo retry
set -l new_calls
for l in (cat "$call_log")
    if string match -rq 'new-session' $l
        set new_calls $new_calls $l
    end
end
if test (count $new_calls) -ge 2
    ok 'collision: retried with a second new-session'
else
    fail "collision: expected >=2 new-session calls, got (count $new_calls)"
end
if has 'attach-session -t tmuxify-'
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
tmuxify echo nope >/dev/null 2>&1
set -l st $status
set -x PATH $saved_path
if test $st -ne 0
    ok 'missing tmux: non-zero exit'
else
    fail 'missing tmux: expected non-zero exit'
end
if has_not 'attach-session'
    ok 'missing tmux: no attach attempted'
else
    fail 'missing tmux: must not attempt to attach'
end

# --- 8. non-collision new-session failure returns non-zero, no attach ----
reset
set -x TMUX_FAIL new-session
tmuxify echo nope >/dev/null 2>&1
set -l st $status
set -e TMUX_FAIL
if test $st -ne 0
    ok 'creation failure: non-zero exit'
else
    fail 'creation failure: expected non-zero exit'
end
if has_not 'attach-session'
    ok 'creation failure: no attach attempted'
else
    fail 'creation failure: must not attempt to attach'
end

# --- 9. inside tmux routes with switch-client ----------------------------
reset
set -x TMUX 1
tmuxify echo inside
if has 'switch-client -t '
    ok 'inside tmux: routes with switch-client'
else
    fail 'inside tmux: expected switch-client routing'
end
if has_not 'attach-session'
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
if has 'kill-session -t tmuxify-'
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
