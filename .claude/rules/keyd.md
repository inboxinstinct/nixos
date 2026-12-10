---
paths:
  - "modules/nixos/keyd.nix"
---

# keyd

- In a modifier layer, emit chords that keep that modifier (`C-M-g` in the `control` layer)
  and bind that chord in KWin. An output that needs the held key released (`M-g`) races with
  KWin and works only sometimes.
