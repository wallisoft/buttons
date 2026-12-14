"""A pretend Tapo plug (KLAP, the newer login), for trying a client against. The key working-out is python-kasa's own."""
import base64, hashlib, json, os, sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlparse, parse_qs
from cryptography.hazmat.primitives import padding
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
from kasa import Credentials
from kasa.transports.klaptransport import KlapTransportV2, KlapEncryptionSession, PACK_SIGNED_LONG

USER, PASS = "me@example.com", "s3cret pass"
AUTH = KlapTransportV2.generate_auth_hash(Credentials(USER, PASS))
state = {"on": False, "local": b"", "remote": b"", "session": None, "asked": []}

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def send(self, code, body=b"", cookie=False):
        self.send_response(code)
        if cookie: self.send_header("Set-Cookie", "TP_SESSIONID=ABC123;TIMEOUT=86400")
        self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        u = urlparse(self.path)
        if u.path == "/app/handshake1":
            state["local"], state["remote"] = body, os.urandom(16)
            return self.send(200, state["remote"] + hashlib.sha256(state["local"] + state["remote"] + AUTH).digest(), cookie=True)
        if "TP_SESSIONID=ABC123" not in (self.headers.get("Cookie") or ""):
            return self.send(403)
        if u.path == "/app/handshake2":
            if body != hashlib.sha256(state["remote"] + state["local"] + AUTH).digest(): return self.send(403)
            state["session"] = KlapEncryptionSession(state["local"], state["remote"], AUTH)
            return self.send(200)
        if u.path == "/app/request":
            s, seq = state["session"], int(parse_qs(u.query)["seq"][0])
            if s is None: return self.send(403)
            if body[:32] != hashlib.sha256(s._sig + PACK_SIGNED_LONG(seq) + body[32:]).digest(): return self.send(400)
            iv = s._iv + PACK_SIGNED_LONG(seq)
            d = Cipher(algorithms.AES(s._key), modes.CBC(iv)).decryptor(); un = padding.PKCS7(128).unpadder()
            asked = json.loads(un.update(d.update(body[32:]) + d.finalize()) + un.finalize())
            state["asked"].append(asked["method"])
            if asked["method"] == "set_device_info": state["on"] = bool(asked["params"]["device_on"]); out = {"error_code": 0}
            elif asked["method"] == "get_device_info": out = {"error_code": 0, "result": {"device_on": state["on"], "nickname": base64.b64encode(b"Fan").decode(), "model": "P100"}}
            else: out = {"error_code": -1}
            p = padding.PKCS7(128).padder(); e = Cipher(algorithms.AES(s._key), modes.CBC(iv)).encryptor()
            c = e.update(p.update(json.dumps(out).encode()) + p.finalize()) + e.finalize()
            return self.send(200, hashlib.sha256(s._sig + PACK_SIGNED_LONG(seq) + c).digest() + c)
        self.send(404)

HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
