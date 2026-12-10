---
paths:
  - "modules/nixos/bakkesmod.nix"
  - "modules/nixos/gaming.nix"
---

# Proton helpers

- A Windows helper that must see a Proton game's processes has to start inside the game's own
  Proton session (a `.bat` run in place of the game exe). Started from outside, even with
  `protontricks-launch`, it gets its own wineserver: the game's lives in Steam's
  pressure-vessel container with its own `/tmp`. Check the socket under `/tmp/.wine-$UID`
  before assuming two Wine programs share one.
