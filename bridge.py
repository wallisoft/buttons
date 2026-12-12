#!/usr/bin/env python3
"""Buttons bridge: the helper that drives the telly, for now, on behalf of the Buttons app.

The app (on a phone, or on this computer) sends each choice here over the home network, and this passes it to the
TV through a driver. It is a stand-in: the drivers are meant to move into the app itself, and then this goes.

    bridge.py                          drive the TV named in ~/.config/buttons/bridge.json
    bridge.py --tv 192.168.1.44        drive the TV at this address (and remember it)
    bridge.py --recipe samsung         which make it is (and remember it): see recipes.py list. Default: androidtv
    bridge.py --dry                    drive nothing: just say what would have been sent (for trying the app)

The app POSTs {"action": "volume_up"} to http://THIS-COMPUTER:8766/ . Actions: power volume_up volume_down mute
channel_up channel_down up down left right ok back home, and digits:14 for a channel number. GET / says how it is.
Every answer is one line of JSON. It listens on the home network only; anything that can reach it can change the
channel, so run it only while it's wanted.
"""
import asyncio
import json
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "drivers"))
import androidtv  # noqa: E402
import recipes  # noqa: E402
from recipe import RecipeTelly  # noqa: E402

PORT = 8766
CONFIG = Path.home() / ".config" / "buttons" / "bridge.json"


class Telly:
    """One connection to the TV, kept open (a key then goes at once), and remade if it drops."""

    def __init__(self, host, dry):
        self.host, self.dry, self.remote, self.problem = host, dry, None, ""
        self.loop = asyncio.new_event_loop()
        threading.Thread(target=self.loop.run_forever, daemon=True).start()
        if not dry:
            asyncio.run_coroutine_threadsafe(self._connect(), self.loop)

    async def _connect(self):
        try:
            r = androidtv.remote(self.host)
            await r.async_generate_cert_if_missing()
            await r.async_connect()
            r.keep_reconnecting()
            self.remote, self.problem = r, ""
            say(f"connected to the TV at {self.host}")
        except androidtv.InvalidAuth:
            self.problem = "this computer isn't paired with the TV: drivers/androidtv.py pair " + self.host
            say(self.problem)
        except Exception as exc:
            self.problem = f"can't reach the TV at {self.host}: {exc}"
            say(self.problem)

    async def _keys(self, keys):
        for i, k in enumerate(keys):
            if i:
                await asyncio.sleep(0.35)                     # a set needs a moment between the digits of a channel
            self.remote.send_key_command(k)

    def do(self, action):
        if action.startswith("digits:") and action[7:].isdigit():
            keys = ["KEYCODE_" + d for d in action[7:]]
        elif action in androidtv.ACTIONS:
            keys = [androidtv.ACTIONS[action]]
        else:
            return {"error": f"no action called {action!r}"}
        if self.dry:
            say(f"(dry) would send {' '.join(keys)}")
            return {"ok": True, "did": action, "dry": True}
        if self.remote is None:
            if not self.problem:
                return {"error": "still connecting to the TV"}
            asyncio.run_coroutine_threadsafe(self._connect(), self.loop)      # try again for next time
            return {"error": self.problem}
        asyncio.run_coroutine_threadsafe(self._keys(keys), self.loop)
        say(f"sent {' '.join(keys)}")
        return {"ok": True, "did": action}

    def state(self):
        out = {"bridge": "Buttons", "tv": self.host, "dry": self.dry, "connected": self.remote is not None}
        if self.problem:
            out["problem"] = self.problem
        if self.remote is not None:
            out.update(on=self.remote.is_on, app=self.remote.current_app, volume=self.remote.volume_info)
        return out


def say(text):
    print(f"[buttons {time.strftime('%H:%M:%S')}] {text}", flush=True)


def serve(telly, port=PORT):
    class Handler(BaseHTTPRequestHandler):
        def answer(self, out):
            body = (json.dumps(out, default=str) + "\n").encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Access-Control-Allow-Origin", "*")
            self.end_headers()
            self.wfile.write(body)

        def do_GET(self):
            self.answer(telly.state())

        def do_POST(self):
            try:
                asked = json.loads(self.rfile.read(int(self.headers.get("Content-Length") or 0)) or b"{}")
                out = telly.do(str(asked.get("action", "")))
            except (ValueError, AttributeError):
                out = {"error": "send {\"action\": \"...\"}"}
            self.answer(out)

        def log_message(self, *a):
            pass

    say(f"listening on port {port}" + (" (dry: nothing is sent to a TV)" if telly.dry else f", driving {telly.host}"))
    ThreadingHTTPServer(("0.0.0.0", port), Handler).serve_forever()


def main(argv):
    if "-h" in argv or "--help" in argv:
        print(__doc__)
        return 0
    dry = "--dry" in argv
    conf = json.loads(CONFIG.read_text()) if CONFIG.exists() else {}
    for flag in ("tv", "recipe"):
        if "--" + flag in argv:
            conf[flag] = argv[argv.index("--" + flag) + 1]
            CONFIG.parent.mkdir(parents=True, exist_ok=True)
            CONFIG.write_text(json.dumps(conf) + "\n")
    recipes.load()                                             # (the folder beside this file is the newest there is)
    recipe = recipes.get(conf.get("recipe", "androidtv"))
    if recipe is None:
        print(f"No recipe called {conf.get('recipe')!r}: recipes.py list")
        return 2
    if not dry and not conf.get("tv"):
        print("Which TV? bridge.py --tv ADDRESS   (drivers/androidtv.py find lists the sets on this network)")
        return 2
    try:
        if recipe["kind"] == "code":
            telly = Telly(conf.get("tv", ""), dry)
        else:
            telly = RecipeTelly(recipe, conf.get("tv", ""), dry, say)
        serve(telly, int(argv[argv.index("--port") + 1]) if "--port" in argv else PORT)
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
