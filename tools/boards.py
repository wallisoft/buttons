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
    set:voice         change a setting (set:sound, set:head, set:scan, set:touch, set:direct swap on and off;
                      set:step:faster, set:head:x:faster, set:head:rest:longer... move one along)
    open:tiles        one of the pages that need a keyboard, or are for reading (open:plugs, open:help)
    tv:find  tv:pair  tv:code:7  tiles:fetch     setting up: find the TV, pair with it, fetch the latest boards
    run:name          run one of the board's scripts (see below)
    ""                nothing yet (the tile shows, greyed)

and several, one after another, with semicolons between: "tv:on; wait:3; tv:digits:702". "x5" after a step does
it five times: "tv:volume_down x5". There are no variables and no ifs, on purpose: anyone should be able to read
a tile and know what it will do. A press while the steps are being done stops them.

A tile can also have:

    "style":  {"bg": "#B91C1C", "fg": "#FFFFFF", "size": 20}    its own colours and size of writing
    "script": "Speak(os.date('It is %H:%M'))"                   Lua, run when the tile is chosen (after its "do")
    "label":  "'Volume: ' .. Get('volume')"                     Lua, giving what the tile says on it each time it is shown

and a board: "style" (the same, for all its tiles, with "page" for the background, "lit" and "chosen" for the
highlight) and "scripts": {"name": "Lua..."}, which its tiles run with the step run:name. In a script: Do("tv:mute")
does steps, Speak(text) says something, Go("talk") shows a board, Get(key) and Put(key, value) keep things, and
Refresh() shows the tiles again. A script can do anything the app can, so boards are only fetched from this
repository, where what goes in is read first.

A tile can be "always": true (a touch on it does it, whichever ways of pressing are switched on) and
"twice": true (a touch has to be followed by another, so a stray one does nothing). The cog is such a tile: a board's
"corner", which is Home's unless the board has its own. A board with "helper": true is one for setting up: after the
cog, touching a tile there does it (Helper() in a script switches that on; leaving for any other board ends it).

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
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    folder = HERE / "boards"
    devs = [json.loads((folder / name).read_text(encoding="utf-8")) for name in json.loads((folder / "index.json").read_text())]
    for dev in devs:
        if dev.get("game"):                                  # (a game's squares are made as it is played: games/host.lua)
            dev.setdefault("tiles", [])
            continue
        if len(dev["tiles"]) != 16:
            sys.exit(f"{dev['id']}: {len(dev['tiles'])} tiles; there are 16 places (use {{}} for an empty one)")
    packed = json.dumps(devs, ensure_ascii=False)
    # the drivers (drivers/*.lua, in the order drivers/index.json gives: lan first), carried the same way and
    # fetched the same way: a new kind of device is a file in the repo, not a new build of the app
    dfolder = HERE / "drivers"
    drivers = json.dumps({name: (dfolder / (name + ".lua")).read_text(encoding="utf-8") for name in json.loads((dfolder / "index.json").read_text())}, ensure_ascii=False)
    if "]==]" in drivers:
        sys.exit("a driver has ]==] in it, which can't be carried")
    (dfolder / "all.json").write_text(drivers, encoding="utf-8")
    if "]==]" in packed:
        sys.exit("a board has ]==] in it, which can't be carried")
    # the games (games/*.lua, as games/index.json lists them) and their host, carried the same way but never fetched:
    # rules are code, and code comes with the app
    gfolder = HERE / "games"
    games = json.dumps({name: (gfolder / (name + ".lua")).read_text(encoding="utf-8") for name in json.loads((gfolder / "index.json").read_text())}, ensure_ascii=False)
    host = (gfolder / "host.lua").read_text(encoding="utf-8")
    if "]==]" in games + host:
        sys.exit("a game has ]==] in it, which can't be carried")
    lines = [BEGIN + " (made from boards/*.json by tools/boards.py: change those, not this)",
             'json = json or require("dkjson")', "PACKAGED = json.decode([==[" + packed + "]==])",
             "DRIVERSRC = json.decode([==[" + drivers + "]==])",
             "GAMESRC = json.decode([==[" + games + "]==])",
             "assert(load([==[" + host + "]==], \"=host\", \"t\"))()", END]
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
    import pack                                          # the packs are made from Buttons.vml: again, now it has changed
    pack.main([])
    print(f"{len(devs)} boards: " + ", ".join(d["name"] for d in devs))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
