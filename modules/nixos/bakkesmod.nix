# BakkesMod for Rocket League (Steam, Proton). Since Rocket League's EAC update (April 2026)
# BakkesMod only works in the "Anti-Cheat Disabled" launch option, which runs RocketLeague.exe
# instead of RocketLeague_EAC.exe. Set Rocket League's Steam launch options to
# `rl-bakkes %command%`: it starts BakkesMod in the game's prefix only for that option, and
# execs the normal EAC launch untouched, so BakkesMod never runs alongside anti-cheat.
# BakkesMod itself is installed into the prefix once with protontricks-launch; it updates itself.
{ config, pkgs, ... }:

let
  rl-bakkes = pkgs.writeShellApplication {
    name = "rl-bakkes";
    runtimeInputs = [
      config.programs.steam.protontricks.package
      pkgs.procps
    ];
    text = ''
      no_eac=false
      for arg in "$@"; do
        case "$arg" in
          */Binaries/Win64/RocketLeague.exe) no_eac=true ;;
        esac
      done

      prefix="''${STEAM_COMPAT_DATA_PATH:-$HOME/.local/share/Steam/steamapps/compatdata/252950}/pfx"
      bakkes="$prefix/drive_c/Program Files/BakkesMod/BakkesMod.exe"

      if [[ $no_eac != true ]]; then
        exec "$@"
      fi
      if [[ ! -f $bakkes ]]; then
        echo "rl-bakkes: BakkesMod is not installed in $prefix, starting the game without it" >&2
        exec "$@"
      fi

      "$@" &
      game=$!

      # Start BakkesMod once the game process exists, so the two don't race to start the
      # prefix's wineserver. Wine sets comm to the exe name, cut to 15 characters.
      for _ in $(seq 120); do
        pgrep -x RocketLeague.ex >/dev/null && break
        kill -0 "$game" 2>/dev/null || break
        sleep 1
      done
      if pgrep -x RocketLeague.ex >/dev/null; then
        protontricks-launch --no-term --appid 252950 "$bakkes" \
          >"''${XDG_RUNTIME_DIR:-/tmp}/rl-bakkes.log" 2>&1 &
      fi

      status=0
      wait "$game" || status=$?
      # Steam counts the game as running until every child exits, BakkesMod included.
      pkill -x BakkesMod.exe || true
      wait || true
      exit "$status"
    '';
  };
in
{
  programs.steam.protontricks.enable = true;
  environment.systemPackages = [ rl-bakkes ];
}
