---
name: drive-desktop-apps
description: How to operate GUI apps on Adam's Plasma desktop with the computer-use-linux MCP tools without hanging or getting wrong results, with Kdenlive specifics. Use when clicking through an app's UI, opening dialogs, importing media or building a timeline in Kdenlive.
---

# Driving desktop apps (computer-use-linux)

## Dialogs

- Open anything that shows a modal dialog (Settings, Project Settings, file pickers, Save)
  with a pointer click (`click` with x/y, `relative=true`) or a keyboard shortcut, never with
  `perform_action` or an `element_index` click. An AT-SPI action on a menu item that opens a
  modal dialog does not return until the dialog closes, so the turn hangs.
- In KDE file dialogs, click the Name field before typing (focus starts elsewhere), then type
  an absolute folder path + Enter, or quoted names (`"a.mkv" "b.mkv"`) for several files.
- Escape in a dialog is Cancel; on a combo box's popup it can close the whole dialog.
- Dialogs stacked at the same spot swallow clicks meant for the one underneath: close them
  one at a time by window id (`press_key` Escape to each).
- After `list_windows`, re-read window ids: dialogs get new ids every time they open.

## Screenshots

- Capture a window (`window_id`), not the full screen. A full-screen grab shows private
  windows; if one was taken, delete its file under the session's tool-results directory.

## Kdenlive

- Import with the Project Bin's + button. Into an empty timeline, each clip whose size or
  frame rate differs from the project asks to switch the project profile: answer Cancel to
  keep the project's profile.
- Multi-stream clips (the game clips have 5 audio streams): each audio track's target box (left
  edge of the track header) picks the stream it receives. Kdenlive restores a clip's last
  stream mapping when the clip is selected in the bin, and again when its proxy finishes, so
  set A1..An to streams 1..n after selecting the clip, read the numbers back, then insert.
  The stream menu can extend past the window bottom: Up then Enter picks its last entry.
- Insert at the playhead with V. Home/End jump between clip boundaries, not to the timeline
  end: type the end timecode into the Project Monitor's position field instead.
- Proxies: Project Settings > Proxy. Kdenlive's x264-vaapi-scale profile fails with this
  ffmpeg (trailing hwupload); x264-vaapi works. New-project defaults come from
  home/adam/kdenlive.nix.
