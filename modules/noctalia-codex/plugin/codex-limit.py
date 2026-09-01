#!/usr/bin/env python3
"""Fetch Codex limits from ChatGPT backend using pi auth (~/.pi/agent/auth.json)."""
import json
import pathlib
import sys
import urllib.error
import urllib.request

API_BASE = "https://chatgpt.com/backend-api"
ORIGINATOR = "Codex Desktop"
UA = "codex-usage-local-script/3.0"


def load_auth():
    for p in (
        pathlib.Path.home() / ".pi/agent/auth.json",
        pathlib.Path.home() / ".codex/auth.json",
    ):
        if not p.exists():
            continue
        try:
            j = json.loads(p.read_text())
            if "openai-codex" in j:
                t = j["openai-codex"]
                return t.get("access"), t.get("accountId"), str(p)
            if "tokens" in j:
                toks = j["tokens"]
                return toks.get("access_token"), toks.get("account_id"), str(p)
        except Exception:
            continue
    return None, None, None


def fetch(path, access, account):
    url = API_BASE.rstrip("/") + "/" + path.lstrip("/")
    req = urllib.request.Request(
        url,
        headers={
            "Authorization": f"Bearer {access}",
            "ChatGPT-Account-ID": account,
            "originator": ORIGINATOR,
            "User-Agent": UA,
            "Accept": "application/json",
        },
    )
    with urllib.request.urlopen(req, timeout=15) as r:
        return json.loads(r.read().decode())


def main():
    access, account, src = load_auth()
    if not access or not account:
        print(
            json.dumps(
                {
                    "ok": False,
                    "error": "no auth found (tried ~/.pi/agent/auth.json, ~/.codex/auth.json)",
                    "src": src,
                }
            )
        )
        return

    try:
        usage = fetch("/wham/usage", access, account)
        resets = fetch("/wham/rate-limit-reset-credits", access, account)
    except urllib.error.HTTPError as e:
        body = ""
        try:
            body = e.read().decode()[:2000]
        except Exception:
            body = str(e)
        print(json.dumps({"ok": False, "error": f"HTTP {e.code} {e.reason}", "body": body}))
        return
    except Exception as e:
        print(json.dumps({"ok": False, "error": str(e)}))
        return

    rl = usage.get("rate_limit") or {}
    primary = rl.get("primary_window") or {}
    secondary = rl.get("secondary_window") or {}
    rc = resets.get("credits") or []
    expires_at = next(
        (c.get("expires_at") for c in rc if c.get("status") == "available" and c.get("expires_at")),
        None,
    )

    # Map each rate-limit window to its OWN usage percentage. primary_window is
    # the 5h rolling window (18000s); secondary_window is the weekly window
    # (604800s). `used_percent` is that window's own usage, so pair it with the
    # SAME window's reset time. Do NOT swap the percents: a previous guess did,
    # which made the bar show the weekly window's % under a "5h" label (e.g.
    # "5h 20%" while the 5h window was actually near 0%). Keeping each value with
    # its own window keeps the label, %, and reset time in agreement.
    out = {
        "ok": True,
        "src": src,
        "plan": usage.get("plan_type"),
        "primary_used": primary.get("used_percent"),
        "primary_reset_after": primary.get("reset_after_seconds"),
        "primary_reset_at": primary.get("reset_at"),
        "primary_window_seconds": primary.get("limit_window_seconds"),
        "secondary_used": secondary.get("used_percent"),
        "secondary_reset_after": secondary.get("reset_after_seconds"),
        "secondary_reset_at": secondary.get("reset_at"),
        "secondary_window_seconds": secondary.get("limit_window_seconds"),
        "resets_available": resets.get("available_count"),
        "resets_expires_at": expires_at,
    }
    print(json.dumps(out))


if __name__ == "__main__":
    main()
