# BakkesMod for Rocket League (Steam, Proton). Since Rocket League's EAC update (April 2026)
# BakkesMod only works in the "Anti-Cheat Disabled" launch option, which runs RocketLeague.exe
# instead of RocketLeague_EAC.exe. Set Rocket League's Steam launch options to
# `rl-bakkes %command%`: it starts BakkesMod only for that option, and execs the normal EAC
# launch untouched, so BakkesMod never runs alongside anti-cheat.
# BakkesMod itself is installed into the prefix once with protontricks-launch; it updates itself.
{ pkgs, ... }:

let
  # BakkesMod has to share the game's wineserver to see RocketLeague.exe. That server lives
  # inside Steam's pressure-vessel container, so a second launcher (protontricks-launch) gets
  # its own server and BakkesMod waits forever. Running this batch file in place of the game
  # starts both inside Proton's session. %1 is the game's Windows path.
  launchBat = pkgs.writeText "rl-bakkes.bat" ''
    @echo off
    start "" "C:\Program Files\BakkesMod\BakkesMod.exe"
    cd /d "%~dp1"
    %*
    taskkill /f /im BakkesMod.exe >nul 2>&1
  '';

  rl-bakkes = pkgs.writeShellApplication {
    name = "rl-bakkes";
    text = ''
      prefix="''${STEAM_COMPAT_DATA_PATH:-$HOME/.local/share/Steam/steamapps/compatdata/252950}/pfx"
      bat="$prefix/drive_c/rl-bakkes.bat"

      args=()
      no_eac=false
      for arg in "$@"; do
        case "$arg" in
          */Binaries/Win64/RocketLeague.exe)
            no_eac=true
            args+=("$bat" "Z:''${arg//\//\\}")
            ;;
          *) args+=("$arg") ;;
        esac
      done

      if [[ $no_eac != true ]]; then
        exec "$@"
      fi
      if [[ ! -f "$prefix/drive_c/Program Files/BakkesMod/BakkesMod.exe" ]]; then
        echo "rl-bakkes: BakkesMod is not installed in $prefix, starting the game without it" >&2
        exec "$@"
      fi

      # Copied rather than referenced as Z:/nix/store/…, which the game's container may not see.
      install -m 644 ${launchBat} "$bat"
      exec "''${args[@]}"
    '';
  };
in
{
  programs.steam.protontricks.enable = true;
  environment.systemPackages = [ rl-bakkes ];
}
