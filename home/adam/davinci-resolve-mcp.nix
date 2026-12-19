# DaVinci Resolve MCP server (pkgs/davinci-resolve-mcp) for Claude Code. Free Resolve refuses
# external scripting, so the server talks to upstream's in-app bridge instead: start it once
# per Resolve session from Workspace > Scripts > resolve_bridge, with a project open. That
# Scripts-menu path only exists through Resolve 21.0.x; 21.1 moved Python scripting to Studio,
# so moving the free edition past 21.0 ends this.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  package = pkgs.davinci-resolve-mcp.override {
    logDir = "${config.xdg.stateHome}/davinci-resolve-mcp/logs";
  };
  root = "${package}/share/davinci-resolve-mcp";

  # Where both sides read the bridge's settings and token: upstream's fixed default path.
  bridgeConfig = "${config.home.homeDirectory}/.config/davinci-resolve-mcp/bridge.json";

  # The menu entry: upstream's launcher, with the runtime it loads (two self-contained modules,
  # also fingerprinted by the server) pointed at the store, and the config path filled in, as
  # upstream's installer does.
  launcher = pkgs.runCommand "resolve_bridge.py" { nativeBuildInputs = [ pkgs.coreutils ]; } ''
    b64() { printf '%s' "$1" | basenc --base64url --wrap=0; }
    substitute ${root}/scripts/resolve_bridge_launcher.py $out \
      --replace-fail @@RUNTIME_ROOT_B64@@ "$(b64 ${root}/src/utils)" \
      --replace-fail @@CONFIG_PATH_B64@@ "$(b64 ${lib.escapeShellArg bridgeConfig})"
  '';

  # What the bridge may read media from and render to. Everything but the token, which is
  # generated on this machine and never enters the store.
  bridgeSettings = {
    host = "127.0.0.1";
    port = 49632;
    auth_clock_skew_seconds = 60;
    allowed_media_roots = [
      config.home.homeDirectory
      "/mnt/hd"
    ];
    allowed_output_roots = [
      "${config.home.homeDirectory}/Videos"
      "/mnt/hd"
    ];
  };

  skills = [
    "resolve-mcp"
    "resolve-audio"
    "resolve-color"
    "resolve-conform"
    "resolve-delivery"
    "resolve-edit"
    "resolve-fusion"
    "resolve-media-analysis"
    "resolve-media-pool"
    "resolve-rough-cut"
    "resolve-session"
    "resolve-tighten-recording"
  ];
in
{
  home.packages = [ package ];

  # Resolve's per-user Scripts folder on Linux.
  xdg.dataFile."DaVinciResolve/Fusion/Scripts/Utility/resolve_bridge.py".source = launcher;

  # Write the settings, keeping the token, or creating one (as upstream's installer does,
  # secrets.token_urlsafe(32)) the first time. The bridge refuses the file unless it's 0600.
  home.activation.davinciResolveBridgeConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    bridgeConfig=${lib.escapeShellArg bridgeConfig}
    settings=${lib.escapeShellArg (builtins.toJSON bridgeSettings)}
    token=$(${lib.getExe pkgs.jq} -r '.token // ""' "$bridgeConfig" 2>/dev/null || true)
    if [ ''${#token} -lt 43 ]; then
      token=$(head -c 32 /dev/urandom | ${pkgs.coreutils}/bin/basenc --base64url --wrap=0 | tr -d =)
    fi
    updated=$(${lib.getExe pkgs.jq} -n --argjson settings "$settings" --arg token "$token" \
      '$settings + {token: $token}')
    if [ -e "$bridgeConfig" ] && [ "$updated" = "$(${lib.getExe pkgs.jq} . "$bridgeConfig")" ]; then
      : # unchanged
    elif [[ -v DRY_RUN ]]; then
      echo "Would write $bridgeConfig"
    else
      install -d -m 700 "$(dirname "$bridgeConfig")"
      tmp=$(mktemp "$bridgeConfig.XXXXXX")
      printf '%s\n' "$updated" > "$tmp"
      chmod 600 "$tmp"
      mv "$tmp" "$bridgeConfig"
    fi
  '';

  programs.claude-code.skills = lib.genAttrs skills (name: "${package.skillsDir}/${name}");

  # The name upstream's own plugin registers the server under.
  claudeCode.userMcpServers.davinci-resolve = {
    type = "stdio";
    command = "${config.home.profileDirectory}/bin/davinci-resolve-mcp";
    args = [ ];
  };
}
