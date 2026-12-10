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
