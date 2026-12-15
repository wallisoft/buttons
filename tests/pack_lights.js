// The Lights pack: opens on setting up (no account yet), then two big tiles; the sun, the settings board, its cog.
const col = name => getComputedStyle([...document.querySelectorAll("button")].filter(b => b.offsetParent && b.textContent.trim() == name)[0]).color;
const steps = [() => snap("first run"), () => type(0, "me@example.com"), () => type(1, "right"), () => tap("Find the plugs"), null,
  () => note("found: " + vis().slice(-2, -1)[0]), () => tap("Back"), () => snap("home"),
  () => tap("Lamp"), null, null, null, null, () => note("lamp on, its writing: " + col("Lamp")), () => tap("☀"), () => snap("settings board"),
  () => tap("Blue"), null, null, null, null, () => tap("⚙"), () => tap("⚙"), () => snap("behind the cog"), () => tap("TV and tiles"), () => tap("Get the latest tiles"), null, null, () => note("fetched: " + vis().slice(-2).join(" / ")),
  () => tap("‹"), () => tap("‹"), () => note("back on: " + first() + "  /  " + vis().slice(-1)[0])];
