# User-level config for adam, managed by Home Manager.
# Options: https://home-manager-options.extranix.com
{
  imports = [
    ./shell.nix
    ./git.nix
    ./ssh.nix
    ./ghostty.nix
    ./autostart.nix
    ./mpv.nix
    ./davinci-resolve.nix
    ./clips.nix
    ./discover.nix
    ./poe-key-overlay.nix
    ./default-apps.nix
    ./sublime-merge.nix
    ./portal-permissions.nix
    ./claude-code.nix
    ./computer-use.nix
    ./davinci-resolve-mcp.nix
    ./kdenlive.nix
    ./plasma # KDE Plasma desktop, managed by plasma-manager
  ];

  home.username = "adam";
  home.homeDirectory = "/home/adam";

  # Same rule as system.stateVersion: don't change after first install.
  home.stateVersion = "26.05";
}
