#!/usr/bin/env python3
"""The Panasonic TV driver (drivers/panasonic.lua), run by the engine on this computer against a pretend set
(tests/drivers/fake_panasonic.py). No phone, no television."""
import json, os, subprocess, sys, time, urllib.request
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "vml-github"))
os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("VML_PREFS", os.path.join(__import__("tempfile").mkdtemp(prefix="vml-prefs-"), "prefs.json"))
from PySide6.QtCore import QTimer
from PySide6.QtWidgets import QApplication
from vml.engine import Engine

PORT = 18767
bulb = subprocess.Popen([sys.executable, os.path.join(HERE, "tests", "drivers", "fake_panasonic.py"), str(PORT)])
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
    eng.run_script("Start", read("lan.lua"), read("panasonic.lua"), f"127.0.0.1:{PORT}", password, *asks, origin=eng.find("DriverTry"))
    wait(lambda: label() != "")
    return label()

def keys():
    return json.load(urllib.request.urlopen(f"http://127.0.0.1:{PORT}/"))["keys"]

def steps():
    global bulb
    try:
        check("what it is", run("-", "about"), "unbase64=Lamp & light | about=TX-49EX580B")
        check("keys", run("-", "volume_up", "mute", "channel_down", "ok", "power"),
              "unbase64=Lamp & light | volume_up=sent | mute=sent | channel_down=sent | ok=sent | power=sent")
        check("a channel number, in order", run("-", "digits:105", "nonsense"),
              "unbase64=Lamp & light | digits:105=sent | nonsense=! A Panasonic TV can't do that: nonsense")
        check("what the set was sent", keys(), ["NRC_VOLUP-ONOFF", "NRC_MUTE-ONOFF", "NRC_CH_DOWN-ONOFF", "NRC_ENTER-ONOFF",
              "NRC_POWER-ONOFF", "NRC_D1-ONOFF", "NRC_D0-ONOFF", "NRC_D5-ONOFF"])
        bulb.terminate(); bulb.wait()
        check("a set that is off", run("-", "mute"), "unbase64=Lamp & light | mute=! The TV couldn't be reached. Is it on?")
        bulb = subprocess.Popen([sys.executable, os.path.join(HERE, "tests", "drivers", "fake_panasonic.py"), str(PORT), "pin"])
        time.sleep(0.8)
        check("a newer set says it wants a PIN", run("-", "about"), "unbase64=Lamp & light | about=TX-49EX580B (wants a PIN)")
        got = run("-", "mute")
        check("and is not driven", got.startswith("unbase64=Lamp & light | mute=! The TV wouldn't take that (it answered 500)"), True)
    finally:
        bulb.terminate()
        print(f"\n{sum(ok)}/{len(ok)} passed")
        app.quit()

QTimer.singleShot(300, steps)
eng.run()
