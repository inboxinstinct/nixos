---
paths:
  - "home/adam/**"
---

# Home Manager activation scripts

- Test one before switching by extracting it
  (`nix eval --raw .#nixosConfigurations.nixos.config.home-manager.users.adam.home.activation.<name>.data`),
  rewriting every real path in it to the scratchpad, and checking that no `/home/adam` path
  is left (`grep` must find none) before running it. `lib.escapeShellArg` leaves simple
  paths unquoted, so match the path itself, not a quoted form.
- Run it twice (the second run must change nothing), once with `DRY_RUN=1`, and once after
  breaking the state it manages.
