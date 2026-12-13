#!/usr/bin/env python3
"""Buttons bridge: the helper that drives the telly, for now, on behalf of the Buttons app.

The app (on a phone, or on this computer) sends each choice here over the home network, and this passes it to the
TV through a driver. It is a stand-in: the drivers are meant to move into the app itself, and then this goes.

    bridge.py                          drive the TV it last drove (or wait to be asked, from the app, to find one)
    bridge.py --tv 192.168.1.44        drive the TV at this address (and remember it)
    bridge.py --recipe samsung         which make it is (and remember it): see recipes.py list. Default: androidtv
    bridge.py --dry                    drive nothing: just say what would have been sent (for trying the app)

The app POSTs {"action": "volume_up"} to http://THIS-COMPUTER:8766/ . Actions: power volume_up volume_down mute
channel_up channel_down up down left right ok back home, and digits:14 for a channel number. {"setup": "find"} looks
for a TV on the network and starts driving it; {"setup": "recipes"} fetches the latest recipes. GET / says how it is.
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


# Ports that give a make away even though Buttons has no recipe for it yet, so "find" can say what it saw.
KNOWN = {3000: "an LG (webOS) TV", 3001: "an LG (webOS) TV", 36669: "a Hisense (VIDAA) TV", 1925: "a Philips TV",
         1926: "a Philips TV", 55000: "a Panasonic TV"}


def sweep(ports, wait=0.5):
    """{port: [addresses]} for the ports that answer on this computer's own /24."""
    import socket
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("192.0.2.1", 9))
        base = s.getsockname()[0].rsplit(".", 1)[0]
    finally:
        s.close()

    async def probe(ip, port, few):
        async with few:                                        # (a couple of thousand at once runs out of sockets)
            try:
                _, w = await asyncio.wait_for(asyncio.open_connection(ip, port), wait)
                w.close()
                return port, ip
            except (OSError, asyncio.TimeoutError):
                return None

    async def all_of_them():
        few = asyncio.Semaphore(200)
        hits = await asyncio.gather(*(probe(f"{base}.{i}", port, few) for port in ports for i in range(1, 255)))
        return [h for h in hits if h]

    found = {}
    for port, ip in asyncio.run(all_of_them()):
        found.setdefault(port, []).append(ip)
    return found


class Bridge:
    """The telly being driven, which Settings in the app can change: find the TV, fetch the recipes."""

    def __init__(self, conf, dry):
        self.conf, self.dry, self.telly = conf, dry, None
        self.use(conf.get("recipe", "androidtv"), conf.get("tv", ""))

    def use(self, recipe_id, host):
        recipe = recipes.get(recipe_id)
        if recipe is None:
            raise ValueError(f"no recipe called {recipe_id!r}")
        self.recipe = recipe
        self.telly = Telly(host, self.dry or not host) if recipe["kind"] == "code" else RecipeTelly(recipe, host, self.dry or not host, say)

    def remember(self, recipe_id, host):
        self.conf.update(recipe=recipe_id, tv=host)
        CONFIG.parent.mkdir(parents=True, exist_ok=True)
        CONFIG.write_text(json.dumps(self.conf) + "\n")

    def find(self):
        """Look for any TV Buttons has a recipe for, and start driving the first one found."""
        by_port = {}
        for r in recipes.listing():
            port = (recipes.get(r["id"]).get("find") or {}).get("port")
            if port:
                by_port.setdefault(port, r["id"])
        found = sweep(sorted(set(by_port) | set(KNOWN)))
        for port, recipe_id in by_port.items():
            if port in found:
                host = found[port][0]
                self.dry = False
                self.use(recipe_id, host)
                self.remember(recipe_id, host)
                make = tv(self.recipe["make"])
                say(f"found {make} at {host}")
                if self.recipe["kind"] == "code":              # (Android TV: has this computer been paired with it?)
                    end = time.time() + 4
                    while time.time() < end and self.telly.remote is None and not self.telly.problem:
                        time.sleep(0.1)
                    if self.telly.problem:
                        return {"ok": False, "say": f"Found {make} at {host}, but: {self.telly.problem}"}
                tested = "" if self.recipe.get("tested") else " (this recipe hasn't met a real set before: tell us how it goes)"
                return {"ok": True, "say": f"Found {make} at {host}{tested}", "tv": host, "recipe": recipe_id}
        seen = sorted({KNOWN[p] for p in found if p in KNOWN})
        if seen:
            return {"ok": False, "say": f"Found {' and '.join(seen)}, but Buttons has no recipe for it yet."}
        return {"ok": False, "say": "No TV answered. Is it on, and on this network? (A TV in standby often isn't.)"}

    def setup(self, what):
        try:
            if what == "find":
                return self.find()
            if what == "recipes":
                try:
                    got = recipes.sync()
                    return {"ok": True, "say": f"{got['synced']} recipes fetched from GitHub."}
                except Exception as exc:
                    got = recipes.load()
                    return {"ok": True, "say": f"Couldn't reach GitHub ({exc}); using the {got['loaded']} recipes here."}
        except Exception as exc:
            return {"error": f"{type(exc).__name__}: {exc}"}
        return {"error": f"no setup called {what!r}"}

    def state(self):
        out = self.telly.state()
        out.update(recipe=self.recipe["id"], make=self.recipe["make"],
                   recipes=[{"id": r["id"], "make": r["make"], "tested": bool(r["tested"])} for r in recipes.listing()])
        return out


def tv(make):
    """'Samsung' -> 'Samsung TV'; 'Android TV' stays as it is."""
    return make if make.endswith("TV") else make + " TV"


def serve(bridge, port=PORT):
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
            self.answer(bridge.state())

        def do_POST(self):
            try:
                asked = json.loads(self.rfile.read(int(self.headers.get("Content-Length") or 0)) or b"{}")
                if "setup" in asked:
                    out = bridge.setup(str(asked["setup"]))
                else:
                    out = bridge.telly.do(str(asked.get("action", "")))
            except (ValueError, AttributeError):
                out = {"error": "send {\"action\": \"...\"}"}
            say(f"asked {json.dumps(asked) if 'asked' in dir() else '?'} -> {json.dumps(out)[:120]}")
            self.answer(out)

        def log_message(self, *a):
            pass

    t = bridge.telly
    say(f"listening on port {port}" + (" (dry: nothing is sent to a TV)" if t.dry else f", driving {tv(bridge.recipe['make'])} at {t.host}"))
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
    try:
        bridge = Bridge(conf, dry)                             # (no TV known yet: it waits to be asked to find one)
        serve(bridge, int(argv[argv.index("--port") + 1]) if "--port" in argv else PORT)
    except ValueError as exc:
        print(f"{exc}: recipes.py list")
        return 2
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
