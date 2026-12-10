---
paths:
  - "home/adam/clips.nix"
  - "home/adam/davinci-resolve.nix"
---

# Clips and DaVinci Resolve

- A track showing in an app isn't proof it decodes. Before choosing a format, check the app's
  own log for each candidate (Resolve: `~/.local/share/DaVinciResolve/logs/ResolveDebug.txt`).
  Resolve decodes FLAC clip audio; it can't decode PCM in MKV.
