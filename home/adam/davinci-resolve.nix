# DaVinci Resolve launcher that keeps it out of the Global Menu (the appMenu widget in the
# top panel). With Global Menu on Wayland, Resolve's shortcuts stop working (Space, J/K/L)
# and it holds a stuck XWayland keyboard grab that blocks KWin's Alt+Tab and Print Screen
# (https://bugs.kde.org/show_bug.cgi?id=500692, unfixed). Resolve's bundled Qt 5 only uses
# the global menu if com.canonical.AppMenu.Registrar (kded6's appmenu module) exists when
# it first builds a menu bar, and caches that answer (qgenericunixthemes.cpp,
# isDBusGlobalMenuAvailable). So the module is unloaded until Resolve's first real window
# is up, then reloaded for every other app; Resolve keeps its menus in its own window.
{ pkgs, ... }:

let
  launcher = pkgs.writeShellApplication {
    name = "davinci-resolve-no-globalmenu";
    runtimeInputs = [
      pkgs.systemd # busctl
      pkgs.kdotool
      pkgs.coreutils
    ];
    text = ''
      appmenu() {
        busctl --user call org.kde.kded6 /kded org.kde.kded6 "$1" s appmenu >/dev/null || true
      }

      appmenu unloadModule
      # Bring Global Menu back even if Resolve fails to start.
      trap 'appmenu loadModule' EXIT

      # The system package, not this launcher (which shadows its .desktop entry).
      /run/current-system/sw/bin/davinci-resolve "$@" &
      resolve=$!

      # The splash comes first; Project Manager or the editor means the menus are built.
      for _ in $(seq 120); do
        kill -0 "$resolve" 2>/dev/null || break
        if [ -n "$(kdotool search --name '^(Project Manager|DaVinci Resolve - )' 2>/dev/null)" ]; then
          break
        fi
        sleep 1
      done

      appmenu loadModule
      trap - EXIT
      wait "$resolve"
    '';
  };
in
{
  home.packages = [ launcher ];

  # Same file name as the package's entry, so it replaces it in the launcher and menus.
  xdg.desktopEntries.davinci-resolve = {
    name = "Davinci Resolve";
    genericName = "Video Editor";
    comment = "Professional video editing, color, effects and audio post-processing";
    settings.StartupWMClass = "resolve";
    exec = "${launcher}/bin/davinci-resolve-no-globalmenu %U";
    icon = "davinci-resolve";
    categories = [
      "AudioVideo"
      "AudioVideoEditing"
      "Video"
      "Graphics"
    ];
  };
}
