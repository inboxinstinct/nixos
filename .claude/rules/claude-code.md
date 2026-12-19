---
paths:
  - "home/adam/**"
  - "pkgs/**"
---

# Claude Code and MCP servers

- Claude Code here is the copy bundled with Claude Desktop (`~/.config/Claude/claude-code/`),
  not a `claude` on PATH. Add an MCP server with `claudeCode.userMcpServers.<name>`
  (home/adam/claude-code.nix), which merges it into `~/.claude.json`. Don't use
  `programs.claude-code.mcpServers` (it only wraps a CLI) or `claude mcp add` / `claude plugin
  install` (imperative, and plugins download prebuilt binaries).
- Never let Home Manager own `~/.claude/settings.json` or `~/.claude.json`: the app writes
  both. Skills go through `programs.claude-code.skills`, pointing at the package's `src`
  (not the built package, which would make evaluation build it).
- Point the server's `command` at `${config.home.profileDirectory}/bin/…`, which stays the
  same across updates, so `~/.claude.json` isn't rewritten on every switch.
- A new server only appears in sessions started after the switch.
