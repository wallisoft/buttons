#!/usr/bin/env python3
"""The Tapo driver (drivers/tapo.lua), run by the engine on this computer against a pretend bulb that does the real
handshake and encryption. No phone, no bulb, no account."""
import json, os, subprocess, sys, time, urllib.request
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "vml-github"))
os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("VML_PREFS", os.path.join(__import__("tempfile").mkdtemp(prefix="vml-prefs-"), "prefs.json"))
from PySide6.QtCore import QTimer
from PySide6.QtWidgets import QApplication
from vml.engine import Engine

PORT = 18766
bulb = subprocess.Popen([sys.executable, os.path.join(HERE, "tests", "drivers", "fake_tapo.py"), str(PORT)])
time.sleep(0.8)
eng = Engine().load(os.path.join(HERE, "tests", "drivers", "try.vml"))
app, ok = QApplication.instance(), []
read = lambda name: open(os.path.join(HERE, "drivers", name), encoding="utf-8").read()
label = lambda: eng.find("DriverTry.lblOut").widget.text()

def check(what, got, want):
    ok.append(got == want)
    print(f"{'PASS' if got == want else 'FAIL'}  {what}: {got!r}" + ("" if got == want else f" (wanted {want!r})"))

def wait(until, seconds=20):
    end = time.time() + seconds
    while time.time() < end and not until():
        app.processEvents(); time.sleep(0.01)

def run(password, *asks):
    eng.find("DriverTry.lblOut").widget.setText("")
    eng.run_script("Start", read("lan.lua"), read("tapo.lua"), f"127.0.0.1:{PORT}", password, *asks, origin=eng.find("DriverTry"))
    wait(lambda: label() != "")
    return label()

def steps():
    try:
        check("on, toggle, state", run("right", "on", "state", "toggle", "state", "toggle"),
              "unbase64=Lamp & light | on=on | state=on | toggle=off | state=off | toggle=on")
        check("a bulb's own", run("right", "bright:35", "up", "down", "down", "colour:240:100", "white:9000", "nonsense"),
              "unbase64=Lamp & light | bright:35=on | up=on | down=on | down=on | colour:240:100=on | white:9000=on | nonsense=! A plug or a bulb can't do that: nonsense")
        seen = json.load(urllib.request.urlopen(f"http://127.0.0.1:{PORT}/"))
        sets = [a["params"] for a in seen["log"] if a["method"] == "set_device_info"][-6:]
        check("what the bulb was told", sets, [{"device_on": True, "brightness": 35}, {"device_on": True, "brightness": 55}, {"device_on": True, "brightness": 35},
              {"device_on": True, "brightness": 15}, {"device_on": True, "hue": 240, "saturation": 100, "color_temp": 0}, {"device_on": True, "color_temp": 6500}])
        check("the wrong password", run("wrong", "on"), "unbase64=Lamp & light | on=! not yours")
        urllib.request.urlopen(urllib.request.Request(f"http://127.0.0.1:{PORT}/forget", data=b"x"))
        check("a session that ran out is made again", run("right", "off"), "unbase64=Lamp & light | off=off")
    finally:
        bulb.terminate()
        print(f"\n{sum(ok)}/{len(ok)} passed")
        app.quit()

QTimer.singleShot(300, steps)
eng.run()
