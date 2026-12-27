// Lights: bulbs by name and all together, dimming, colours, a party and its end; a light that isn't there.
const steps = [() => tap("⚙"), () => tap("⚙"), () => tap("Ways to press"), () => tap("Touch a tile:"), () => tap("‹"), () => tap("‹"),
  () => tap("Lights"), () => tap("Lamp"), () => note("no account yet: " + vis().slice(-1)[0]), () => tap("‹"), () => tap("‹"),
  () => tap("Settings"), () => tap("Smart plugs"), () => type(0, "me@example.com"), () => type(1, "right"), () => tap("Find the plugs"), null,
  () => note("found: " + vis().slice(-2, -1)[0]), () => tap("Back"), () => tap("‹"),
  () => tap("Lamp and light"), () => tap("☀"), () => snap("lights board"), () => tap("Lamp"), () => tap("Main light"), () => tap("All off"), () => tap("All on"),
  () => tap("Brighter"), () => tap("Dimmer"), () => tap("Low"), () => tap("Warm"), () => note("warm: " + vis().slice(-1)[0]), null, () => tap("Blue"), null,
  () => tap("Party"), null, null, null, null, () => note("party going"), () => tap("All off"), null, null, null, () => note("party over: " + vis().slice(-1)[0])];
