---
name: verify-live-change
description: Checks that a config change is actually live on Adam's running NixOS/Plasma session before he is asked to test it. Use after a rebuild/switch, before telling Adam to try a new service, shortcut, setting, autostart or fix, and when a change "didn't work" after rebuild.
---

# Is the change live?

`nh os switch` activates the new system, but the running session doesn't pick up everything.
Check the live state for the kind of change, and tell Adam exactly what still needs a restart
or re-login.

| Change | What doesn't happen on switch | Check / fix |
|---|---|---|
| New systemd **user** unit (`WantedBy=graphical-session.target`) | It isn't started until next login | `systemctl --user start <unit>` once, then `systemctl --user status <unit>` and confirm it's listening/working |
| Global shortcut (plasma-manager `hotkeys.commands`, `shortcuts`) | kglobalaccel (in KWin) loads new components only at login | `busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel allComponents` must list it; if not, Adam logs out and back in |
| `kwinrc` setting | KWin doesn't reload it | Read the live value from KWin's `supportInformation` |
| A running app's package (e.g. Claude Desktop, Discord) | The old store path keeps running | Compare the process's path (`ps -o args -p <pid>`) with the new one; Adam restarts the app |
| A fix for a stuck state | Restarting a helper may not reset state held elsewhere | Find which process holds the state, apply the fix, then re-read the value |

Only say a change is ready for testing after the check passes. If a check needs Adam's
action (password, re-login, restarting an app he's using), say so plainly.
