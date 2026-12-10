---
paths:
  - "home/adam/autostart.nix"
---

# Login autostart

- Session restore is off. Declare every app that starts at login here
  (`xdg.configFile."autostart/…"`), with explicit readiness waits.
- Tray apps wait for the network *and* the tray host: `IsStatusNotifierHostRegistered` on
  `org.kde.StatusNotifierWatcher` is `true`. The watcher name alone isn't enough: kded owns it
  before plasmashell exists.
- Put multi-step waits in a `pkgs.writeShellApplication` (shellchecked at build), not inline
  `sh -c` in `Exec=`.
