#!/usr/bin/env python3
"""Fetch Codex limits from ChatGPT backend using pi auth (~/.pi/agent/auth.json)."""
import json, urllib.request, urllib.error, pathlib, sys

API_BASE = "https://chatgpt.com/backend-api"
ORIGINATOR = "Codex Desktop"
UA = "codex-usage-local-script/3.0"

def load_auth():
    for p in [pathlib.Path.home() / ".pi/agent/auth.json", pathlib.Path.home() / ".codex/auth.json"]:
        if p.exists():
            try:
                j = json.loads(p.read_text())
                # pi format: {"openai-codex": {"access": "...", "accountId": "..."}}
                if "openai-codex" in j:
                    t = j["openai-codex"]
                    return t.get("access"), t.get("accountId"), str(p)
                # codex native: {"tokens": {"access_token": "...", "account_id": "..."}}
                if "tokens" in j:
                    toks = j["tokens"]
                    return toks.get("access_token"), toks.get("account_id"), str(p)
            except Exception:
                continue
    return None, None, None

def fetch(path, access, account):
    url = API_BASE.rstrip("/") + "/" + path.lstrip("/")
    req = urllib.request.Request(url, headers={
        "Authorization": f"Bearer {access}",
        "ChatGPT-Account-ID": account,
        "originator": ORIGINATOR,
        "User-Agent": UA,
        "Accept": "application/json",
    })
    with urllib.request.urlopen(req, timeout=15) as r:
        return json.loads(r.read().decode())

def main():
    access, account, src = load_auth()
    if not access or not account:
        print(json.dumps({"ok": False, "error": "no auth found (tried ~/.pi/agent/auth.json, ~/.codex/auth.json)", "src": src}))
        return
    try:
        usage = fetch("/wham/usage", access, account)
        resets = fetch("/wham/rate-limit-reset-credits", access, account)
    except urllib.error.HTTPError as e:
        body = e.read().decode()[:2000] if hasattr(e, "read") else str(e)
        print(json.dumps({"ok": False, "error": f"HTTP {e.code} {e.reason}", "body": body}))
        return
    except Exception as e:
        print(json.dumps({"ok": False, "error": str(e)}))
        return

    rl = usage.get("rate_limit") or {}
    primary = rl.get("primary_window") or {}
    secondary = rl.get("secondary_window") or {}
    rc = resets.get("credits") or []
    # find first available expiry
    expires_at = None
    for c in rc:
        if c.get("status") == "available" and c.get("expires_at"):
            expires_at = c.get("expires_at")
            break

    out = {
        "ok": True,
        "src": src,
        "plan": usage.get("plan_type"),
        "allowed": rl.get("allowed"),
        "primary_used": primary.get("used_percent"),
        "primary_left": 100 - (primary.get("used_percent") or 0) if primary.get("used_percent") is not None else None,
        "primary_reset_after": primary.get("reset_after_seconds"),
        "primary_reset_at": primary.get("reset_at"),
        "primary_window_seconds": primary.get("limit_window_seconds"),
        "secondary_used": secondary.get("used_percent"),
        "secondary_left": 100 - (secondary.get("used_percent") or 0) if secondary.get("used_percent") is not None else None,
        "secondary_reset_after": secondary.get("reset_after_seconds"),
        "secondary_reset_at": secondary.get("reset_at"),
        "secondary_window_seconds": secondary.get("limit_window_seconds"),
        "resets_available": resets.get("available_count"),
        "resets_expires_at": expires_at,
        "resets_total": resets.get("total_earned_count"),
    }
    print(json.dumps(out))

if __name__ == "__main__":
    main()
