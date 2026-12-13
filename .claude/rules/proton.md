---
paths:
  - "modules/nixos/bakkesmod.nix"
  - "modules/nixos/captureage.nix"
  - "modules/nixos/gaming.nix"
---

# Proton helpers

- A Windows helper that must see a Proton game's processes has to start inside the game's own
  Proton session (a `.bat` run in place of the game exe). Started from outside, even with
  `protontricks-launch`, it gets its own wineserver: the game's lives in Steam's
  pressure-vessel container with its own `/tmp`. Check the socket under `/tmp/.wine-$UID`
  before assuming two Wine programs share one.
- Electron/Chromium apps under Proton need `--in-process-gpu`: the separate GPU process can't
  create a D3D11 swap chain for another process's window, so Chromium silently falls back to
  software compositing (shared GPU textures fail, views go blank or grey). A second
  `--type=gpu-process` with `--use-gl=disabled` is the sign.
- Before changing a Proton prefix to fix a helper, search the helper's Linux installer repos'
  issue trackers (`gh issue list --repo … --state all`) for the exact error text.
- `protontricks` runs inside bwrap: its working directory must exist there, so `cd ~` first
  (the scratchpad isn't mounted), and give `protontricks-launch` a Linux path to the exe.
