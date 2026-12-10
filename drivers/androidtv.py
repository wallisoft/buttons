#!/usr/bin/env python3
"""Buttons driver: Android TV and Google TV sets, over the home network.

It speaks the same protocol as the Google TV remote on a phone (the androidtvremote2 library). The set shows a
six-character code the first time; after that this computer is remembered.

    androidtv.py find                      the sets on this network
    androidtv.py info HOST                 its name, whether it is on, its volume, what is showing
    androidtv.py pair HOST                 pair, once: the TV shows a code, which is typed here
                 [--code-file FILE]        (or read from FILE when it appears, for a helper program)
    androidtv.py do HOST ACTION            one of: power volume_up volume_down mute channel_up channel_down
                                           up down left right ok back home
    androidtv.py app HOST LINK             open an app by its link or package name

The pairing (a certificate) is kept in ~/.config/buttons/. Every answer is one line of JSON.
"""
import asyncio
import json
import socket
import sys
import time
from pathlib import Path

from androidtvremote2 import AndroidTVRemote, CannotConnect, ConnectionClosed, InvalidAuth

CONFIG = Path.home() / ".config" / "buttons"
ACTIONS = {
    "power": "KEYCODE_POWER", "volume_up": "KEYCODE_VOLUME_UP", "volume_down": "KEYCODE_VOLUME_DOWN",
    "mute": "KEYCODE_VOLUME_MUTE", "channel_up": "KEYCODE_CHANNEL_UP", "channel_down": "KEYCODE_CHANNEL_DOWN",
    "up": "KEYCODE_DPAD_UP", "down": "KEYCODE_DPAD_DOWN", "left": "KEYCODE_DPAD_LEFT", "right": "KEYCODE_DPAD_RIGHT",
    "ok": "KEYCODE_DPAD_CENTER", "back": "KEYCODE_BACK", "home": "KEYCODE_HOME",
}


def remote(host):
    CONFIG.mkdir(parents=True, exist_ok=True)
    return AndroidTVRemote("Buttons", str(CONFIG / "androidtv-cert.pem"), str(CONFIG / "androidtv-key.pem"), host)


def find(wait=0.5):
    """Sets answering on the remote's port (6466), on this computer's own /24."""
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("192.0.2.1", 9))
        base = s.getsockname()[0].rsplit(".", 1)[0]
    finally:
        s.close()

    async def probe(ip):
        try:
            _, w = await asyncio.wait_for(asyncio.open_connection(ip, 6466), wait)
            w.close()
            return ip
        except (OSError, asyncio.TimeoutError):
            return None

    async def sweep():
        return [ip for ip in await asyncio.gather(*(probe(f"{base}.{i}") for i in range(1, 255))) if ip]

    return {"found": asyncio.run(sweep())}


async def connected(host):
    r = remote(host)
    await r.async_generate_cert_if_missing()
    await r.async_connect()
    return r


async def info(host):
    r = await connected(host)
    try:
        await asyncio.sleep(0.6)                              # the set says what it is doing just after connecting
        return {"host": host, "on": r.is_on, "app": r.current_app, "volume": r.volume_info, "device": r.device_info}
    finally:
        r.disconnect()


async def pair(host, code_file=None, wait=300):
    r = remote(host)
    await r.async_generate_cert_if_missing()
    name, mac = await r.async_get_name_and_mac()
    await r.async_start_pairing()
    print(json.dumps({"pairing": name, "mac": mac, "say": "the TV is showing a code"}), flush=True)
    if code_file:
        end, code = time.time() + wait, ""
        while time.time() < end and not code:
            p = Path(code_file)
            code = p.read_text().strip() if p.exists() else ""
            if not code:
                await asyncio.sleep(0.5)
        if not code:
            return {"error": "no code was given in time"}
    else:
        code = input("The code on the TV: ").strip()
    await r.async_finish_pairing(code)
    return {"paired": name, "host": host}


async def do(host, action):
    if action not in ACTIONS:
        return {"error": f"no action called {action!r}", "actions": sorted(ACTIONS)}
    r = await connected(host)
    try:
        r.send_key_command(ACTIONS[action])
        await asyncio.sleep(0.4)                              # let it go before hanging up
        return {"ok": True, "host": host, "did": action}
    finally:
        r.disconnect()


async def app(host, link):
    r = await connected(host)
    try:
        r.send_launch_app_command(link)
        await asyncio.sleep(0.4)
        return {"ok": True, "host": host, "opened": link}
    finally:
        r.disconnect()


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    cmd, rest = argv[0], argv[1:]
    try:
        if cmd == "find":
            out = find()
        elif cmd == "info" and rest:
            out = asyncio.run(info(rest[0]))
        elif cmd == "pair" and rest:
            code_file = rest[rest.index("--code-file") + 1] if "--code-file" in rest else None
            out = asyncio.run(pair(rest[0], code_file))
        elif cmd == "do" and len(rest) == 2:
            out = asyncio.run(do(rest[0], rest[1]))
        elif cmd == "app" and len(rest) == 2:
            out = asyncio.run(app(rest[0], rest[1]))
        else:
            print(__doc__)
            return 2
    except InvalidAuth:
        out = {"error": "this computer isn't paired with that TV yet (or the code was wrong): pair HOST"}
    except (CannotConnect, ConnectionClosed, OSError) as exc:
        out = {"error": f"can't reach the TV: {exc}"}
    print(json.dumps(out, default=str))
    return 1 if "error" in out else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
