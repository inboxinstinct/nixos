"""poe-key-overlay: a click-through HUD that lights up skill keys as you press them and walks
through combos step by step.

It draws a Wayland layer-shell surface (like Discover), so it stays above the game without
being part of it: it reads no game memory, sends no input and never touches the game's
window. Keypresses come from poe-key-tap, a system service that forwards only the skill keys.

Combos and key names are read from ~/.config/poe-key-overlay/combos.json (reloaded when the
file changes); DEFAULT_CONFIG below is used when that file is missing or broken.
"""

import json
import os
import socket
import sys
import time

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
import cairo  # noqa: E402
from gi.repository import GLib, Gtk, GtkLayerShell  # noqa: E402

SOCKET_PATH = os.environ.get("POE_KEY_TAP_SOCKET", "/run/poe-key-tap.sock")  # override for tests
CONFIG_PATH = os.path.join(
    os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")),
    "poe-key-overlay",
    "combos.json",
)
KEY_LABELS = {"lmb": "LMB", "mmb": "MMB", "rmb": "RMB"}
STEP_TIMEOUT = 6.0  # a combo resets if its next step doesn't come within this many seconds
DONE_SHOW = 1.2  # how long a finished combo stays lit
FLASH = 0.25  # how long a key lights up in the key bar

DEFAULT_CONFIG = {
    "position": {"edge": "right", "margin": 24},
    "keys": {
        "lmb": "Sword Slash",
        "mmb": "Bloodied Blade",
        "rmb": "Engage",
        "q": "Charged Slash",
        "e": "Rending Dash",
        "r": "Perforate",
        "t": "Blade Plunge",
        "f": "Slicing Winds",
    },
    "combos": [
        {"name": "Core loop", "steps": ["rmb", "rmb", "lmb", "f"]},
        {"name": "Pack", "steps": ["e", "rmb", "mmb", "q"]},
        {"name": "Rare / boss", "steps": ["rmb", "rmb", "mmb", "r", "lmb", "e"]},
        {"name": "Buried Blades", "steps": ["mmb", "t", "q"]},
    ],
}

CSS = b"""
window { background: transparent; }
.hud {
  background: rgba(28, 28, 31, 0.62);
  border-radius: 14px;
  padding: 8px 10px;
}
.title { font: 600 8pt Inter; color: rgba(255,255,255,0.55); }
.title.complete { color: rgba(48, 209, 88, 1); }
.status { font: 9pt Inter; color: rgba(255, 159, 10, 0.95); }
.chip {
  background: rgba(255,255,255,0.07);
  border: 1px solid rgba(255,255,255,0.10);
  border-radius: 8px;
  padding: 2px 6px;
  min-width: 26px;
}
.chip .key { font: 700 10pt Inter; color: rgba(255,255,255,0.75); }
.chip .skill { font: 8pt Inter; color: rgba(255,255,255,0.45); }
.chip.next { border-color: rgba(10, 132, 255, 0.95); background: rgba(10, 132, 255, 0.18); }
.chip.next .key { color: rgba(255,255,255,1); }
.chip.done { background: rgba(48, 209, 88, 0.30); border-color: rgba(48, 209, 88, 0.85); }
.chip.done .key, .chip.flash .key { color: rgba(255,255,255,1); }
.chip.flash { background: rgba(255, 214, 10, 0.40); border-color: rgba(255, 214, 10, 0.95); }
.arrow { font: 9pt Inter; color: rgba(255,255,255,0.30); }
"""


def load_config():
    try:
        with open(CONFIG_PATH) as f:
            cfg = json.load(f)
        if not isinstance(cfg.get("combos"), list):
            raise ValueError("no combos list")
        return {**DEFAULT_CONFIG, **cfg}
    except (OSError, ValueError) as e:
        if not isinstance(e, FileNotFoundError):
            print(f"poe-key-overlay: {CONFIG_PATH}: {e}; using built-in combos", file=sys.stderr)
        return DEFAULT_CONFIG


def config_mtime():
    try:
        return os.stat(CONFIG_PATH).st_mtime
    except OSError:
        return None


class Combo:
    """Tracks how far through one combo you are. Keys that aren't part of the combo are
    ignored. A key that is part of it but out of order falls back to the longest run of
    recent presses that still starts the combo, so a third Engage after "Engage, Engage"
    keeps you at step 3 instead of starting over."""

    def __init__(self, name, steps):
        self.name, self.steps = name, steps
        self.pos = 0
        self.last = 0.0
        self.done_at = None

    def press(self, key, now):
        if self.done_at is not None:
            self.done_at = None
            self.pos = 0
        if key not in self.steps:
            return
        if key == self.steps[self.pos]:
            self.pos += 1
        else:
            pressed = self.steps[: self.pos] + [key]
            self.pos = next(
                (n for n in range(self.pos, 0, -1) if self.steps[:n] == pressed[-n:]), 0
            )
            if not self.pos:
                return
        self.last = now
        if self.pos == len(self.steps):
            self.done_at = now

    def tick(self, now):
        if self.done_at is not None:
            if now - self.done_at >= DONE_SHOW:
                self.done_at, self.pos = None, 0
        elif self.pos and now - self.last >= STEP_TIMEOUT:
            self.pos = 0


def chip(key, skill=None):
    """A key cap. Its skill name sits underneath but only shows on the step you're due to
    press next, which keeps the HUD small."""
    box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
    box.get_style_context().add_class("chip")
    k = Gtk.Label(label=KEY_LABELS.get(key, key.upper()))
    k.get_style_context().add_class("key")
    box.pack_start(k, False, False, 0)
    box.skill = None
    if skill:
        box.skill = Gtk.Label(label=skill)
        box.skill.get_style_context().add_class("skill")
        box.skill.set_no_show_all(True)
        box.pack_start(box.skill, False, False, 0)
    return box


def set_class(widget, name, on):
    ctx = widget.get_style_context()
    (ctx.add_class if on else ctx.remove_class)(name)


class Overlay:
    def __init__(self):
        self.win = Gtk.Window()
        GtkLayerShell.init_for_window(self.win)
        GtkLayerShell.set_namespace(self.win, "poe-key-overlay")
        GtkLayerShell.set_layer(self.win, GtkLayerShell.Layer.OVERLAY)
        GtkLayerShell.set_keyboard_mode(self.win, GtkLayerShell.KeyboardMode.NONE)
        screen = self.win.get_screen()
        visual = screen.get_rgba_visual()
        if visual:
            self.win.set_visual(visual)
        self.win.set_app_paintable(True)
        provider = Gtk.CssProvider()
        provider.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_screen(
            screen, provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )
        # Click-through: an empty input region, so the mouse goes to the game underneath.
        self.win.connect("realize", lambda w: w.input_shape_combine_region(cairo.Region()))
        self.win.connect("destroy", Gtk.main_quit)

        self.sock = None
        self.buf = b""
        self.flash_until = {}
        self.mtime = config_mtime()
        self.build(load_config())
        self.connect()
        GLib.timeout_add(100, self.tick)
        GLib.timeout_add_seconds(2, self.watch_config)

    def build(self, cfg):
        for child in self.win.get_children():
            self.win.remove(child)
        edge = cfg.get("position", {}).get("edge", "right")
        margin = int(cfg.get("position", {}).get("margin", 24))
        edges = {
            "left": GtkLayerShell.Edge.LEFT,
            "right": GtkLayerShell.Edge.RIGHT,
            "top": GtkLayerShell.Edge.TOP,
            "bottom": GtkLayerShell.Edge.BOTTOM,
        }
        for name, e in edges.items():
            GtkLayerShell.set_anchor(self.win, e, name == edge)
            GtkLayerShell.set_margin(self.win, e, margin)

        names = cfg.get("keys", {})
        self.combos = [Combo(c["name"], list(c["steps"])) for c in cfg["combos"] if c.get("steps")]

        hud = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
        hud.get_style_context().add_class("hud")
        self.status = Gtk.Label(label="")
        self.status.get_style_context().add_class("status")
        self.status.set_halign(Gtk.Align.START)
        hud.pack_start(self.status, False, False, 0)

        # Key bar: every bound key, flashing as it's pressed.
        bar = Gtk.Box(spacing=3)
        bar.set_margin_bottom(4)
        self.bar_chips = {}
        for key in names:
            c = chip(key)
            self.bar_chips[key] = c
            bar.pack_start(c, False, False, 0)
        hud.pack_start(bar, False, False, 0)

        self.rows = []
        for combo in self.combos:
            title = Gtk.Label(label=combo.name)
            title.get_style_context().add_class("title")
            title.set_halign(Gtk.Align.START)
            row = Gtk.Box(spacing=3)
            chips = []
            for i, key in enumerate(combo.steps):
                if i:
                    arrow = Gtk.Label(label="›")
                    arrow.get_style_context().add_class("arrow")
                    row.pack_start(arrow, False, False, 0)
                c = chip(key, names.get(key, ""))
                chips.append(c)
                row.pack_start(c, False, False, 0)
            hud.pack_start(title, False, False, 0)
            hud.pack_start(row, False, False, 0)
            self.rows.append((combo, title, chips))

        self.win.add(hud)
        self.win.show_all()
        self.refresh()

    def connect(self):
        try:
            s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            s.connect(SOCKET_PATH)
        except OSError:
            self.status.set_label("Waiting for the key service (poe-key-tap)…")
            self.status.show()
            GLib.timeout_add_seconds(2, self.retry)
            return
        self.sock = s
        self.status.set_label("")
        self.status.hide()
        GLib.io_add_watch(s.fileno(), GLib.PRIORITY_DEFAULT, GLib.IO_IN | GLib.IO_HUP | GLib.IO_ERR, self.on_data)

    def retry(self):
        self.connect()
        return False

    def on_data(self, fd, cond):
        data = b""
        if cond & GLib.IO_IN:
            try:
                data = self.sock.recv(4096)
            except OSError:
                data = b""
        if not data:
            self.sock.close()
            self.sock = None
            self.connect()
            return False
        self.buf += data
        *lines, self.buf = self.buf.split(b"\n")
        now = time.monotonic()
        for line in lines:
            key = line.decode(errors="replace").strip()
            if not key:
                continue
            self.flash_until[key] = now + FLASH
            for combo in self.combos:
                combo.press(key, now)
        self.refresh()
        return True

    def tick(self):
        now = time.monotonic()
        for combo in self.combos:
            combo.tick(now)
        self.refresh()
        return True

    def watch_config(self):
        m = config_mtime()
        if m != self.mtime:
            self.mtime = m
            self.build(load_config())
        return True

    def refresh(self):
        now = time.monotonic()
        for key, c in self.bar_chips.items():
            set_class(c, "flash", self.flash_until.get(key, 0) > now)
        for combo, title, chips in self.rows:
            done = combo.done_at is not None
            set_class(title, "complete", done)
            for i, c in enumerate(chips):
                set_class(c, "done", done or i < combo.pos)
                is_next = not done and i == combo.pos
                set_class(c, "next", is_next)
                if c.skill:
                    c.skill.set_visible(is_next)


def main():
    Overlay()
    Gtk.main()


if __name__ == "__main__":
    main()
