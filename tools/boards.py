#!/usr/bin/env python3
"""The boards Buttons comes with, from the files in boards/ into the app and into one file for phones to fetch.

    tools/boards.py          rewrite the block in Buttons.vml and boards/all.json
    tools/boards.py --check  say whether they are up to date (for before a release); changes nothing

boards/ is the one place a board's tiles are written: a file each (home.json, tv.json, talk.json...), in the order
index.json lists them. A tile is {"name": what it says, "do": what it does}, or {} for an empty place; there are
sixteen places, filling the left column downwards and then the right. What a tile can do:

    tv:power  tv:mute  tv:volume_up  tv:volume_down  tv:channel_up  tv:channel_down
    tv:digits:14      the TV channel with that number
    tv:on  tv:off     on, or off, whichever it is now (tv:power only swaps one for the other)
    tv:app:netflix    open an app on the TV: netflix, youtube, iplayer, or any app's package id
    say:I'm thirsty   say it aloud
    wait:3            wait that many seconds
    go:talk           show another board's tiles
    ""                nothing yet (the tile shows, greyed)

and several, one after another, with semicolons between: "tv:on; wait:3; tv:digits:702". "x5" after a step does
it five times: "tv:volume_down x5". There are no variables and no ifs, on purpose: anyone should be able to read
a tile and know what it will do. A press while the steps are being done stops them.

The bar along the top of a board is a tile too: "bar": {"name": "Home", "do": "go:home"} is what a board gets if
its file doesn't say otherwise (and the home board's bar does nothing).

The app carries a copy (so it works the moment it's installed), and Settings > Get the latest tiles fetches
boards/all.json from GitHub: a device someone has changed on their phone is left as they made it.
"""
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
BEGIN, END = "-- DEVICES:BEGIN", "-- DEVICES:END"


def lua(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main(argv):
    folder = HERE / "boards"
    devs = [json.loads((folder / name).read_text(encoding="utf-8")) for name in json.loads((folder / "index.json").read_text())]
    lines = [BEGIN + " (made from devices/*.json by tools/boards.py: change those, not this)", "PACKAGED = {"]
    for dev in devs:
        if len(dev["tiles"]) != 16:
            sys.exit(f"{dev['id']}: {len(dev['tiles'])} tiles; there are 16 places (use {{}} for an empty one)")
        tiles = ", ".join("{ name = %s, ask = %s }" % (lua(t["name"]), lua(t.get("do", ""))) if t.get("name") else "{}" for t in dev["tiles"])
        bar = dev.get("bar")
        bar = "bar = { name = %s, ask = %s }, " % (lua(bar["name"]), lua(bar.get("do", ""))) if bar else ""
        lines.append("  { id = %s, name = %s, %stiles = { %s } }," % (lua(dev["id"]), lua(dev["name"]), bar, tiles))
    lines += ["}", END]
    block = "\n".join(lines)
    form = HERE / "Buttons.vml"
    text = form.read_text(encoding="utf-8")
    a, b = text.index(BEGIN), text.index(END) + len(END)
    new_form = text[:a] + block + text[b:]
    new_all = json.dumps(devs, ensure_ascii=False) + "\n"
    all_file = folder / "all.json"
    if "--check" in argv:
        ok = new_form == text and all_file.is_file() and all_file.read_text(encoding="utf-8") == new_all
        print("up to date" if ok else "out of date: run tools/boards.py")
        return 0 if ok else 1
    form.write_text(new_form, encoding="utf-8")
    all_file.write_text(new_all, encoding="utf-8")
    print(f"{len(devs)} boards: " + ", ".join(d["name"] for d in devs))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
