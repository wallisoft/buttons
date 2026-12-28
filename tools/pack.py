#!/usr/bin/env python3
"""Make a pack: Buttons with a few of the boards, and a name and an icon of its own, as an app in its own right.

    python3 tools/pack.py            every pack in packs/
    python3 tools/pack.py lights     one

A pack is a folder, packs/NAME/, with pack.json:

    name, version    what the app is called, and its own version
    icon             its picture (a PNG beside pack.json)
    boards           the boards it has (boards/ID.json), the first being where it opens: its Home
    change           (optional) for a board, anything of it to be different here: { "lights": { "corner": {...} } }
    setup            (optional) what the first run opens, and any press before it is done: "plugs" (Smart plugs: the
                     account) or "tv" (TV and tiles: finding the TV)
    start            (optional) how the pack begins: any of Buttons' own settings, as this pack's opening values, so the
                     same boards can be one app for one press and another for an ordinary touch. Settings still changes
                     them; this only says where they start. { "scan": "off", "direct": "on", "voice": "off" }:
                         scan    on/off   a press starts the highlight stepping through the tiles
                         touch   on/off   a touch anywhere is a press
                         direct  on/off   touching a tile does that tile, like an ordinary remote
                         voice   on/off   each tile said as it lights
                         sound   on/off   a sound is a press;  sound_level 1 to 10
                         start, step      milliseconds: before the first tile lights, and on each tile
                         head    off/on;  head_how dwell/blink/mouth;  head_x, head_y 1 to 10;  head_dwell ms;
                         head_reach, head_pull 0 to 5
    touch            (optional) true: the same as "direct": "on" in start (kept for packs written before start)
    hide             (optional) tiles of the boards for setting up that this pack has no use for, by name:
                     [ "TV and tiles", "Smart plugs" ] and they are not on its Settings
    site             (optional) its name at vml.onl, for the Website card

and this writes packs/NAME/NAME.vml (the whole app: Buttons.vml as it is, with those boards, and the boards for
setting up behind a cog: a pack can do all that Buttons can, it only doesn't show it), which the pack's recipe.vml
gives to Bob; and packs/NAME/all.json, which is what the pack fetches as its latest tiles (the drivers it fetches are
everyone's: a new kind of device needs no new app). Nothing of Buttons is copied by hand, so a pack is as new as the Buttons it was made from:
tools/boards.py makes the packs again whenever it runs. The app's Android name and key, once Bob has made it one,
are kept in the made file and carried over.
"""
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
BEGIN, END = "-- DEVICES:BEGIN", "-- DEVICES:END"


def steps(thing, start):
    """Every go:START in a tile's, a bar's or a corner's steps goes Home, which is what START is in a pack."""
    if isinstance(thing, dict):
        return {k: (re.sub(r"\bgo:" + re.escape(start) + r"\b", "go:home", v) if k == "do" and isinstance(v, str) else steps(v, start)) for k, v in thing.items()}
    if isinstance(thing, list):
        return [steps(v, start) for v in thing]
    return thing


# the settings a pack may give opening values for, and what each can be (anything else in "start" is a slip)
ONOFF = ("on", "off")
START = {"scan": ONOFF, "touch": ONOFF, "direct": ONOFF, "voice": ONOFF, "sound": ONOFF, "head": ONOFF,
         "head_how": ("dwell", "blink", "mouth"), "sound_level": (1, 10), "start": (0, 10000), "step": (300, 20000),
         "head_x": (1, 10), "head_y": (1, 10), "head_dwell": (0, 10000), "head_reach": (0, 5), "head_pull": (0, 5)}


def opening(folder, pack):
    """A pack's "start", checked: every name one of Buttons' settings, every value one it can take. As text, which is
    how settings are kept."""
    out = {}
    for key, value in (pack.get("start") or {}).items():
        can = START.get(key)
        if can is None:
            sys.exit(f"{folder.name}: start has {key!r}, which is not one of Buttons' settings ({', '.join(sorted(START))})")
        if isinstance(value, bool):
            value = "on" if value else "off"
        if isinstance(can[0], str):
            if str(value) not in can:
                sys.exit(f"{folder.name}: start's {key} is {value!r}; it can be {' or '.join(can)}")
        elif not (isinstance(value, (int, float)) and can[0] <= value <= can[1]):
            sys.exit(f"{folder.name}: start's {key} is {value!r}; it is a number from {can[0]} to {can[1]}")
        out[key] = str(int(value)) if isinstance(value, (int, float)) else str(value)
    if pack.get("setup", "") not in ("", "plugs", "tv"):
        sys.exit(f"{folder.name}: setup is {pack['setup']!r}; it can be plugs or tv")
    return out


def make(folder):
    pack = json.loads((folder / "pack.json").read_text(encoding="utf-8"))
    name, start = pack["name"], pack["boards"][0]
    if not re.fullmatch(r"[A-Za-z][A-Za-z0-9]*", name):
        sys.exit(f"{folder.name}: a pack's name is letters and digits ({name!r})")
    boards = []
    for board_id in pack["boards"]:
        board = json.loads((HERE / "boards" / (board_id + ".json")).read_text(encoding="utf-8"))
        board.update(pack.get("change", {}).get(board_id, {}))
        board = steps(board, start)
        if board_id == start:
            board["id"] = "home"
            if "bar" not in pack.get("change", {}).get(board_id, {}):     # (Buttons' own bar leads to Buttons' Home: not here;
                board.pop("bar", None)                                    #  one the pack gives its first board is kept)
        if not board.get("game") and len(board["tiles"]) != 16:
            sys.exit(f"{folder.name}: {board_id} has {len(board['tiles'])} tiles; there are 16 places")
        boards.append(board)
    # everything else Buttons can do comes too, out of the way: the boards for setting up (Settings and what it
    # leads to: smart plugs, the TV, changing the tiles, the latest tiles and drivers), reached from a cog
    for file in json.loads((HERE / "boards" / "index.json").read_text()):
        board = json.loads((HERE / "boards" / file).read_text(encoding="utf-8"))
        if board.get("helper") and board["id"] not in pack["boards"]:
            board = steps(board, start)
            board["tiles"] = [({} if t.get("name") in (pack.get("hide") or []) else t) for t in board["tiles"]]
            if pack.get("setup") == "tv" and board["id"] == "setup":      # where a TV pack's first run lands: its way
                board["bar"] = {"name": boards[0]["name"], "do": "go:home"}   # back is to the remote, not to Settings
            boards.append(board)
    (folder / "all.json").write_text(json.dumps(boards, ensure_ascii=False), encoding="utf-8")   # what this pack fetches as its latest tiles
    text = (HERE / "Buttons.vml").read_text(encoding="utf-8")
    engine = re.search(r"^Version=(\S+)", text, re.M).group(1)
    a, b = text.index(BEGIN), text.index(END)
    drivers = next(line for line in text[a:b].splitlines() if line.startswith("DRIVERSRC = "))
    code = text[text.index("GAMESRC = ", a):b]               # (the games and their host, as Buttons carries them)
    says = {"name": name, "engine": engine, "setup": pack.get("setup", ""), "touch": pack.get("touch") is True, "start": opening(folder, pack),
            "tiles": f"https://raw.githubusercontent.com/wallisoft/buttons/main/packs/{folder.name}/all.json"}
    packed, said = json.dumps(boards, ensure_ascii=False), json.dumps(says, ensure_ascii=False)
    if "]==]" in packed + said:
        sys.exit(f"{folder.name}: a board has ]==] in it, which can't be carried")
    block = "\n".join([BEGIN + f" (the {name} pack: made from packs/{folder.name}/pack.json by tools/pack.py)", 'json = json or require("dkjson")',
                       "PACKAGED = json.decode([==[" + packed + "]==])", drivers, "PACK = json.decode([==[" + said + "]==])", code.rstrip("\n"), ""])
    text = text[:a] + block + text[b:]

    def once(pattern, new):
        nonlocal text
        text, n = re.subn(pattern, lambda m: new, text, count=1, flags=re.M)
        if n != 1:
            sys.exit(f"Buttons.vml has changed its shape: {pattern} isn't there")

    once(r"^Title=Buttons$", "Title=" + name)
    once(r"^Version=\S+$", "Version=" + pack["version"])
    once(r"^Icon=\S+$", "Icon=" + pack["icon"])
    once(r'^if VERSION == "" then VERSION = "[^"]*" end', f'if VERSION == "" then VERSION = "{pack["version"]}" end')
    text = re.sub(r"^Android(Package|Key)=.*\n", "", text, flags=re.M)          # (Buttons' own: a pack is another app)
    for carried in re.findall(r"^Carry=(.*)$", text, re.M):                     # what Buttons carries: a pack with the word game
        if any(b.get("game") == "words" for b in boards):                       # takes the word list along; any other leaves it
            for file in [f.strip() for f in carried.split(",") if f.strip()]:
                if not (folder / file).is_file() or (folder / file).read_bytes() != (HERE / file).read_bytes():
                    (folder / file).write_bytes((HERE / file).read_bytes())
        else:
            text = re.sub(r"^Carry=.*\n", "", text, flags=re.M)
    out = folder / (name + ".vml")
    if out.is_file():                                                           # its own, once it has them
        mine = re.findall(r"^Android(?:Package|Key)=.*$", out.read_text(encoding="utf-8"), re.M)
        if mine:
            text = re.sub(r"^(Icon=\S+)$", lambda m: m.group(1) + "\n" + "\n".join(mine), text, count=1, flags=re.M)
    text = f"# {name}: a pack of Buttons {engine} (made by tools/pack.py from packs/{folder.name}/pack.json: change that, or Buttons.vml, not this)\n" + text
    if not out.is_file() or out.read_text(encoding="utf-8") != text:
        out.write_text(text, encoding="utf-8")
    print(f"{name} {pack['version']}: {len(boards)} boards ({', '.join(b['name'] for b in boards)}), on Buttons {engine}")


def main(argv):
    folders = [HERE / "packs" / n for n in argv] or sorted(p for p in (HERE / "packs").iterdir() if (p / "pack.json").is_file())
    for folder in folders:
        make(folder)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
