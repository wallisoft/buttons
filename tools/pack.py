#!/usr/bin/env python3
"""Make a pack: Buttons with a few of the boards, and a name and an icon of its own, as an app in its own right.

    python3 tools/pack.py            every pack in packs/
    python3 tools/pack.py lights     one

A pack is a folder, packs/NAME/, with pack.json:

    name, version    what the app is called, and its own version
    icon             its picture (a PNG beside pack.json)
    boards           the boards it has (boards/ID.json), the first being where it opens: its Home
    change           (optional) for a board, anything of it to be different here: { "lights": { "corner": {...} } }
    setup            (optional) "plugs": the first run, and any press before there is an account, opens Smart plugs
    touch            (optional) true: touching a tile does that tile, from the start (there may be no Settings to say so)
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
            board.pop("bar", None)
        if len(board["tiles"]) != 16:
            sys.exit(f"{folder.name}: {board_id} has {len(board['tiles'])} tiles; there are 16 places")
        boards.append(board)
    # everything else Buttons can do comes too, out of the way: the boards for setting up (Settings and what it
    # leads to: smart plugs, the TV, changing the tiles, the latest tiles and drivers), reached from a cog
    for file in json.loads((HERE / "boards" / "index.json").read_text()):
        board = json.loads((HERE / "boards" / file).read_text(encoding="utf-8"))
        if board.get("helper") and board["id"] not in pack["boards"]:
            boards.append(steps(board, start))
    (folder / "all.json").write_text(json.dumps(boards, ensure_ascii=False), encoding="utf-8")   # what this pack fetches as its latest tiles
    text = (HERE / "Buttons.vml").read_text(encoding="utf-8")
    engine = re.search(r"^Version=(\S+)", text, re.M).group(1)
    a, b = text.index(BEGIN), text.index(END)
    drivers = next(line for line in text[a:b].splitlines() if line.startswith("DRIVERSRC = "))
    says = {"name": name, "engine": engine, "setup": pack.get("setup", ""), "touch": pack.get("touch") is True,
            "tiles": f"https://raw.githubusercontent.com/wallisoft/buttons/main/packs/{folder.name}/all.json"}
    packed, said = json.dumps(boards, ensure_ascii=False), json.dumps(says, ensure_ascii=False)
    if "]==]" in packed + said:
        sys.exit(f"{folder.name}: a board has ]==] in it, which can't be carried")
    block = "\n".join([BEGIN + f" (the {name} pack: made from packs/{folder.name}/pack.json by tools/pack.py)", 'json = json or require("dkjson")',
                       "PACKAGED = json.decode([==[" + packed + "]==])", drivers, "PACK = json.decode([==[" + said + "]==])", ""])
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
