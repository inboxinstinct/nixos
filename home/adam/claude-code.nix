# Claude Code, as Claude Desktop's Code tab runs it (its own bundled copy, so no package here).
# Skills go through programs.claude-code; settings.json is left to the app, which writes to it.
#
# MCP servers: programs.claude-code.mcpServers only reaches a `claude` CLI it wraps with
# --plugin-dir, not the bundled one. User-scope servers live in ~/.claude.json, which Claude
# Code rewrites constantly, so it can't be a store symlink. Instead every switch merges the
# servers in `userMcpServers` into it, replacing the file atomically and only when something
# changed, and removes servers this module added that are no longer declared.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  jsonFormat = pkgs.formats.json { };
  servers = config.claudeCode.userMcpServers;
  jq = lib.getExe pkgs.jq;
in
{
  options.claudeCode.userMcpServers = lib.mkOption {
    type = lib.types.attrsOf jsonFormat.type;
    default = { };
    description = "User-scope MCP servers for Claude Code, written into ~/.claude.json.";
  };

  config = {
    programs.claude-code = {
      enable = true;
      package = null;
    };

    home.activation.claudeCodeMcpServers = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      claudeJson="$HOME/.claude.json"
      # Names this module wrote last time, so a server removed from the config goes too.
      managed="${config.xdg.stateHome}/home-manager/claude-mcp-servers.json"
      servers=${lib.escapeShellArg (builtins.toJSON servers)}
      previous='[]'
      [ -e "$managed" ] && previous=$(cat "$managed")

      current='{}'
      [ -e "$claudeJson" ] && current=$(cat "$claudeJson")
      updated=$(${jq} --argjson servers "$servers" --argjson previous "$previous" '
        .mcpServers = ((.mcpServers // {})
          | with_entries(select(.key as $k | ($previous | any(. == $k)) | not))
          + $servers)
      ' <<< "$current")

      if [ "$updated" = "$(${jq} . <<< "$current")" ]; then
        : # nothing to change
      elif [[ -v DRY_RUN ]]; then
        echo "Would update the MCP servers in $claudeJson"
      else
        tmp=$(mktemp "$claudeJson.XXXXXX")
        printf '%s\n' "$updated" > "$tmp"
        chmod 600 "$tmp"
        mv "$tmp" "$claudeJson"
      fi

      if [[ ! -v DRY_RUN ]]; then
        mkdir -p "$(dirname "$managed")"
        ${jq} -n --argjson servers "$servers" '$servers | keys' > "$managed"
      fi
    '';
  };
}
