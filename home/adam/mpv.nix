# mpv: minimal video player (keyboard-driven, plays almost anything via ffmpeg).
{
  programs.mpv = {
    enable = true;
    config = {
      # Decode on the RX 7900 (VA-API) where it's known to be safe; falls back to CPU.
      hwdec = "auto-safe";
      # Stay on the last frame at the end instead of closing the window.
      keep-open = true;
    };
  };
}
