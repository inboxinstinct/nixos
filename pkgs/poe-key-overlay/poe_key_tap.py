"""Key tap for poe-key-overlay: a tiny system service that reads input devices and passes on
only the whitelisted skill keys, as key-down events, to the overlay over a Unix socket.

Wayland gives one app no way to see keypresses aimed at another, so the overlay can't listen
itself. This runs with read access to /dev/input (and nothing else), forwards nothing but the
keys in KEYS, and only reads devices while an overlay is connected. It never writes to a
device, so it can't send input to the game.

systemd starts it on the first connection to its socket (poe-key-tap.socket) and passes the
listening socket as fd 3; it exits once no overlay has been connected for IDLE_EXIT seconds.
"""

import glob
import os
import select
import socket
import sys
import time

import evdev
from evdev import ecodes

# Linux key code -> name sent to the overlay. Nothing outside this map leaves the service.
KEYS = {
    ecodes.BTN_LEFT: "lmb",
    ecodes.BTN_MIDDLE: "mmb",
    ecodes.BTN_RIGHT: "rmb",
    ecodes.KEY_Q: "q",
    ecodes.KEY_E: "e",
    ecodes.KEY_R: "r",
    ecodes.KEY_T: "t",
    ecodes.KEY_F: "f",
}
RESCAN = 5.0  # seconds between looks for new or removed devices
IDLE_EXIT = 60.0  # exit after this long with no overlay connected
SD_LISTEN_FDS_START = 3


def listening_socket():
    if os.environ.get("LISTEN_PID") == str(os.getpid()) and os.environ.get("LISTEN_FDS") == "1":
        return socket.socket(fileno=SD_LISTEN_FDS_START)
    sys.exit("poe-key-tap: expected one socket from systemd (run it via poe-key-tap.socket)")


def open_devices(current):
    """Open every device that can emit one of KEYS; keep ones already open. Devices that keyd
    grabs deliver nothing to us, so their keys arrive once, through keyd's virtual devices."""
    found = {}
    # Not evdev.list_devices(): it skips devices we can't also write to, and this service
    # deliberately only has read access.
    for path in sorted(glob.glob("/dev/input/event*")):
        if path in current:
            found[path] = current.pop(path)
            continue
        try:
            dev = evdev.InputDevice(path)
        except OSError:
            continue
        if set(dev.capabilities().get(ecodes.EV_KEY, [])) & KEYS.keys():
            found[path] = dev
        else:
            dev.close()
    for dev in current.values():  # gone or no longer relevant
        dev.close()
    return found


def close_devices(devices):
    for dev in devices.values():
        dev.close()
    devices.clear()


def main():
    server = listening_socket()
    server.setblocking(False)
    clients = []
    devices = {}
    last_scan = 0.0
    idle_since = time.monotonic()

    while True:
        now = time.monotonic()
        if clients and now - last_scan >= RESCAN:
            devices = open_devices(devices)
            last_scan = now
        if not clients:
            if devices:
                close_devices(devices)
            if now - idle_since >= IDLE_EXIT:
                return

        by_fd = {dev.fd: dev for dev in devices.values()}
        readable, _, _ = select.select([server, *clients, *by_fd], [], [], 1.0)

        for item in readable:
            if item is server:
                conn, _ = server.accept()
                conn.setblocking(False)
                clients.append(conn)
                last_scan = 0.0  # open devices right away
            elif item in clients:
                try:
                    conn_closed = not item.recv(64)  # overlays send nothing; empty = hung up
                except (BlockingIOError, InterruptedError):
                    conn_closed = False
                except OSError:
                    conn_closed = True
                if conn_closed:
                    clients.remove(item)
                    item.close()
                    if not clients:
                        idle_since = time.monotonic()
            else:
                dev = by_fd[item]
                try:
                    events = list(dev.read())
                except OSError:  # unplugged
                    devices = {p: d for p, d in devices.items() if d is not dev}
                    dev.close()
                    continue
                for ev in events:
                    if ev.type == ecodes.EV_KEY and ev.value == 1 and ev.code in KEYS:
                        line = (KEYS[ev.code] + "\n").encode()
                        for conn in list(clients):
                            try:
                                conn.send(line)
                            except OSError:
                                clients.remove(conn)
                                conn.close()
                                if not clients:
                                    idle_since = time.monotonic()


if __name__ == "__main__":
    main()
