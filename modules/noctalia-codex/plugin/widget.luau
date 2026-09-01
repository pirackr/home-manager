-- Codex Limit — Noctalia bar widget
-- Shows 5h + weekly usage from pi/codex auth via codex-limit.py
-- Styled like the CPU/Mem sysmon widget: <icon> % <progress bar> (declarative ui.* tree).

local busy = false

-- Bar widgets render one row tall: on a horizontal bar main axis is horizontal.
local function Container()
  return barWidget.isVertical() and ui.column or ui.row
end

local function cfgPoll()
  local v = noctalia.getConfig("poll_seconds")
  if type(v) == "number" and v >= 30 and v <= 600 then return v end
  return 120
end

local function fmtDuration(sec)
  if type(sec) ~= "number" then return "?" end
  if sec < 60 then return string.format("%ds", sec) end
  if sec < 3600 then return string.format("%dm", math.floor(sec / 60)) end
  local h = math.floor(sec / 3600)
  local m = math.floor((sec % 3600) / 60)
  if m == 0 then return string.format("%dh", h) end
  return string.format("%dh%02dm", h, m)
end

-- The API gives reset_at as a Unix timestamp. Show it in the local timezone so
-- a weekly reset reads "Sep 9 at 14:30", rather than an unhelpful multi-day span.
local function fmtResetAt(epoch)
  if type(epoch) ~= "number" then return nil end
  local month = os.date("%b", epoch)
  local day = tonumber(os.date("%d", epoch))
  local time = os.date("%H:%M", epoch)
  if not month or not day or not time then return nil end
  return string.format("%s %d at %s", month, day, time)
end

local function decodeJson(s)
  local ok, v = pcall(noctalia.json.decode, s)
  if ok and v ~= nil then return v end
  return nil
end

-- Remaining-% label: "100%" for a fresh window.
local function fmtRemaining(v)
  if type(v) == "number" then return string.format("%d%%", math.floor((100 - v) + 0.5)) end
  return "?"
end

-- Derive the "5h" / "7d" label from the window length so the bar stays
-- correct even if OpenAI renames its window fields.
local function windowLabel(sec)
  if type(sec) ~= "number" or sec <= 0 then return "?" end
  if sec >= 86400 then return string.format("%dd", math.floor(sec / 86400)) end
  if sec >= 3600  then return string.format("%dh", math.floor(sec / 3600)) end
  if sec >= 60    then return string.format("%dm", math.floor(sec / 60)) end
  return string.format("%ds", math.floor(sec))
end

-- Match sysmon: neutral foreground normally; glyph, value, and gauge all turn
-- to the error highlight once the remaining capacity gets low.
local function colorFor(remaining)
  if type(remaining) == "number" and remaining <= 15 then return "error" end
  return "on_surface"
end

-- CPU-style compact stat chip: vertical meter first, then its text.
local function statChip(label, used, remaining, role)
  return ui.row({ align = "center", gap = 3 }, {
    ui.progress({ progress = remaining, fill = role, track = "on_surface/0.25", width = 4, height = 12, radius = 2 }),
    ui.label({ text = label, fontSize = 10, color = "on_surface/0.60" }),
    ui.label({ text = fmtRemaining(used), color = role }),
  })
end

-- Build the detailed tooltip (kept from the imperative version).
local function buildTooltip(j, pLabel, sLabel, pu, su)
  local lines = { string.format("Plan: %s", tostring(j["plan"] or "?")) }
  table.insert(lines, string.format("%s window: %s remaining", pLabel, fmtRemaining(pu)))
  local primaryReset = fmtResetAt(j["primary_reset_at"])
  if primaryReset then
    table.insert(lines, string.format("  resets %s", primaryReset))
  elseif j["primary_reset_after"] ~= nil then
    table.insert(lines, string.format("  resets in %s", fmtDuration(j["primary_reset_after"])))
  end
  table.insert(lines, string.format("%s window: %s remaining", sLabel, fmtRemaining(su)))
  local secondaryReset = fmtResetAt(j["secondary_reset_at"])
  if secondaryReset then
    table.insert(lines, string.format("  resets %s", secondaryReset))
  elseif j["secondary_reset_after"] ~= nil then
    table.insert(lines, string.format("  resets in %s", fmtDuration(j["secondary_reset_after"])))
  end
  if j["resets_available"] ~= nil and j["resets_available"] > 0 then
    table.insert(lines, string.format("Extra credits: %s available", tostring(j["resets_available"])))
    if j["resets_expires_at"] then table.insert(lines, string.format("  expires: %s", tostring(j["resets_expires_at"]))) end
  end
  if j["src"] then table.insert(lines, string.format("src: %s", tostring(j["src"]))) end
  return table.concat(lines, "\n")
end

-- Two compact remaining-capacity stat chips: 5h 100% | 7d 80%.
local function buildTree(j)
  local Container = Container()
  local pu, su = j["primary_used"], j["secondary_used"]
  -- Show what's left, not what's used.
  local pLeft = (type(pu) == "number" and pu >= 0 and pu <= 100) and ((100 - pu) / 100) or nil
  local sLeft = (type(su) == "number" and su >= 0 and su <= 100) and ((100 - su) / 100) or nil

  if not pLeft and not sLeft then
    barWidget.setTooltip("Codex: no usage window reported")
    barWidget.render(ui.row({ align = "center", gap = 4 }, {
      ui.glyph({ name = "code", size = 10, color = "on_surface" }),
      ui.label({ text = "—", color = "on_surface" }),
    }))
    return
  end

  local pLabel = windowLabel(j["primary_window_seconds"])
  local sLabel = windowLabel(j["secondary_window_seconds"])
  local pRole = colorFor((pLeft or 1) * 100)
  local sRole = colorFor((sLeft or 1) * 100)

  local kids = { ui.glyph({ name = "code", size = 10, color = pRole }) }
  if pLeft then table.insert(kids, statChip(pLabel, pu, pLeft, pRole)) end
  if sLeft then table.insert(kids, statChip(sLabel, su, sLeft, sRole)) end

  barWidget.setTooltip(buildTooltip(j, pLabel, sLabel, pu, su))
  barWidget.render(Container({ align = "center", gap = 9 }, kids))
end

local function renderLoading()
  barWidget.setTooltip("Codex limits: loading…")
  barWidget.render(ui.row({ align = "center", gap = 4 }, {
    ui.glyph({ name = "code", size = 10, color = "on_surface/0.60" }),
    ui.label({ text = "…", color = "on_surface/0.60" }),
  }))
end

local function renderError(msg, detail)
  local lines = { "Codex: " .. (msg or "unknown error") }
  if detail then
    table.insert(lines, tostring(detail):sub(1, 300))
  end
  table.insert(lines, "Click to retry")
  barWidget.setTooltip(table.concat(lines, "\n"))
  barWidget.render(ui.row({ align = "center", gap = 4 }, {
    ui.glyph({ name = "code", size = 10, color = "error" }),
    ui.label({ text = "err", color = "error" }),
  }))
end

local function fetch()
  if busy then return end
  busy = true
  local cmd = "python3 ~/.local/share/noctalia/plugins/pirackr-codex/codex-limit.py 2>&1"
  -- runAsync has no default timeout; a hung fetch would otherwise leave `busy`
  -- stuck true forever and freeze the widget. 20s cap prevents that.
  local ok = noctalia.runAsync(cmd, function(res)
    busy = false
    noctalia.log("codex fetch done (exit " .. tostring(res and res.exitCode) .. ")")
    local out = ""
    if type(res) == "table" then
      out = res.stdout or ""
      if (out == "" or res.exitCode ~= 0) and res.stderr and res.stderr ~= "" then
        out = out .. "\n" .. res.stderr
      end
      if res.timedOut then
        renderError("timeout")
        return
      end
    elseif type(res) == "string" then
      out = res
    end
    if out:match("^%s*$") then
      renderError("empty output")
      return
    end
    local line = out
    for l in string.gmatch(out, "[^\n]+") do
      if l:match("^%s*{") then line = l end
    end
    local j = decodeJson(line)
    if not j then
      renderError("bad json", line:sub(1, 200))
      return
    end
    if j["ok"] == true then buildTree(j) else renderError(j["error"] or "fetch failed", j["body"] or j["src"] or line:sub(1, 300)) end
  end, 20000)
  if not ok then
    busy = false
    renderError("runAsync failed to spawn")
  end
end

-- init
local poll = cfgPoll()
noctalia.setUpdateInterval(poll * 1000)
renderLoading()
fetch()

function update()
  local nextPoll = cfgPoll()
  if nextPoll ~= poll then
    poll = nextPoll
    noctalia.setUpdateInterval(poll * 1000)
  end
  fetch()
end

function onClick() fetch() end
function onRightClick()
  noctalia.notify("Codex", "Refreshing limits…")
  fetch()
end
