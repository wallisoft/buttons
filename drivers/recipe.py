"""Buttons driver: any TV that a recipe can describe (see recipes.py). Two kinds so far: "http", a web request per
key, and "websocket", a connection the TV keeps open and usually guards with an "Allow?" prompt and a token."""
import base64
import json
import ssl
import sys
import threading
import time
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import recipes  # noqa: E402


def dig(data, path):
    for part in path.split("."):
        data = data.get(part) if isinstance(data, dict) else None
    return data


def fill(template, **values):
    if isinstance(template, dict):
        return {k: fill(v, **values) for k, v in template.items()}
    for k, v in values.items():
        template = template.replace("{" + k + "}", str(v))
    return template


class RecipeTelly:
    def __init__(self, recipe, host, dry=False, say=print):
        self.recipe, self.host, self.dry, self.say = recipe, host, dry, say
        self.ws, self.problem, self.lock = None, "", threading.Lock()

    # ---- which keys an action means
    def keys(self, action):
        table = self.recipe.get("keys", {})
        if action.startswith("digits:") and action[7:].isdigit():
            if "digit" not in table:
                return None, f"the {self.recipe['make']} recipe has no channel numbers yet"
            return [fill(table["digit"], digit=d) for d in action[7:]], ""
        if action not in table:
            return None, f"the {self.recipe['make']} recipe has no {action!r}"
        return [table[action]], ""

    # ---- websocket: connect (with the token if there is one), wait to be allowed, keep the token
    def _connect(self):
        from websockets.sync.client import connect
        c = self.recipe["connect"]
        token = recipes.token(self.recipe["id"], self.host)
        last = None
        for url in c["urls"]:
            url = fill(url, host=self.host, name_b64=base64.b64encode(b"Buttons").decode(),
                       token_query=("&token=" + token) if token else "")
            ctx = None
            if url.startswith("wss:"):                         # TVs present a certificate of their own making
                ctx = ssl.create_default_context()
                ctx.check_hostname, ctx.verify_mode = False, ssl.CERT_NONE
            try:
                ws = connect(url, ssl=ctx, open_timeout=5)
            except Exception as exc:
                last = exc
                continue
            end = time.time() + c.get("allow_seconds", 40)     # the first time, someone has to press Allow on the TV
            try:
                while time.time() < end:
                    msg = json.loads(ws.recv(timeout=max(0.1, end - time.time())))
                    if msg.get("event") == c.get("refused"):
                        ws.close()
                        recipes.token(self.recipe["id"], self.host, "")
                        raise PermissionError("the TV refused Buttons: allow it on the TV (its Device Connection settings)")
                    if msg.get("event") == c.get("ready"):
                        got = dig(msg, c.get("token", "")) if c.get("token") else None
                        if got and str(got) != token:
                            recipes.token(self.recipe["id"], self.host, str(got))
                        self.ws = ws
                        self.say(f"connected to the {self.recipe['make']} TV at {self.host}")
                        return
            except PermissionError:
                raise
            except Exception as exc:
                last = exc
                try:
                    ws.close()
                except Exception:
                    pass
        raise ConnectionError(f"can't reach the TV at {self.host}: {last or 'nobody pressed Allow in time'}")

    def _send(self, key):
        s = self.recipe["send"]
        if self.recipe["kind"] == "http":
            req = urllib.request.Request(fill(s["url"], host=self.host, key=key), method=s.get("method", "POST"), data=b"")
            urllib.request.urlopen(req, timeout=5).close()
            return
        for attempt in (1, 2):                                 # a dropped connection is remade once, then given up on
            try:
                if self.ws is None:
                    self._connect()
                self.ws.send(json.dumps(fill({"method": s["method"], "params": s["params"]}, key=key)))
                return
            except PermissionError:
                raise
            except Exception:
                self.ws = None
                if attempt == 2:
                    raise

    def do(self, action):
        keys, why = self.keys(action)
        if keys is None:
            return {"error": why}
        if self.dry:
            self.say(f"(dry) would send {' '.join(keys)}")
            return {"ok": True, "did": action, "dry": True}
        with self.lock:
            try:
                for i, k in enumerate(keys):
                    if i:
                        time.sleep(0.35)
                    self._send(k)
                self.problem = ""
            except Exception as exc:
                self.problem = str(exc)
                self.say(self.problem)
                return {"error": self.problem}
        self.say(f"sent {' '.join(keys)}")
        return {"ok": True, "did": action}

    def state(self):
        out = {"bridge": "Buttons", "recipe": self.recipe["id"], "tv": self.host, "dry": self.dry,
               "connected": self.ws is not None or self.recipe["kind"] == "http"}
        if self.problem:
            out["problem"] = self.problem
        return out
