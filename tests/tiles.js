// Tiles with styles, scripts and labels; the settings as tiles; the page for changing a tile.
const steps = [() => snap("home"), () => note("colours: time " + bg("What") + " | TV " + bg("TV")),
  () => tap("⚙"), () => tap("⚙"), () => tap("Ways to press"), () => tap("Touch a tile:"), () => tap("‹"), () => tap("‹"),
  () => tap("What"), () => tap("Talk"), () => note("talk colours: help " + bg("Please help me") + " | yes " + bg("Yes") + " | no " + bg("No")), () => tap("‹"),
  () => tap("Settings"), () => snap("the cog's list"), () => tap("Ways to press"), () => snap("settings board"), () => tap("Say the names"), () => tap("Highlight faster"), () => tap("Say the names"),
  () => tap("Set up the head pointer"), () => tap("Up and down faster"), () => tap("Chooses by"), () => tap("Rest on a tile, shorter"), () => snap("head board"),
  () => tap("‹"), () => note("its bar went to: " + first()), () => tap("‹"), () => tap("Help"), () => note("help: " + first()), () => tap("Back"), () => note("back, status: " + stat()),
  () => tap("‹"), () => tap("⚙"), () => tap("⚙"), () => tap("Change the tiles"), () => tap("+"), () => type(0, "Hi"), () => kind("run a script"), () => type(1, "Speak('hello ' .. "), () => tap("Add this step"),
  () => note("bad Lua: " + vis().filter(x => x.includes("Lua Buttons")).pop()),
  () => type(1, "Speak('hello ' .. Get('n')); Put('n', (tonumber(Get('n')) or 0) + 1)"), () => tap("Add this step"), () => tap("Colour"), () => tap("Colour"),
  () => snap("the tile page"), () => tap("Save"), () => tap("⚙"), () => note("Hi is " + bg("Hi")), () => tap("Hi"), () => tap("Hi"),
  () => tap("Settings"), () => tap("TV and tiles"), () => note("the setup board: " + first()), () => tap("‹"), () => tap("‹"), () => note("status: " + stat())];
