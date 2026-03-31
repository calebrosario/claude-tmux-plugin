#!/usr/bin/env bash
# uninstall.sh — Remove claude-tmux-plugin hooks from Claude Code settings
set -euo pipefail

SETTINGS_FILE="${HOME}/.claude/settings.json"

echo "claude-tmux-plugin uninstaller"
echo "==============================="
echo ""

if [[ ! -f "$SETTINGS_FILE" ]]; then
  echo "No settings file found at $SETTINGS_FILE"
  exit 0
fi

if ! command -v jq &>/dev/null; then
  echo "Error: 'jq' is required but not installed."
  exit 1
fi

UPDATED=$(jq '
  .hooks.PreToolUse = [.hooks.PreToolUse // [] | .[] | select(.hooks[0].command | test("tmux-agent") | not)] |
  .hooks.PostToolUse = [.hooks.PostToolUse // [] | .[] | select(.hooks[0].command | test("tmux-agent") | not)] |
  if (.hooks.PreToolUse | length) == 0 then del(.hooks.PreToolUse) else . end |
  if (.hooks.PostToolUse | length) == 0 then del(.hooks.PostToolUse) else . end |
  if (.hooks | length) == 0 then del(.hooks) else . end
' "$SETTINGS_FILE")

printf '%s\n' "$UPDATED" > "$SETTINGS_FILE"

# Clean up any leftover tracking files
rm -rf "${TMPDIR:-/tmp}/claude-tmux-agents"

echo "Removed tmux hooks from $SETTINGS_FILE"
echo "Cleaned up tracking files."
echo "Restart Claude Code for changes to take effect."
