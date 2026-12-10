---
paths:
  - "home/adam/plasma/**"
  - "modules/nixos/desktop.nix"
---

# Plasma, KWin and panel widgets

- Panel button widgets put their UI in `fullRepresentation` with
  `preferredRepresentation: fullRepresentation` (like Show Desktop). Start from a working
  upstream widget; debug with `console.log` and `QT_LOGGING_RULES`, not guesses.
- Before writing a widget's config, read its `contents/config/main.xml` for the real groups and
  keys (e.g. `application-title-bar` reads `Appearance`, not `General`).
- Before changing KWin behaviour, read the whole code path in the source, including exemptions:
  KWin gives privileged clients like plasmashell always-valid activation tokens, so no focus
  stealing prevention level stops Plasma's own popups.
- `rebuild` doesn't make KWin reload `kwinrc`. Check the live value (KWin `supportInformation`)
  before asking Adam to test.
- New plasma-manager `hotkeys.commands` shortcuts only load into kglobalaccel at login. Check
  `busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel allComponents`
  lists the component; if not, Adam has to log out and back in.
- Screen dimming state lives in KWin's output state (`kscreen-doctor -o`), not PowerDevil:
  restarting PowerDevil doesn't undim. Find which process holds a state before proposing a fix,
  and re-check the value afterwards.
