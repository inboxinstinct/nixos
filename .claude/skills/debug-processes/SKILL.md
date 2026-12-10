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
- A throwaway `--user-data-dir` doesn't isolate an app from the rest of `$HOME`. On a fresh
  profile apps register themselves as URL handlers, and Claude Desktop replaced Home Manager's
  `~/.config/mimeapps.list` link with a plain file. Before a test launch, note the state of
  files the app may touch; afterwards check `ls -la` on them (`~/.config/mimeapps.list`,
  autostart entries) and restore anything changed, preferably by re-running Home Manager.
