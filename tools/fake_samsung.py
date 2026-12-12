#!/usr/bin/env python3
"""A pretend Samsung TV, for testing the Samsung recipe with no Samsung in the house.

It behaves as the real set's remote-control connection is documented to: the first connection (no token) waits a
moment, as if someone pressed Allow, and hands over a token; a connection with that token is let straight in; one
with the wrong token is refused. Every key it is sent is printed. It is NOT proof the recipe works on a real set.

    fake_samsung.py [PORT]        (default 8001, plain ws://; a real set also offers wss:// on 8002)
"""
import asyncio
import json
import sys
import urllib.parse

from websockets.asyncio.server import serve
from websockets.exceptions import ConnectionClosed

TOKEN = "12345678"


async def tv(ws):
    q = urllib.parse.parse_qs(urllib.parse.urlparse(ws.request.path).query)
    given = (q.get("token") or [""])[0]
    if not ws.request.path.startswith("/api/v2/channels/samsung.remote.control"):
        print("TV: wrong address asked for:", ws.request.path, flush=True)
        return await ws.close()
    if given and given != TOKEN:
        print("TV: wrong token: refused", flush=True)
        await ws.send(json.dumps({"event": "ms.channel.unauthorized"}))
        return await ws.close()
    if not given:
        print("TV: 'Allow Buttons to connect?' ... (someone presses Allow)", flush=True)
        await asyncio.sleep(1.5)
    await ws.send(json.dumps({"event": "ms.channel.connect", "data": {"id": "fake", "token": TOKEN}}))
    print("TV: connected" + (" (token accepted)" if given else " (token handed over)"), flush=True)
    try:
        async for raw in ws:
            m = json.loads(raw)
            p = m.get("params", {})
            ok = (m.get("method") == "ms.remote.control" and p.get("TypeOfRemote") == "SendRemoteKey"
                  and p.get("Cmd") == "Click")
            print("TV: key", p.get("DataOfCmd") if ok else f"?? not understood: {raw[:120]}", flush=True)
    except ConnectionClosed:
        pass
    print("TV: the remote went away", flush=True)


async def main():
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8001
    async with serve(tv, "127.0.0.1", port):
        print(f"TV: pretend Samsung listening on ws://127.0.0.1:{port}", flush=True)
        await asyncio.Future()

if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        pass
