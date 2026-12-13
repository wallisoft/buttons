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
    if len(argv) != 1:
        print(__doc__)
        return 2
    version = argv[0]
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
            for f in sorted((HERE / "site").iterdir()):
                if f.name == "index.html":
                    text = re.sub(r"version [0-9][0-9.]*[0-9]", "version " + version, f.read_text(encoding="utf-8"))
                    z.writestr("index.html", text)
                elif f.is_file():
                    z.write(f, f.name)
        got = mcp._call("POST", {"site": SITE, "merge": "1"}, {"zip": str(pages), "apk": str(APK)})
    if not got.get("ok"):
        print("vml.onl said no: " + str(got.get("error") or got))
        return 1
    print(f"Buttons {version} is at {got.get('url')}: {got.get('files')} pages, and the app ({got.get('apk_bytes', 0) // 1024} KB) at {got.get('apk')}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
