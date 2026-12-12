#!/usr/bin/env python3
"""Buttons recipes: how to talk to each make of TV, written down as data.

A recipe is one small JSON file in recipes/ (and so on GitHub, where anyone can add or correct one). Buttons keeps
its own copy in a database on the device, so a new make can arrive without a new version of the app.

    recipes.py load            read recipes/ into the database
    recipes.py sync            fetch the latest from GitHub into the database
    recipes.py list            what the database holds, and what each has been tested on

Kinds: "http" (a web request per key), "websocket" (a connection the TV keeps open, usually with an Allow prompt),
"code" (too much for a recipe: a driver of its own in drivers/). "tested" lists the real sets a recipe has driven;
an empty list means it was written from the maker's documented behaviour and has not met a television yet.
"""
import json
import sqlite3
import sys
import time
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
DB = Path.home() / ".config" / "buttons" / "buttons.db"
RAW = "https://raw.githubusercontent.com/wallisoft/buttons/main/recipes/"


def db():
    DB.parent.mkdir(parents=True, exist_ok=True)
    d = sqlite3.connect(DB)
    d.execute("CREATE TABLE IF NOT EXISTS recipes (id TEXT PRIMARY KEY, make TEXT, name TEXT, kind TEXT, "
              "version INTEGER, tested TEXT, body TEXT, updated REAL)")
    d.execute("CREATE TABLE IF NOT EXISTS paired (recipe TEXT, host TEXT, token TEXT, at REAL, PRIMARY KEY (recipe, host))")
    return d


def keep(d, r):
    for need in ("id", "make", "name", "kind"):
        if not r.get(need):
            raise ValueError(f"a recipe needs {need!r}")
    d.execute("INSERT OR REPLACE INTO recipes VALUES (?,?,?,?,?,?,?,?)",
              (r["id"], r["make"], r["name"], r["kind"], int(r.get("version", 1)),
               json.dumps(r.get("tested", [])), json.dumps(r), time.time()))


def load():
    d, n = db(), 0
    for f in sorted((HERE / "recipes").glob("*.json")):
        if f.name != "index.json":
            keep(d, json.loads(f.read_text()))
            n += 1
    d.commit()
    return {"loaded": n, "from": str(HERE / "recipes")}


def sync():
    with urllib.request.urlopen(RAW + "index.json", timeout=10) as r:
        names = json.loads(r.read())
    d = db()
    for name in names:
        with urllib.request.urlopen(RAW + name, timeout=10) as r:
            keep(d, json.loads(r.read()))
    d.commit()
    return {"synced": len(names), "from": RAW}


def get(recipe_id):
    row = db().execute("SELECT body FROM recipes WHERE id = ?", (recipe_id,)).fetchone()
    return json.loads(row[0]) if row else None


def listing():
    return [{"id": i, "make": m, "kind": k, "version": v, "tested": json.loads(t)}
            for i, m, k, v, t in db().execute("SELECT id, make, kind, version, tested FROM recipes ORDER BY make")]


def token(recipe_id, host, new=None):
    d = db()
    if new is not None:
        d.execute("INSERT OR REPLACE INTO paired VALUES (?,?,?,?)", (recipe_id, host, new, time.time()))
        d.commit()
        return new
    row = d.execute("SELECT token FROM paired WHERE recipe = ? AND host = ?", (recipe_id, host)).fetchone()
    return row[0] if row else ""


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "list"
    try:
        out = {"load": load, "sync": sync, "list": listing}[cmd]()
    except KeyError:
        print(__doc__)
        sys.exit(2)
    except Exception as exc:
        out = {"error": f"{type(exc).__name__}: {exc}"}
    print(json.dumps(out, indent=1))
