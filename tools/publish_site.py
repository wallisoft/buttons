#!/usr/bin/env python3
"""Put the website and the Android app on buttons.vml.onl: Bob's "Website" card runs this.

    tools/publish_site.py VERSION

It sends the pages in site/ and the app Bob's Android card last built, so build Android first: it refuses an app
that isn't VERSION, rather than offer an old one under a new number. The page's "version N" is set to VERSION.
It needs Visualised (for the TinyWeb key that `vml onl-key` saved) and nothing else.
"""
import re
import sys
import tempfile
import zipfile
from pathlib import Path

SITE = "buttons"
HERE = Path(__file__).resolve().parent.parent
APK = Path.home() / ".cache/bob/Buttons/Android/Buttons.apk"


def main(argv):
    # the version a phone shows in its footer is written in the script as well: the two must say the same
    _src = (Path(__file__).resolve().parent.parent / "Buttons.vml").read_text(encoding="utf-8")
    _fall = re.search(r'if VERSION == "" then VERSION = "([0-9.]+)"', _src)
    if len(argv) == 1 and _fall and _fall.group(1) != argv[0]:      # (Buttons itself; a pack has its own number)
        print(f"FAILED: Buttons.vml says Version={argv[0]} but its footer would say {_fall.group(1)} on a phone: make them match")
        return 1
    if len(argv) not in (1, 2):
        print(__doc__)
        return 2
    version = argv[0]
    global SITE, APK
    name, pages_from = "Buttons", HERE / "site"
    if len(argv) == 2:                                   # a pack: python3 tools/publish_site.py VERSION lights
        import json
        pack = json.loads((HERE / "packs" / argv[1] / "pack.json").read_text(encoding="utf-8"))
        name, SITE, pages_from = pack["name"], pack["site"], HERE / "packs" / argv[1] / "site"
        APK = Path.home() / f".cache/bob/{name}/Android/{name}.apk"
    try:
        import vml  # noqa: F401
    except ImportError:
        sys.path.insert(0, str(Path.home() / "projects/vml-github"))
    from vml import mcp

    if not APK.is_file():
        print(f"There's no app to offer yet ({APK}): build Android first.")
        return 1
    with zipfile.ZipFile(APK) as z:
        inside = z.read("AndroidManifest.xml")
    if version.encode("utf-16-le") not in inside:
        print(f"The app Bob last built isn't {version}: build Android, then press this again.")
        return 1
    with tempfile.TemporaryDirectory() as tmp:
        pages = Path(tmp) / "site.zip"
        with zipfile.ZipFile(pages, "w", zipfile.ZIP_DEFLATED) as z:
            for f in sorted(pages_from.iterdir()):
                if f.name == "index.html":
                    text = re.sub(r"version [0-9][0-9.]*[0-9]", "version " + version, f.read_text(encoding="utf-8"))
                    # the button's address changes with each version (the file's name does not), so that a browser
                    # which kept an older copy from before the server said "check each time" asks for this one
                    text = re.sub(r'(downloads/[A-Za-z]+\.apk)(\?v=[0-9.]*)?"', r'\1?v=' + version + '"', text)
                    z.writestr("index.html", text)
                elif f.is_file():
                    z.write(f, f.name)
            # the app itself, to try in a browser before installing it: the very page the app is made of
            with zipfile.ZipFile(APK) as inside_apk:
                z.writestr("play/index.html", inside_apk.read("assets/app/index.html"))
                for entry in inside_apk.namelist():                 # and the files the app carries, beside it
                    if entry.startswith("assets/app/carried/"):
                        z.writestr("play/" + entry[len("assets/app/"):], inside_apk.read(entry))
        got = mcp._call("POST", {"site": SITE, "merge": "1"}, {"zip": str(pages), "apk": str(APK)})
    if not got.get("ok"):
        print("vml.onl said no: " + str(got.get("error") or got))
        return 1
    print(f"{name} {version} is at {got.get('url')}: {got.get('files')} pages, and the app ({got.get('apk_bytes', 0) // 1024} KB) at {got.get('apk')}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
