# User-level config for adam, managed by Home Manager.
# Options: https://home-manager-options.extranix.com

{ config, pkgs, ... }:

{
  home.username = "adam";
  home.homeDirectory = "/home/adam";

  programs.git = {
    enable = true;
    settings = {
      user.name = "Adam";
      user.email = "166318471+inboxinstinct@users.noreply.github.com";
      init.defaultBranch = "main";
      pull.rebase = true;
      # Use gh for GitHub auth (replaces the store path gh wrote into ~/.gitconfig)
      credential."https://github.com".helper = [ "" "!${pkgs.gh}/bin/gh auth git-credential" ];
      credential."https://gist.github.com".helper = [ "" "!${pkgs.gh}/bin/gh auth git-credential" ];
    };
  };

  programs.bash = {
    enable = true;
    shellAliases = {
      ls = "eza --icons --group-directories-first";
      ll = "eza -lah --icons --git --group-directories-first";
      tree = "eza --tree --icons";
      cat = "bat --paging=never";
      rebuild = "nh os switch";
      # Tailscale on/off. `down` is remembered, so it stays off across reboots until `tson`.
      tsoff = "sudo tailscale down && sudo systemctl stop tailscaled && echo 'Tailscale off'";
      tson = "sudo systemctl start tailscaled && tailscale up --ssh --operator=adam && tailscale status";
      ts = "tailscale status";
    };
    # System info + NixOS logo when a terminal opens (interactive shells only)
    initExtra = ''
      if [[ $- == *i* ]] && [[ -z "$NO_FETCH" ]]; then
        fastfetch
      fi
    '';
  };

  programs.fastfetch.enable = true;
  programs.eza.enable = true;
  programs.bat = {
    enable = true;
    config.theme = "OneHalfDark";
  };
  programs.fzf.enable = true; # Ctrl+R: fuzzy history search, Ctrl+T: fuzzy file picker
  programs.zoxide.enable = true; # `z proj` jumps to a recently used folder matching "proj"
  programs.btop = {
    enable = true;
    settings.color_theme = "TTY";
    settings.theme_background = false;
  };

  # Prompt: Tokyo Night colors as separate pills that only show when relevant
  programs.starship = {
    enable = true;
    settings = builtins.fromTOML (builtins.readFile ./terminal/starship.toml);
  };

  programs.ghostty = {
    enable = true;
    enableBashIntegration = true;
    settings = {
      theme = "GitHub Dark Default"; # dark, code-editor look
      font-family = "JetBrains Mono";
      font-size = 11;
      background-opacity = 0.96;
      background-blur = true;
      window-decoration = "server"; # use KDE's title bar like other windows
      window-padding-x = 10;
      window-padding-y = 8;
      cursor-style = "bar";
      copy-on-select = "clipboard";
      confirm-close-surface = false;
    };
  };

  # Breeze with no tile behind dock icons (only the running/active indicator lines)
  home.file.".local/share/plasma/desktoptheme/breeze-clean".source = ./plasma/desktoptheme/breeze-clean;

  # Login autostart. KDE session restore is off (empty session), so only these start, and each
  # waits until NetworkManager reports the network online; Steam quits if it can't reach its
  # update servers, which happened when session restore launched it in the first second of login.
  xdg.configFile."autostart/steam.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Steam
    Icon=steam
    Exec=sh -c 'nm-online -q -t 60; exec steam -silent'
    X-KDE-AutostartPhase=2
  '';
  xdg.configFile."autostart/discord.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Discord
    Icon=discord
    Exec=sh -c 'nm-online -q -t 60; exec Discord --start-minimized'
    X-KDE-AutostartPhase=2
  '';

  # Custom Plasma widgets. Linked to the repo copy (not the Nix store) so edits apply without a rebuild.
  home.file.".local/share/plasma/plasmoids/com.adam.tailscaletoggle".source =
    config.lib.file.mkOutOfStoreSymlink "/home/adam/nixos/plasma/plasmoids/com.adam.tailscaletoggle";
  home.file.".local/share/plasma/plasmoids/com.adam.nixosstatus".source =
    config.lib.file.mkOutOfStoreSymlink "/home/adam/nixos/plasma/plasmoids/com.adam.nixosstatus";
  home.file.".local/share/plasma/plasmoids/com.adam.separator".source =
    config.lib.file.mkOutOfStoreSymlink "/home/adam/nixos/plasma/plasmoids/com.adam.separator";

  # Auto-load a project's dev shell when you cd into it (needs a .envrc with `use flake`)
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Same rule as system.stateVersion: don't change after first install.
  home.stateVersion = "26.05";
}
