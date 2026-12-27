// Snap: a game with a clock. Cards turn by themselves; any press is "Snap" (here, one that is wrong, since which
// cards come is chance); and the game goes on.
const btn = i => document.querySelector('[data-name="t' + i + '"]') || document.getElementById("t" + i);
const cards = () => btn(2).textContent.trim() + " | " + btn(3).textContent.trim();
const steps = [
  () => tap("⚙"), () => tap("⚙"), () => tap("Ways to press"), () => tap("Touch a tile:"), () => tap("‹"), () => tap("‹"),
  () => tap("Games"), null, () => tap("Snap"), null,
  () => note("opened: [" + cards() + "] || " + stat()),
  null, null, null, null, null, null, () => note("two seconds on: [" + cards() + "]"),
  null, null, null, null, null, () => note("four seconds on: [" + cards() + "] || " + stat()),
  () => { window.__same = btn(2).textContent.trim() == btn(3).textContent.trim(); press(); }, null,
  () => note("a press (the cards " + (window.__same ? "matched" : "did not match") + "): [" + cards() + "] || " + stat()),
  null, null, null, null, null, null, null, null, null, null, () => note("it goes on: [" + cards() + "] || " + stat()),
  () => tap("‹"), null, () => note("out: " + first()),
];
