#!/usr/bin/env bash
# install.sh — Install claude-tmux-plugin hooks into Claude Code settings
set -euo pipefail

PLUGIN_DIR="$(cd "$(dirname "$0")" && pwd)"
SETTINGS_FILE="${HOME}/.claude/settings.json"

echo "claude-tmux-plugin installer"
echo "============================"
echo ""

# Check dependencies
for cmd in tmux jq; do
  if ! command -v "$cmd" &>/dev/null; then
    echo "Error: '$cmd' is required but not installed."
    exit 1
  fi
done

# Make hook scripts executable
chmod +x "$PLUGIN_DIR/hooks/tmux-agent-open.sh"
chmod +x "$PLUGIN_DIR/hooks/tmux-agent-close.sh"

# Ensure settings file exists
mkdir -p "$(dirname "$SETTINGS_FILE")"
if [[ ! -f "$SETTINGS_FILE" ]]; then
  echo '{}' > "$SETTINGS_FILE"
fi

# Check if hooks are already configured
if jq -e '.hooks.PreToolUse[]? | select(.hooks[]?.command | test("tmux-agent-open"))' "$SETTINGS_FILE" &>/dev/null; then
  echo "Hooks already configured in $SETTINGS_FILE"
  echo "To reinstall, run: bash $(basename "$0") --force"
  if [[ "${1:-}" != "--force" ]]; then
    exit 0
  fi
  echo "Force reinstalling..."
fi

# Build the hook entries using the absolute plugin path
PRE_HOOK=$(cat <<EOF
{
  "matcher": "Agent",
  "hooks": [
    {
      "type": "command",
      "command": "bash ${PLUGIN_DIR}/hooks/tmux-agent-open.sh",
      "timeout": 5
    }
  ]
}
EOF
)

POST_HOOK=$(cat <<EOF
{
  "matcher": "Agent",
  "hooks": [
    {
      "type": "command",
      "command": "bash ${PLUGIN_DIR}/hooks/tmux-agent-close.sh",
      "timeout": 10
    }
  ]
}
EOF
)

# Merge hooks into settings.json
UPDATED=$(jq \
  --argjson pre "$PRE_HOOK" \
  --argjson post "$POST_HOOK" \
  '
  # Remove any existing tmux-agent hooks
  .hooks.PreToolUse = ([.hooks.PreToolUse // [] | .[] | select(.hooks[0].command | test("tmux-agent") | not)] + [$pre]) |
  .hooks.PostToolUse = ([.hooks.PostToolUse // [] | .[] | select(.hooks[0].command | test("tmux-agent") | not)] + [$post])
  ' "$SETTINGS_FILE")

printf '%s\n' "$UPDATED" > "$SETTINGS_FILE"

echo "Installed hooks into $SETTINGS_FILE"
echo ""
echo "Plugin directory: $PLUGIN_DIR"
echo ""
echo "Configuration (optional env vars):"
echo "  CLAUDE_TMUX_PANE_HEIGHT  - Pane height in lines (default: 12)"
echo ""
echo "Restart Claude Code for hooks to take effect."
