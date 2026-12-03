# Working on this NixOS config

Adam's single-host NixOS flake (`nixosConfigurations.nixos`), KDE Plasma 6 on Wayland.
`/etc/nixos` is a symlink to this repo. Private GitHub repo `inboxinstinct/nixos`, branch `main`.

## Rules (from Adam, standing)

1. **Be as idiomatic as possible, and work like a Nix power user.** Every change to this
   machine goes through the Nix config: NixOS options, Home Manager options, or plasma-manager
   options, in that order of preference. Raw files (`home.file`, `xdg.configFile`) only when no
   module option exists. No imperative changes (`kwriteconfig6`, Plasma scripting,
   `systemctl enable`, `nix-env`, hand-placed files) except as a throwaway experiment that is
   then written into the config and verified.
2. **Read the source before writing config.** Look up option names and semantics in the module
   source or option docs (nixpkgs, Home Manager, plasma-manager, the upstream project) and
   study a working upstream example. Don't guess names, groups, or conventions.
3. **Record every mistake** in the log below, with the lesson, so it isn't repeated.

## How changes are made here

- Files: `flake.nix` (inputs, overlays), `configuration.nix` (system), `home.nix` (user
  shell/apps), `plasma.nix` (KDE desktop via plasma-manager). Keep that split.
- New flake inputs get `inputs.nixpkgs.follows = "nixpkgs"` (and `home-manager.follows`
  where relevant). Pin to a release tag when upstream has them.
- Comments explain *why* (the problem a setting solves), not what.
- Workflow: edit, `nix flake lock` if inputs changed, then `git add -A`, then
  `nix build .#nixosConfigurations.nixos.config.system.build.toplevel --no-link` (test build),
  then commit. Adam runs `rebuild` (`nh os switch`) because sudo needs his password.
  Push only when Adam asks or has approved the change working.
- No `Co-Authored-By` or other Claude attribution in commits or PRs (also turned off in
  `.claude/settings.json`). Commits are Adam's.
- A test build proves the config evaluates, not that it works. Verify behaviour after the
  switch (logs, `coredumpctl`, cropped screenshots).
- Panels are owned by plasma-manager: change them in `plasma.nix`, never in the GUI or by script.

## Mistake log

| Mistake | Lesson |
|---|---|
| Set the same attribute twice in one file (`boot.loader.systemd-boot.enable`, `home.file`), which fails evaluation | One definition per attribute per file: merge into a single attrset (`//` or one `{ }`). `mkForce` is for overriding another module, not your own file. |
| Hand-placed a symlink where Home Manager later managed the same path, and the `home-manager-adam` unit failed ("would be clobbered") | Never create files in `$HOME` that HM will own. Let HM create them; for live-editable files use `config.lib.file.mkOutOfStoreSymlink`. |
| `git add` before `nix flake lock`, committing a stale `flake.lock` | Lock first, then stage, then build, then commit. Check `git status` is clean afterwards. |
| Panel widget UI in `compactRepresentation` with `preferredRepresentation: compactRepresentation`: rendered nothing, and I guessed through several fixes | Panel button widgets put their UI in `fullRepresentation` with `preferredRepresentation: fullRepresentation` (like Show Desktop). Find a working upstream widget first, then debug with `console.log` and `QT_LOGGING_RULES`, not guesses. |
| Wrote widget config to the `General` group when `application-title-bar` reads `Appearance` | Check the widget's `contents/config/main.xml` for its groups and keys. |
| Nerd Font icons pasted through the editor came out as plain spaces | Insert private-use glyphs as raw UTF-8 bytes (`printf '\xef\x8c\x93'`) and verify with `od -c`. |
| Complex `sed` substitutions silently matched nothing | Use the Edit tool for anything with quotes or special characters, and confirm the change landed. |
| Took full-screen screenshots that captured private windows (Discord DMs) | Screenshot only the region needed (crop immediately) and delete the full capture. Never grab the active window blind. |
| Gave Steam UI steps from memory ("Enable Steam Play for all titles") that no longer exist | Verify current UI or behaviour before giving steps; say when unsure. |
| Referred to disks by `/dev/nvme0n1` names, which swapped between boots | Identify disks by label, UUID, or model (`/dev/disk/by-*`), never by kernel name. |
| Assumed a single network wait covered login ordering, and relied on KDE session restore launching apps | Declare autostart in the config (`xdg.configFile."autostart/…"`) with explicit readiness waits; session restore is off. |
| Masked DrKonqi with Home Manager `/dev/null` symlinks in `~/.config/systemd/user`, missing its system-level `drkonqi-coredump-processor@` (which then failed on every crash) | To disable units a package ships, set `systemd.services.<name>.enable = false` / `systemd.user.<type>.<name>.enable = false` in NixOS: it masks them properly, system and user. Check `lib/systemd/system` and `share/systemd/user` in the package for every unit before deciding. |
| Autostart waited for the network, then for the `org.kde.StatusNotifierWatcher` name. kded owns that before plasmashell exists, so Discord still started minimized with no tray and segfaulted | Tray apps at login wait for the network and the tray *host*: `IsStatusNotifierHostRegistered` on the watcher is `true`. Put multi-step waits in a `pkgs.writeShellApplication` (shellchecked at build), not inline `sh -c` in `Exec=`. |
| Read `coredumpctl list` times as crash times and concluded Discord ran ~1 min | The list shows when the dump was *stored*; large dumps take a minute. The crash time is `Timestamp:` in `coredumpctl info <pid>`. |
| `pgrep -f Discord-wrapped` matched my own shell command, so I reported Discord "running" when it had crashed | Use `pgrep -x <comm>` (exact process name) or check the unit with `systemctl --user status`. |
| `pgrep -x Discord` found nothing, so I twice told Adam Discord was closed while it ran (Nix wraps it as `.Discord-wrapped`), and he cleared its cache under a live process | Get the real comm first (`ps -eo pid,comm`, it's cut to 15 chars) before trusting an empty `pgrep -x`; Nix-wrapped binaries are `.<name>-wrapped`. |
| Read `${PIPESTATUS[0]}` after an `&&` chain had already stopped at a failing `grep`, and reported a build failure that never ran | Run the build as its own command and show its real tail; don't chain verification greps in front of it. |
| keyd bound Ctrl+middle-click to `M-g` (no Ctrl), so keyd had to drop the held Ctrl mid-chord; it raced with KWin and the bind worked only sometimes | In a keyd modifier layer, emit chords that *keep* that modifier (`C-M-g`) and bind that chord in KWin, instead of outputs that need the held key released. |
| Gave "open the Sunshine web UI" as the step after `rebuild`; it refused to connect because the new user unit (`WantedBy=graphical-session.target`) hadn't started | `nh os switch` doesn't start *new* user units in the running session; they start at next login. After adding one, start it once with `systemctl --user start <unit>` and check it's listening before giving next steps. |
| Screen stuck at KWin `dimming to 30%` after resume; told Adam `systemctl --user restart plasma-powerdevil` would fix it. It didn't: the dimming multiplier lives in KWin's output state, and a fresh PowerDevil assumes it's undimmed so never resets it | Find out which process holds the state before giving a fix (here, `kscreen-doctor -o` → libkscreen `output->dimming()` → KWin), and re-check the value after the fix before calling it done. |
| Made `mac-audio on/off` call `roc-vad device enable/disable` on the Mac without ever running those commands. Their first use hung the roc-vad driver inside coreaudiod, froze the Mac's audio, and the Roc bridge was abandoned | Run every command a toggle or script uses, in both directions and more than once, before handing it over. Be most careful with anything that touches another machine's audio, drivers, or system services, which Adam then has to recover by hand. |
| Ran `qdbus org.kde.Shutdown /Shutdown` just to list its methods. That D-Bus-activated an idle plasma-shutdown, and every later Log Out quit with "org.kde.Shutdown already registered" | Calling or introspecting a D-Bus name starts it if it's activatable. To inspect a service, read its interface XML or `.service` file, or check `busctl --user list --activatable`; only call names that are already running (`busctl --user status <name>` doesn't activate). |
