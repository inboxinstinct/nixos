# computer-use-linux (pkgs/computer-use-linux): lets Claude Code see and drive the desktop
# over MCP. On Plasma it lists and focuses windows through KWin scripting, clicks through
# /dev/uinput (modules/nixos/computer-use.nix), types through Klipper and the RemoteDesktop
# portal (pre-granted in portal-permissions.nix), and screenshots through the Screenshot
# portal, which asks once on first use and remembers the answer.
{ config, pkgs, ... }:

{
  home.packages = [ pkgs.computer-use-linux ];

  # Accessibility trees: the AT-SPI bus reports IsEnabled from this key (at-spi-bus-launcher),
  # and Qt and GTK apps only expose their widgets while it's on. It's what upstream's
  # `computer-use-linux setup` writes with gsettings.
  dconf.settings."org/gnome/desktop/interface".toolkit-accessibility = true;

  # Upstream's skill: how to drive the tools.
  programs.claude-code.skills.computer-use-linux = "${pkgs.computer-use-linux.src}/skills/computer-use-linux";

  claudeCode.userMcpServers.computer-use-linux = {
    type = "stdio";
    # The profile path stays the same across updates, so ~/.claude.json isn't rewritten.
    command = "${config.home.profileDirectory}/bin/computer-use-linux";
    args = [ "mcp" ];
  };
}
