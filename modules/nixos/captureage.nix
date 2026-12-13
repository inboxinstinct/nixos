# CaptureAge (spectator and replay overlay) for Age of Empires II: DE (Steam, Proton). Set
# AoE2's Steam launch options to `aoe2-captureage %command%`: it starts CaptureAge alongside
# the game and closes it when the game exits.
# CaptureAge itself is installed into the prefix once with
# `protontricks-launch --appid 813780 CaptureAgeSetup.exe`; it updates itself.
{ pkgs, ... }:

let
  # CaptureAge reads the game's memory, so it has to share the game's wineserver, which lives
  # inside Steam's pressure-vessel container: started from outside it gets its own server and
  # never sees the game. Running this batch file in place of the game starts both inside
  # Proton's session. %1 is the game's Windows path.
  # --in-process-gpu: Chromium's separate GPU process can't create a D3D11 swap chain for a
  # window owned by another process under Wine, so it falls back to software compositing and
  # the game view (a shared GPU texture) stays grey. github.com/aoe2ct/cade-linux-installer/issues/3
  launchBat = pkgs.writeText "aoe2-captureage.bat" ''
    @echo off
    start "" "C:\users\steamuser\AppData\Local\Programs\CaptureAge\CaptureAge.exe" --in-process-gpu
    cd /d "%~dp1"
    %*
    taskkill /f /im CaptureAge.exe >nul 2>&1
  '';

  aoe2-captureage = pkgs.writeShellApplication {
    name = "aoe2-captureage";
    text = ''
      prefix="''${STEAM_COMPAT_DATA_PATH:-$HOME/.local/share/Steam/steamapps/compatdata/813780}/pfx"
      bat="$prefix/drive_c/aoe2-captureage.bat"

      if [[ ! -f "$prefix/drive_c/users/steamuser/AppData/Local/Programs/CaptureAge/CaptureAge.exe" ]]; then
        echo "aoe2-captureage: CaptureAge is not installed in $prefix, starting the game without it" >&2
        exec "$@"
      fi

      args=()
      for arg in "$@"; do
        case "$arg" in
          */AoE2DE/AoE2DE_s.exe) args+=("$bat" "Z:''${arg//\//\\}") ;;
          *) args+=("$arg") ;;
        esac
      done

      # Copied rather than referenced as Z:/nix/store/…, which the game's container may not see.
      install -m 644 ${launchBat} "$bat"
      exec "''${args[@]}"
    '';
  };
in
{
  programs.steam.protontricks.enable = true;
  environment.systemPackages = [ aoe2-captureage ];
}
