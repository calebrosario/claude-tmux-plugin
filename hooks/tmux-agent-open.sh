#!/usr/bin/env bash
# tmux-agent-open.sh — PreToolUse hook for Agent tool
# Spawns a tmux pane showing subagent context when an agent is created.

set -euo pipefail

TRACK_DIR="${TMPDIR:-/tmp}/claude-tmux-agents"
mkdir -p "$TRACK_DIR"

# Detect tmux — $TMUX may not be inherited by hook subprocesses
if ! tmux display-message -p '#{session_id}' &>/dev/null; then
  exit 0
fi

# Read hook input
INPUT=$(cat)

TOOL_NAME=$(printf '%s' "$INPUT" | jq -r '.tool_name // empty')
if [[ "$TOOL_NAME" != "Agent" ]]; then
  exit 0
fi

# Extract agent metadata
AGENT_NAME=$(printf '%s' "$INPUT" | jq -r '.tool_input.name // empty')
AGENT_DESC=$(printf '%s' "$INPUT" | jq -r '.tool_input.description // "unnamed"')
AGENT_TYPE=$(printf '%s' "$INPUT" | jq -r '.tool_input.subagent_type // "general-purpose"')
AGENT_MODEL=$(printf '%s' "$INPUT" | jq -r '.tool_input.model // "default"')
AGENT_PROMPT=$(printf '%s' "$INPUT" | jq -r '.tool_input.prompt // ""' | head -c 2000)
AGENT_BG=$(printf '%s' "$INPUT" | jq -r '.tool_input.run_in_background // false')

# Stable ID from agent name, or hash of description + timestamp
if [[ -n "$AGENT_NAME" ]]; then
  SAFE_ID=$(printf '%s' "$AGENT_NAME" | tr -c '[:alnum:]-' '_')
else
  SAFE_ID=$(printf '%s-%s' "$AGENT_DESC" "$(date +%s)" | shasum -a 256 | cut -c1-12)
fi

DISPLAY_LABEL="${AGENT_NAME:-$AGENT_DESC}"
DISPLAY_FILE="${TRACK_DIR}/${SAFE_ID}.display"
SIGNAL_FILE="${TRACK_DIR}/${SAFE_ID}.done"

rm -f "$SIGNAL_FILE"

# Configurable pane height (default 12 lines)
PANE_HEIGHT="${CLAUDE_TMUX_PANE_HEIGHT:-12}"

cat > "$DISPLAY_FILE" <<EOF
┌─────────────────────────────────────────────────────┐
│  SUBAGENT: ${DISPLAY_LABEL}
│  Type:     ${AGENT_TYPE}
│  Model:    ${AGENT_MODEL}
│  Background: ${AGENT_BG}
├─────────────────────────────────────────────────────┤
│  PROMPT:
$(printf '%s' "$AGENT_PROMPT" | fold -s -w 53 | sed 's/^/│  /')
├─────────────────────────────────────────────────────┤
│  Status: RUNNING...
│  Started: $(date '+%H:%M:%S')
└─────────────────────────────────────────────────────┘
EOF

# Write a watcher script to avoid inline quoting issues
WATCHER="${TRACK_DIR}/${SAFE_ID}.watcher.sh"
cat > "$WATCHER" <<WATCHER_EOF
#!/usr/bin/env bash
trap "exit 0" TERM HUP
tput civis 2>/dev/null
while true; do
  clear
  cat "${DISPLAY_FILE}"
  if [[ -f "${SIGNAL_FILE}" ]]; then
    echo ""
    echo "  Agent completed at \$(date +%H:%M:%S)"
    echo "  Closing in 3s..."
    sleep 3
    exit 0
  fi
  sleep 1
done
WATCHER_EOF
chmod +x "$WATCHER"

# Spawn the tmux pane
PANE_ID=$(tmux split-window -v -l "$PANE_HEIGHT" -d -P -F '#{pane_id}' "bash ${WATCHER}")

# Track pane for the close hook
printf '%s' "$PANE_ID" > "${TRACK_DIR}/${SAFE_ID}.pane"

exit 0
