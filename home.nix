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
      ls = "eza --icons --group-directories-first";
      ll = "eza -lah --icons --git --group-directories-first";
      tree = "eza --tree --icons";
      cat = "bat --paging=never";
      rebuild = "nh os switch";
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

  programs.starship = {
    enable = true;
    settings = {
      add_newline = true;
      format = "$os$directory$git_branch$git_status$nix_shell$cmd_duration$line_break$character";
      os = {
        disabled = false;
        style = "bold blue";
        symbols.NixOS = " ";
      };
      directory = {
        style = "bold cyan";
        truncation_length = 3;
        truncate_to_repo = true;
      };
      git_branch = {
        symbol = " ";
        style = "bold purple";
      };
      git_status.style = "bold yellow";
      nix_shell = {
        symbol = " ";
        format = "via [$symbol$state]($style) ";
      };
      cmd_duration = {
        min_time = 2000;
        format = "took [$duration]($style) ";
      };
      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
      };
    };
  };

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
