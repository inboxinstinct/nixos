# Default applications for file types and URL schemes (~/.config/mimeapps.list).
# Home Manager owns the file, so a GUI "set as default" won't stick: change it here.
# The browser and app-link entries carry over what apps had written there by hand.
let
  browser = "google-chrome.desktop";
  spreadsheet = "org.gnumeric.gnumeric.desktop";
in
{
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "x-scheme-handler/http" = browser;
      "x-scheme-handler/https" = browser;
      "text/html" = browser;
      "x-scheme-handler/slack" = "slack.desktop";
      "x-scheme-handler/claude" = "com.anthropic.Claude.desktop";
      "x-scheme-handler/codex" = "chatgpt.desktop";
      "text/csv" = spreadsheet;
      "text/tab-separated-values" = spreadsheet;
    };
  };

  # Apps that register a URL handler (Claude Desktop on a fresh profile) replace the symlink
  # with a plain file. The backup that HM then makes collided with an older .hm-backup and
  # failed home-manager-adam, so replace the file outright: this config is the source of truth.
  xdg.configFile."mimeapps.list".force = true;
  xdg.dataFile."applications/mimeapps.list".force = true;
}
