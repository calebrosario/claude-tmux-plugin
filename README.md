# claude-tmux-plugin

Tmux integration for Claude Code. Spawns live tmux panes showing subagent context (name, type, model, prompt) and auto-closes them on completion.

## What it does

When Claude Code spawns a subagent, a tmux pane appears showing:

```
┌─────────────────────────────────────────────────────┐
│  SUBAGENT: atlas-search-config
│  Type:     Explore
│  Model:    sonnet
│  Background: false
├─────────────────────────────────────────────────────┤
│  PROMPT:
│  Find all configuration files in the project...
├─────────────────────────────────────────────────────┤
│  Status: RUNNING...
│  Started: 14:32:07
└─────────────────────────────────────────────────────┘
```

When the subagent finishes, the pane shows a completion message and closes after 3 seconds.

## Requirements

- [tmux](https://github.com/tmux/tmux) (3.0+)
- [jq](https://jqlang.github.io/jq/)
- [Claude Code](https://docs.anthropic.com/en/docs/claude-code)
- Claude Code must be running inside a tmux session

## Installation

### Manual

```bash
git clone https://github.com/calebrosario/claude-tmux-plugin.git
cd claude-tmux-plugin
bash install.sh
```

### AI-assisted

Add this to your `CLAUDE.md` or paste it into a Claude Code session:

```
Install the tmux subagent visibility plugin:

1. Clone https://github.com/calebrosario/claude-tmux-plugin.git into a local directory
2. Run `bash install.sh` from the cloned directory
3. Verify the hooks were added to ~/.claude/settings.json under the "hooks" key
4. Restart Claude Code
```

Or, one-liner for Claude Code:

```
Clone https://github.com/calebrosario/claude-tmux-plugin.git and run its install.sh script, then verify hooks are in ~/.claude/settings.json
```

## Uninstall

```bash
cd claude-tmux-plugin
bash uninstall.sh
```

This removes the hooks from `~/.claude/settings.json` and cleans up tracking files.

## Configuration

| Environment Variable | Default | Description |
|---|---|---|
| `CLAUDE_TMUX_PANE_HEIGHT` | `12` | Height of the agent pane in lines |

Set env vars in your `~/.claude/settings.json`:

```json
{
  "env": {
    "CLAUDE_TMUX_PANE_HEIGHT": "15"
  }
}
```

## How it works

The plugin uses Claude Code's [hooks system](https://docs.anthropic.com/en/docs/claude-code/hooks):

1. **PreToolUse hook** (`tmux-agent-open.sh`) — Triggers when the `Agent` tool is called. Parses the agent metadata from stdin, creates a tmux split pane displaying the agent's name, type, model, and prompt. Stores a tracking file in `$TMPDIR/claude-tmux-agents/` keyed by agent name.

2. **PostToolUse hook** (`tmux-agent-close.sh`) — Triggers when the `Agent` tool completes. Signals the pane to display a completion message, waits 3 seconds, then closes the pane and cleans up tracking files.

Pane correlation relies on the agent `name` parameter. For best results, always give subagents a name (e.g., `atlas-search-config`).

## File structure

```
claude-tmux-plugin/
├── .claude-plugin/
│   ├── plugin.json          # Plugin manifest
│   └── marketplace.json     # Marketplace metadata
├── hooks/
│   ├── hooks.json           # Hook definitions
│   ├── tmux-agent-open.sh   # PreToolUse: spawn pane
│   └── tmux-agent-close.sh  # PostToolUse: close pane
├── skills/
│   └── setup/
│       └── SKILL.md         # Setup instructions
├── install.sh               # Automated installer
├── uninstall.sh             # Automated uninstaller
├── LICENSE            # MITNC-1.0
└── README.md
```

## Troubleshooting

**Panes don't appear**
- Ensure Claude Code is running inside a tmux session
- Check that `tmux display-message -p '#{session_id}'` works from your shell
- Verify hooks are in `~/.claude/settings.json` (run `jq .hooks ~/.claude/settings.json`)

**Panes don't close**
- The close hook waits 4 seconds then force-kills. If panes persist, check `$TMPDIR/claude-tmux-agents/` for stale tracking files and remove them.

**`jq` not found**
- Install via `brew install jq` (macOS) or `apt install jq` (Linux)

## License

MITNC-1.0 (MIT + NO CLAUDE)
