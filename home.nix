# User-level config for adam, managed by Home Manager.
# Options: https://home-manager-options.extranix.com

{ lib, pkgs, ... }:

{
  imports = [ ./plasma.nix ]; # KDE Plasma desktop, managed by plasma-manager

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

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false; # HM's old implicit defaults are deprecated; OpenSSH's own defaults are fine
    settings = {
      # `ssh mac`: the MacBook over Tailscale (macOS Remote Login, key in ~/.ssh/id_ed25519).
      # Tailscale SSH can't serve from the macOS app, so this is plain sshd with a key.
      mac = {
        HostName = "adams-macbook-pro";
        User = "adamv";
        IdentityFile = "~/.ssh/id_ed25519";
        IdentitiesOnly = true;
      };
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
      # Not "clipboard": right-click selects the word under the pointer (for the context
      # menu), and with "clipboard" that overwrote the system clipboard on every right-click.
      copy-on-select = true;
      confirm-close-surface = false;
      # Big enough for the fastfetch shown at shell start (logo + 30 lines, ~120 columns) and
      # the prompt; the default size scrolled the top of the logo off and cut the info lines.
      window-width = 122;
      window-height = 36;
    };
  };

  # Login autostart. KDE session restore is off (empty session), so only these start, each
  # through start-after-session:
  # - the network must be up: Steam quits if it can't reach its update servers;
  # - plasmashell's tray *host* must be registered: Discord segfaulted 1 s after starting
  #   minimized at login. The StatusNotifierWatcher name alone isn't enough; kded registers it
  #   before plasmashell exists, so wait for IsStatusNotifierHostRegistered instead.
  xdg.configFile =
    let
      startAfterSession = pkgs.writeShellApplication {
        name = "start-after-session";
        runtimeInputs = [ pkgs.networkmanager pkgs.systemd pkgs.coreutils ];
        text = ''
          nm-online -q -t 60 || true
          for _ in $(seq 60); do
            [ "$(busctl --user get-property org.kde.StatusNotifierWatcher /StatusNotifierWatcher \
                org.kde.StatusNotifierWatcher IsStatusNotifierHostRegistered 2>/dev/null)" = "b true" ] && break
            sleep 1
          done
          exec "$@"
        '';
      };
      autostart = name: icon: command: {
        "autostart/${lib.toLower name}.desktop".text = ''
          [Desktop Entry]
          Type=Application
          Name=${name}
          Icon=${icon}
          Exec=${lib.getExe startAfterSession} ${command}
          X-KDE-AutostartPhase=2
        '';
      };
    in
    autostart "Steam" "steam" "steam -silent"
    // autostart "Discord" "discord" "Discord --start-minimized";

  # Auto-load a project's dev shell when you cd into it (needs a .envrc with `use flake`)
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Same rule as system.stateVersion: don't change after first install.
  home.stateVersion = "26.05";
}
