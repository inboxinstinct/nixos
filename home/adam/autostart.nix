# Login autostart. KDE session restore is off (empty session), so only these start, each
# through start-after-session:
# - the network must be up: Steam quits if it can't reach its update servers;
# - plasmashell's tray *host* must be registered: Discord segfaulted 1 s after starting
#   minimized at login. The StatusNotifierWatcher name alone isn't enough; kded registers it
#   before plasmashell exists, so wait for IsStatusNotifierHostRegistered instead.
{ lib, pkgs, ... }:

let
  startAfterSession = pkgs.writeShellApplication {
    name = "start-after-session";
    runtimeInputs = [
      pkgs.networkmanager
      pkgs.systemd
      pkgs.coreutils
    ];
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
{
  xdg.configFile =
    autostart "Steam" "steam" "steam -silent"
    // autostart "Discord" "discord" "Discord --start-minimized"
    # Leave the "autostart" toggle in Discover's settings off: it would link a second
    # entry (discover_overlay.desktop) into this directory.
    // autostart "Discover" "discover-overlay" "discover-overlay";
}
