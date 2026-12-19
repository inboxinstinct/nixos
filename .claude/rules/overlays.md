---
paths:
  - "overlays/**"
  - "pkgs/**"
---

# Overriding packages

- To use the overridden values inside an override, use the two-argument form
  `overrideAttrs (finalAttrs: prevAttrs: { … })`. The one-argument form's argument is the
  *old* attributes, whatever it's named, so a new `src` URL built from its `version` still
  fetches the old version (and fails on the new hash).

# Packaging (pkgs/)

- Keep upstream's test suite on. When tests fail in the build sandbox, fix the environment
  first: tools in `nativeCheckInputs`, a writable `HOME` in `preCheck`, store paths patched
  into test-only code that clears the environment or hardcodes `/usr/bin` / `/bin`. Skip
  only tests that need the host, each with a comment saying why.
- Apps that expect a writable checkout (logs, state beside the code) get a symlink in the
  store to a per-user directory passed in by `.override` from Home Manager, created by the
  wrapper. Secrets they need are generated at activation, never put in the store.
