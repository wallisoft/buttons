// Setting up, all of it tiles: the cog (two taps, always touchable) brings a helper's touch to the Settings boards;
// finding the TV; pairing by choosing the code's six characters; fetching boards. Back on Home, a touch is a press again.
const exact = t => { const e = els(t).find(x => x.textContent.trim() === t); if (e) e.click(); else note("NOTHING EXACTLY " + t) };
const steps = [() => tap("⚙"), () => note("one tap: " + stat()), () => tap("⚙"), () => note("two: " + first() + " || " + stat()),
  () => tap("TV and tiles"), () => snap("setup board"), () => exact("Pair with the TV"), null, () => note("no TV yet: " + stat()),
  () => exact("Find the TV"), null, null, () => note("found: " + stat() + " || tile: " + vis()[2]),
  () => exact("Pair with the TV"), null, () => note("pairing: " + first() + " || " + stat()),
  () => exact("7"), () => exact("3"), () => exact("A"), () => exact("8"), () => exact("B"), null, () => note("five in: " + stat()),
  () => exact("D"), null, () => note("sent: " + first() + " || " + stat()),
  () => tap("Get the latest tiles"), null, null, () => note("fetched: " + stat()),
  () => tap("‹"), () => tap("‹"), null, () => note("home: " + first() + " || " + stat()),
  () => tap("TV"), () => note("a touch on a tile is a press again: " + stat())];
