/**
 * Rename the tmux window to the intention on the first prompt.
 *
 * Fires on the first interactive input of a pi run: takes the first non-empty
 * line of the prompt (minus any leading slash-command like /init) and renames
 * the current tmux window to that intention (the folder is already visible in
 * the pi prompt, so it's not repeated). Truncates at a word boundary.
 *
 * No-op when pi is not running inside tmux. Also sets the pi session name to
 * "<folder>: <intention>" so the /sessions selector shows fuller context.
 *
 * Auto-discovered from ~/.pi/agent/extensions/; hot-reload with /reload
 * after editing this file.
 */
import { execFile } from "node:child_process";
import { basename } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const WINDOW_MAX = 25; // window names should fit the tmux status line
const FOLDER_MAX = 20; // roomier: only used in the /sessions selector
const INTENTION_MAX = 40;

/** Cut at the last word boundary <= max, appending "…" when truncated. */
function truncate(text: string, max: number): string {
  if (text.length <= max) return text;
  const cut = text.slice(0, max - 1);
  const space = cut.lastIndexOf(" ");
  // Only rewind to a word boundary if it doesn't gut the label.
  return (space > max / 2 ? cut.slice(0, space) : cut) + "…";
}

function intentionOf(text: string): string {
  const firstLine = text.split("\n").find((line) => line.trim() !== "") ?? "";
  let intention = firstLine.trim();
  // A leading slash-command (e.g. "/init") is not the intention itself; fall
  // back to the command name if nothing follows it.
  const command = intention.match(/^(\/\S+)\s*(.*)$/);
  if (command) intention = command[2].trim() || command[1].slice(1);
  return intention;
}

export default function (pi: ExtensionAPI) {
  let renamed = false;

  pi.on("input", (event, ctx) => {
    // Only the first interactive prompt of this pi run; skip RPC/extension
    // injected messages.
    if (renamed || event.source !== "interactive") return;
    renamed = true;

    const folder = basename(ctx.cwd) || "root";
    const intention = intentionOf(event.text);
    // Short window name: just the intention (folder fallback).
    const windowLabel = truncate(intention || folder, WINDOW_MAX);
    // Fuller label in the session selector (/sessions), where there's room.
    const sessionLabel = intention
      ? `${folder.slice(0, FOLDER_MAX)}: ${intention.slice(0, INTENTION_MAX)}`
      : folder.slice(0, FOLDER_MAX);

    pi.setSessionName(sessionLabel);

    // Only meaningful inside tmux; renames the window pi runs in.
    if (!process.env.TMUX) return;
    execFile("tmux", ["rename-window", windowLabel], (err) => {
      if (err) console.error(`tmux rename-window failed: ${err.message}`);
    });
  });
}
