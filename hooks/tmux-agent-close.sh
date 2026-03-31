#!/usr/bin/env bash
# tmux-agent-close.sh — PostToolUse hook for Agent tool
# Signals the tmux pane to show completion and close.

set -euo pipefail

TRACK_DIR="${TMPDIR:-/tmp}/claude-tmux-agents"

# Detect tmux — $TMUX may not be inherited by hook subprocesses
if ! tmux display-message -p '#{session_id}' &>/dev/null; then
  exit 0
fi

INPUT=$(cat)

TOOL_NAME=$(printf '%s' "$INPUT" | jq -r '.tool_name // empty')
if [[ "$TOOL_NAME" != "Agent" ]]; then
  exit 0
fi

AGENT_NAME=$(printf '%s' "$INPUT" | jq -r '.tool_input.name // empty')

if [[ -z "$AGENT_NAME" ]]; then
  AGENT_DESC=$(printf '%s' "$INPUT" | jq -r '.tool_input.description // "unnamed"')
  SAFE_PREFIX=$(printf '%s' "$AGENT_DESC" | tr -c '[:alnum:]-' '_' | cut -c1-30)
  MATCH=$(ls -t "${TRACK_DIR}/${SAFE_PREFIX}"*.pane 2>/dev/null | head -1 || true)
  if [[ -z "$MATCH" ]]; then
    exit 0
  fi
  SAFE_ID=$(basename "$MATCH" .pane)
else
  SAFE_ID=$(printf '%s' "$AGENT_NAME" | tr -c '[:alnum:]-' '_')
fi

PANE_FILE="${TRACK_DIR}/${SAFE_ID}.pane"
SIGNAL_FILE="${TRACK_DIR}/${SAFE_ID}.done"
DISPLAY_FILE="${TRACK_DIR}/${SAFE_ID}.display"
WATCHER_FILE="${TRACK_DIR}/${SAFE_ID}.watcher.sh"

if [[ ! -f "$PANE_FILE" ]]; then
  exit 0
fi

PANE_ID=$(cat "$PANE_FILE")

# Signal the watcher loop to show completion
touch "$SIGNAL_FILE"

# Give the pane time to self-close gracefully
sleep 4

# Force-kill if still alive
if tmux list-panes -a -F '#{pane_id}' 2>/dev/null | grep -q "^${PANE_ID}$"; then
  tmux kill-pane -t "$PANE_ID" 2>/dev/null || true
fi

rm -f "$PANE_FILE" "$SIGNAL_FILE" "$DISPLAY_FILE" "$WATCHER_FILE"
exit 0
