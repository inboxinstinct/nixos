---
paths:
  - "flake.nix"
  - "statix.toml"
---

# Flake checks

- Sandboxed formatters can't write temp files into the read-only store: run them on a writable
  copy of `${self}`. Otherwise a misformatted file fails with "permission denied", and a clean
  one passes for the wrong reason.
- After changing a check, break a file on purpose and confirm the check fails with the right
  error.
