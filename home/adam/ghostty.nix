{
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
}
