// Tiles with styles, scripts and labels; the settings as tiles; the page for changing a tile.
const steps = [() => snap("home"), () => note("colours: time " + bg("What") + " | TV " + bg("TV")),
  () => tap("⚙"), () => tap("⚙"), () => tap("Touch a tile to choose"), () => tap("Done"),
  () => tap("What"), () => tap("Talk"), () => note("talk colours: help " + bg("Please help me") + " | yes " + bg("Yes") + " | no " + bg("No")), () => tap("‹"),
  () => tap("Settings"), () => snap("settings board"), () => tap("Say the names"), () => tap("Highlight faster"), () => tap("Say the names"),
  () => tap("Set up the head pointer"), () => tap("Up and down faster"), () => tap("Chooses by"), () => tap("Rest on a tile, shorter"), () => snap("head board"),
  () => tap("‹"), () => note("its bar went to: " + first()), () => tap("Help"), () => note("help: " + first()), () => tap("Back"), () => note("back, status: " + stat()),
  () => tap("‹"), () => tap("⚙"), () => tap("⚙"), () => tap("Change the tiles"), () => tap("+"), () => type(0, "Hi"), () => kind("run a script"), () => type(1, "Speak('hello ' .. "), () => tap("Add this step"),
  () => note("bad Lua: " + vis().filter(x => x.includes("Lua Buttons")).pop()),
  () => type(1, "Speak('hello ' .. Get('n')); Put('n', (tonumber(Get('n')) or 0) + 1)"), () => tap("Add this step"), () => tap("Colour"), () => tap("Colour"),
  () => snap("the tile page"), () => tap("Save"), () => tap("⚙"), () => note("Hi is " + bg("Hi")), () => tap("Hi"), () => tap("Hi"),
  () => tap("Settings"), () => tap("The TV, and the rest"), () => note("the cog's page: " + first()), () => tap("Done"), () => note("status: " + stat())];
