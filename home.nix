# User-level config for adam, managed by Home Manager.
# Options: https://home-manager-options.extranix.com

{ pkgs, ... }:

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
      ll = "ls -lah";
      rebuild = "nh os switch";
    };
  };

  programs.starship.enable = true;

  programs.ghostty = {
    enable = true;
    enableBashIntegration = true;
    settings = {
      theme = "Breeze"; # matches KDE Breeze Dark
      font-family = "JetBrains Mono";
      font-size = 11;
      background-opacity = 0.9;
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

  # Auto-load a project's dev shell when you cd into it (needs a .envrc with `use flake`)
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Same rule as system.stateVersion: don't change after first install.
  home.stateVersion = "26.05";
}
