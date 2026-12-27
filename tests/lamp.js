// The Lamp and light board: two big tiles; a light comes back the way it was left, a party included.
const geo = () => JSON.stringify([...document.querySelectorAll("button")].filter(b => b.offsetParent && b.offsetHeight > 0).map(b => [b.textContent.slice(0, 8), b.offsetLeft, b.offsetTop, b.offsetWidth, b.offsetHeight]));
const col = name => getComputedStyle([...document.querySelectorAll("button")].filter(b => b.offsetParent && b.textContent.trim() == name)[0]).color;
const steps = [() => tap("⚙"), () => tap("⚙"), () => tap("Ways to press"), () => tap("Touch a tile:"), () => tap("‹"), () => tap("Smart plugs"), () => type(0, "me@example.com"), () => type(1, "right"), () => tap("Find the plugs"), null,
  () => tap("Back"), () => tap("‹"), () => tap("Lamp and light"), () => snap("lamp board"), () => note("big: " + geo()),
  () => tap("Lamp"), null, null, null, () => note("writing, lamp on: " + col("Lamp") + ", light off: " + col("Light")), () => tap("☀"), () => note("corner went to: " + first()), () => tap("Party"), null, null, null, () => note("party going"),
  () => tap("‹"), () => note("back on: " + first()), () => tap("Lamp"), null, null, null, null, () => note("lamp off: quiet?"),
  () => tap("Lamp"), null, null, null, null, () => note("lamp on again: its party?"),
  () => tap("☀"), () => tap("Blue"), null, null, null, () => note("blue: party over?"), () => tap("‹"), () => tap("‹"), () => tap("Fan"), () => note("ordinary: " + geo())];
