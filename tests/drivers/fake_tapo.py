"""A pretend Tapo bulb for the driver's tests: the real handshake and encryption (KLAP), and a lamp that isn't there.
Its account is me@example.com / right. `python3 fake_tapo.py 18766` serves on 127.0.0.1."""
import base64, hashlib, http.server, json, os, sys
from cryptography.hazmat.primitives import padding
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes

sha = lambda *parts: hashlib.sha256(b"".join(parts)).digest()
AUTH = sha(hashlib.sha1(b"me@example.com").digest(), hashlib.sha1(b"right").digest())
STATE = {"device_on": False, "brightness": 60, "hue": 0, "saturation": 0, "color_temp": 2700, "model": "L530",
         "nickname": base64.b64encode("Lamp".encode()).decode()}
SESSIONS, LOG = {}, []


def aes(key, iv, data, encrypt):
    c = Cipher(algorithms.AES(key), modes.CBC(iv))
    if encrypt:
        p = padding.PKCS7(128).padder()
        e = c.encryptor()
        return e.update(p.update(data) + p.finalize()) + e.finalize()
    d = c.decryptor()
    u = padding.PKCS7(128).unpadder()
    return u.update(d.update(data) + d.finalize()) + u.finalize()


class Bulb(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def answer(self, status, body=b"", cookie=None):
        self.send_response(status)
        if cookie:
            self.send_header("Set-Cookie", f"TP_SESSIONID={cookie};TIMEOUT=86400")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):                                    # (the test asks what was done to the lamp)
        self.answer(200, json.dumps({"state": STATE, "log": LOG}).encode())

    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        cookie = (self.headers.get("Cookie") or "").replace("TP_SESSIONID=", "")
        if self.path == "/forget":                       # (the test: as if the session had run out)
            SESSIONS.clear()
            return self.answer(200)
        if self.path == "/app/handshake1":
            mine, sid = os.urandom(16), os.urandom(8).hex()
            SESSIONS[sid] = {"local": body, "remote": mine, "ok": False}
            return self.answer(200, mine + sha(body, mine, AUTH), sid)
        s = SESSIONS.get(cookie)
        if not s:
            return self.answer(403)
        if self.path == "/app/handshake2":
            if body != sha(s["remote"], s["local"], AUTH):
                return self.answer(403)
            iv = sha(b"iv", s["local"], s["remote"], AUTH)
            s.update(ok=True, key=sha(b"lsk", s["local"], s["remote"], AUTH)[:16], iv=iv[:12], seq=int.from_bytes(iv[28:], "big", signed=True),
                     sig=sha(b"ldk", s["local"], s["remote"], AUTH)[:28])
            return self.answer(200)
        if self.path.startswith("/app/request?seq=") and s["ok"]:
            seq = int(self.path.split("=")[1])
            seqb = seq.to_bytes(4, "big", signed=True)
            if seq != s["seq"] + 1 or body[:32] != sha(s["sig"], seqb, body[32:]):
                return self.answer(403)
            s["seq"] = seq
            ask = json.loads(aes(s["key"], s["iv"] + seqb, body[32:], False))
            LOG.append(ask)
            out = {"error_code": 0}
            if ask["method"] == "get_device_info":
                out["result"] = STATE
            elif ask["method"] == "set_device_info":
                STATE.update(ask["params"])
            else:
                out = {"error_code": -1008}
            secret = aes(s["key"], s["iv"] + seqb, json.dumps(out).encode(), True)
            return self.answer(200, sha(s["sig"], seqb, secret) + secret)
        self.answer(404)


if __name__ == "__main__":
    http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1]) if len(sys.argv) > 1 else 18766), Bulb).serve_forever()
