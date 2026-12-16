---
name: debug-processes
description: Reliable ways to tell whether an app is running, when and why it crashed, and what a test run did, on Adam's NixOS machine. Use when investigating crashes or coredumps, checking if a process is running or closed, reading logs, or after launching anything as a test.
---

# Processes, crashes and logs

## Is it running?
- Nix wraps binaries as `.<name>-wrapped`, and `comm` is cut to 15 characters. Get the real
  name first with `ps -eo pid,comm,args`, then use `pgrep -x <comm>`. An empty `pgrep -x Discord`
  doesn't mean Discord is closed.
- Don't use `pgrep -f`: it matches your own shell command. For services, use
  `systemctl --user status <unit>`.
- Before telling Adam something is closed (e.g. so he can clear its cache), confirm it with both.

## When did it crash?
- `coredumpctl list` shows when a dump was *stored*; large dumps take a minute. The crash time
  is `Timestamp:` in `coredumpctl info <pid>`.
- `coredumpctl info <pid>` also gives `Command Line` and the `User Unit` that started it. Use
  them to find who launched a crashing process before blaming the app named in the dump.
- Known noise: each Claude Desktop launch runs `plasmashell --version` without a display, which
  aborts and leaves a plasmashell coredump. The real plasmashell is unaffected.

## After a test run
- Check `coredumpctl list --since <start time>` and `journalctl --user --since <start>` for the
  whole run, not just the program's own output.
- Say which crashes, windows or other side effects your own test caused.
- A test launch that opens a window on Adam's screen needs a warning first.
- Anything that plays sound needs a warning first too: he may be on a call. Before playing a
  generated file, measure its peak with the `od` pipeline below and confirm it's the level you
  meant. Better still, test with digital silence or a stream no sink plays.
- To tell whether a stream carries audio without listening, record 2 s and take the peak:
  `pw-record --target <node.name> --raw --format s16 --rate 48000 --channels 2 f.raw` (kill it
  after 2 s), then `od -An -v -td2 -w2 f.raw | awk '{v=$1<0?-$1:$1; if(v>m)m=v} END{print m+0}'`,
  and delete the file. Pass `-P '{ stream.capture.sink = true }'` to read a sink's monitor. Leave it
  off for a source (mic): with it set, a live mic reads 0. Peak 0 means digital silence.
- A stream that is linked and reads 100% in `wpctl get-volume` can still be silent: wpctl shows
  `channelVolumes`, not the master `volume` prop. Read both with `pw-cli e <id> Props`. WirePlumber
  restores both per `application.name` from `~/.local/state/wireplumber/stream-properties`, and
  every Electron app's playback is named `Chromium`. Fix a live stream with
  `pw-cli s <id> Props '{ volume: 1.0 }'`; WirePlumber saves the new value.
- A throwaway `--user-data-dir` doesn't isolate an app from the rest of `$HOME`. On a fresh
  profile apps register themselves as URL handlers, and Claude Desktop replaced Home Manager's
  `~/.config/mimeapps.list` link with a plain file. Before a test launch, note the state of
  files the app may touch; afterwards check `ls -la` on them (`~/.config/mimeapps.list`,
  autostart entries) and restore anything changed, preferably by re-running Home Manager.
