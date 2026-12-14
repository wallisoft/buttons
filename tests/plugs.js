// Smart plugs: the account, finding them, a tile that switches one, a tile made in the tile page.
const steps = [() => tap("⚙"), () => tap("⚙"), () => tap("Touch a tile to choose"), () => tap("Done"),
  () => tap("Fan"), () => tap("Fan on / off"), () => note("no account yet: " + vis().slice(-1)[0]), () => tap("‹"),
  () => tap("Settings"), () => tap("Smart plugs"), () => snap("plugs page"), () => tap("Find the plugs"), () => note("empty: " + vis().slice(-2, -1)[0]),
  () => type(0, "me@example.com"), () => type(1, "wrong"), () => tap("Find the plugs"), null, () => note("wrong password: " + vis().slice(-2, -1)[0]),
  () => type(1, "right"), () => tap("Find the plugs"), null, () => note("found: " + vis().slice(-2, -1)[0]), () => tap("Back"), () => note("back on: " + first()),
  () => tap("‹"), () => tap("Fan"), () => tap("Fan on / off"), () => tap("Fan on / off"), () => tap("Fan off"), () => tap("Fan on"), () => note("footer: " + vis().slice(-1)[0]),
  () => tap("‹"), () => tap("⚙"), () => tap("⚙"), () => tap("Change the tiles"), () => tap("+"), () => type(0, "Lamp"), () => kind("switch a smart plug"), () => type(1, "Lamp"), () => tap("Save"), () => tap("⚙"),
  () => tap("Lamp"), () => note("a plug not found: " + vis().slice(-1)[0])];
