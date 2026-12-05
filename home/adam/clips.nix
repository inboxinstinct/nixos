# Game clips, like AMD Adrenaline's Instant Replay on Windows: gpu-screen-recorder keeps the
# last 2 minutes in RAM, Ctrl+Alt+S saves them, and clip-saved files the clip as
# Clips/<Game>/<Game>_replay_YYYY.MM.DD-HH.MM.mkv on the HD drive (modules/nixos/storage.nix),
# continuing the folders Adrenaline made. The gsr-kms-server capability wrapper comes from
# programs.gpu-screen-recorder in modules/nixos/gaming.nix.
{
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  drive = "/mnt/hd";
  clipsDir = "${drive}/Clips";
  # Window size that counts as "a game" for non-Steam windows: fullscreen on the monitor.
  screenSize = "3440x1440";

  # The package as the NixOS module builds it, pointed at the setcap'd gsr-kms-server.
  gsr = osConfig.programs.gpu-screen-recorder.package.override {
    inherit (osConfig.security) wrapperDir;
  };

  # One audio track each, so they can be mixed separately in Resolve. Names are PipeWire
  # node names, matched case-insensitively, and apps that start later are picked up live.
  # Discord's call audio is its WebRTC engine's node, not "discord".
  separateApps = [
    "discord"
    "WEBRTC VoiceEngine"
    "spotify"
    "Google Chrome"
  ];
  tracks = [
    {
      title = "Game";
      source = lib.concatMapStringsSep "|" (app: "app-inverse:${app}") separateApps;
    }
    {
      title = "Discord";
      source = "app:discord|app:WEBRTC VoiceEngine";
    }
    {
      title = "Spotify";
      source = "app:spotify";
    }
    {
      title = "Chrome";
      source = "app:Google Chrome";
    }
    {
      title = "Mic";
      source = "default_input";
    }
  ];

  clipSaved = pkgs.writeShellApplication {
    name = "clip-saved";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnused
      pkgs.kdotool
      pkgs.ffmpeg-headless
      pkgs.libnotify
    ];
    text = ''
      file=$1 type=$2
      [ "$type" = replay ] || exit 0

      # The game is whatever has focus when the hotkey is pressed.
      class=$(kdotool getactivewindow getwindowclassname 2>/dev/null || true)
      title=$(kdotool getactivewindow getwindowname 2>/dev/null || true)
      size=$(kdotool getactivewindow getwindowgeometry 2>/dev/null | sed -n 's/^ *Geometry: //p')

      # Steam games: the store name from the app manifest (window titles are often messy).
      game=""
      if [[ $class =~ ^steam_app_([0-9]+)$ ]]; then
        id=''${BASH_REMATCH[1]}
        steam=$HOME/.local/share/Steam
        while read -r library; do
          manifest=$library/steamapps/appmanifest_$id.acf
          if [ -f "$manifest" ]; then
            game=$(sed -n 's/^\s*"name"\s*"\(.*\)"\s*$/\1/p' "$manifest" | head -n 1)
            break
          fi
        done < <(sed -n 's/^\s*"path"\s*"\(.*\)"\s*$/\1/p' "$steam/steamapps/libraryfolders.vdf" 2>/dev/null || echo "$steam")
      fi
      # Other fullscreen windows: the window title. Anything else is a desktop clip.
      if [ -z "$game" ] && [ "$size" = ${screenSize} ]; then
        game=$title
      fi
      # Folder-safe on NTFS: drop trademark signs and characters Windows forbids. The signs
      # are separate expressions, not a [™®©] class: in a C locale that matches single bytes
      # and would mangle other non-ASCII names.
      game=$(printf '%s' "$game" | sed 's/™//g; s/®//g; s/©//g; s/[<>:"\/\\|?*]//g; s/  */ /g; s/^ //; s/[ .]*$//')

      stamp=$(date +%Y.%m.%d-%H.%M)
      if [ -n "$game" ]; then
        dir="${clipsDir}/$game" base="''${game}_replay_$stamp"
      else
        dir="${clipsDir}" base="Replay_$stamp"
      fi
      mkdir -p "$dir"
      out="$dir/$base.mkv" n=1
      while [ -e "$out" ]; do
        out="$dir/''${base}_$(printf %02d "$n").mkv" n=$((n + 1))
      done

      # Video copied as is; audio re-encoded to FLAC (lossless). Resolve on Linux imported no
      # audio from the Opus clip and has no AAC decoder; PCM in MKV logged "Failed to decode
      # the audio samples", while FLAC in MKV imported all five tracks cleanly.
      # Also names each audio track for editors.
      if ffmpeg -hide_banner -loglevel error -i "$file" -map 0 -c:v copy -c:a flac \
          ${
            lib.concatImapStringsSep " " (
              i: t: "-metadata:s:a:${toString (i - 1)} title=${lib.escapeShellArg t.title}"
            ) tracks
          } \
          "$out"; then
        rm "$file"
        notify-send -a Clips -i media-record "Clip saved" "''${game:-Desktop}"
      else
        rm -f "$out"
        notify-send -a Clips -i dialog-error "Clip saved, but not filed" "Left at $file"
      fi
    '';
  };

  clipRecorder = pkgs.writeShellApplication {
    name = "clip-recorder";
    runtimeInputs = [ gsr ];
    text = ''
      # Constant frame rate: Resolve handles CFR far better than variable frame rate.
      # Constant quality (QP, ultra), not bitrate: at CBR 50 Mbps the AMD encoder averaged
      # ~35 Mbps and fast motion looked soft. The RAM buffer then varies, ~1-2 GB for 2 min.
      # AV1 is encoded on the RX 7900's VCN; free Resolve on Linux can't decode H.264/HEVC.
      # Audio is recorded as Opus (small in RAM) and turned into FLAC by clip-saved.
      # RDNA3's AV1 encoder only does widths divisible by 64, so 3440 is padded to 3456
      # with a black strip on the right (mesa#9185); crop 16 px right in Resolve.
      # H.264/HEVC avoid it but free Resolve on Linux can't open them.
      exec gpu-screen-recorder \
        -w screen -f 60 -fm cfr \
        -k av1 -bm qp -q ultra \
        -c mkv -r 120 \
        ${lib.concatMapStringsSep " " (t: "-a ${lib.escapeShellArg t.source}") tracks} \
        -sc ${lib.getExe clipSaved} \
        -o ${clipsDir}
    '';
  };
in
{
  systemd.user.services.clip-recorder = {
    Unit = {
      Description = "Replay buffer for game clips (gpu-screen-recorder)";
      PartOf = [ "graphical-session.target" ];
      After = [
        "graphical-session.target"
        "pipewire.service"
      ];
    };
    Service = {
      # Saving onto an empty mount point would hide clips on the root SSD. A user unit can't
      # depend on the system's mount unit, so check, and retry until the drive is there.
      ExecStartPre = "${pkgs.util-linux}/bin/mountpoint -q ${drive}";
      ExecStart = lib.getExe clipRecorder;
      Restart = "on-failure";
      RestartSec = 30;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # SIGUSR1 saves the replay. Only to the main process: gsr-kms-server, its child, would
  # die from it.
  programs.plasma.hotkeys.commands.save-clip = {
    name = "Save clip";
    key = "Ctrl+Alt+S";
    command = "systemctl --user kill --kill-whom=main --signal=SIGUSR1 clip-recorder.service";
  };
}
