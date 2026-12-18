#!/usr/bin/env python3
"""A pretend Panasonic Viera TV for the driver's test: it answers on one port the way the real set's network remote
does (its description, and keys sent as SOAP), and remembers the keys. Run with "pin" to be a newer set that refuses
plain keys. GET / gives what it has been sent, as JSON. Not a real television: see recipes/panasonic.json."""
import json, re, sys
from http.server import BaseHTTPRequestHandler, HTTPServer

PORT, PIN, KEYS = int(sys.argv[1]), "pin" in sys.argv[2:], []
DDD = """<?xml version="1.0"?><root xmlns="urn:schemas-upnp-org:device-1-0"><device>
<deviceType>urn:panasonic-com:device:p00RemoteController:1</deviceType><friendlyName>Lounge TV</friendlyName>
<manufacturer>Panasonic</manufacturer><modelName>Panasonic VIErA</modelName><modelNumber>TX-49EX580B</modelNumber>
<serviceList><service><serviceType>urn:panasonic-com:service:p00NetworkControl:1</serviceType></service></serviceList>
</device></root>"""
SDD = "<scpd><actionList><action><name>X_SendKey</name></action>%s</actionList></scpd>" % (
    "<action><name>X_GetEncryptSessionId</name></action>" if PIN else "")

class TV(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def say(self, code, body, kind="text/xml"):
        data = body.encode()
        self.send_response(code); self.send_header("Content-Type", kind); self.send_header("Content-Length", str(len(data)))
        self.end_headers(); self.wfile.write(data)
    def do_GET(self):
        if self.path == "/nrc/ddd.xml": return self.say(200, DDD)
        if self.path == "/nrc/sdd_0.xml": return self.say(200, SDD)
        if self.path == "/": return self.say(200, json.dumps({"keys": KEYS}), "application/json")
        self.say(404, "")
    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0))).decode()
        action = self.headers.get("SOAPACTION", "")
        key = re.search(r"<X_KeyEvent>(NRC_[A-Z0-9_]+-ONOFF)</X_KeyEvent>", body)
        if self.path != "/nrc/control_0" or action != '"urn:panasonic-com:service:p00NetworkControl:1#X_SendKey"' or not key:
            return self.say(400, "")
        if PIN: return self.say(500, "<s:Fault/>")
        KEYS.append(key.group(1))
        self.say(200, "<s:Envelope/>")

HTTPServer(("0.0.0.0", PORT), TV).serve_forever()
