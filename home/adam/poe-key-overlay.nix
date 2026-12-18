# Path of Exile 2 combo key overlay (pkgs/poe-key-overlay). Off by default; Meta+Shift+K or
# "PoE Key Overlay" in the launcher turns it on and off (poe-key-overlay-toggle).
{
  config,
  lib,
  pkgs,
  ...
}:

{
  # No [Install]: it runs only when toggled on, and stops with the session.
  systemd.user.services.poe-key-overlay = {
    Unit = {
      Description = "PoE combo key overlay";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = lib.getExe pkgs.poe-key-overlay;
      Restart = "on-failure";
    };
  };

  # The combos change with the build, so they live in the PoE plan repo and stay editable;
  # the overlay reloads the file when it changes.
  xdg.configFile."poe-key-overlay/combos.json".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Documents/poe2/overlay-combos.json";

  programs.plasma.hotkeys.commands.poe-key-overlay = {
    name = "Toggle PoE key overlay";
    key = "Meta+Shift+K";
    command = lib.getExe' pkgs.poe-key-overlay "poe-key-overlay-toggle";
  };
}
