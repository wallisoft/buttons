// A board with a grid of its own (seven by six, and two tiles beneath), brought in as the latest tiles
// (--fetch tests/grid-boards.json): its squares laid out, the still ones left alone by the highlight, and an
// ordinary board of sixteen afterwards as it always was.
const btn = i => document.querySelector('[data-name="t' + i + '"]') || document.getElementById("t" + i);
const isOn = e => e && getComputedStyle(e).display != "none" && e.getBoundingClientRect().width > 0;
const tilesOn = () => { let n = 0; for (let i = 2; i <= 69; i++) if (isOn(btn(i))) n++; return n; };
const boxOf = i => { const r = btn(i).getBoundingClientRect(), p = btn(2).getBoundingClientRect(); return Math.round(r.left - p.left) + "," + Math.round(r.top - p.top) + " " + Math.round(r.width) + "x" + Math.round(r.height); };
const steps = [
  () => note("home: " + tilesOn() + " tiles on show"),
  () => tap("⚙"), () => tap("⚙"), () => tap("Ways to press"), () => tap("Touch a tile:"), () => tap("‹"), () => tap("‹"),          // (a helper's touch, as tests/tiles.js does it)
  () => tap("Settings"), () => tap("TV and tiles"), () => tap("Get the latest tiles"), null, null, null,
  () => note("fetched: " + stat()),
  () => tap("‹"), () => tap("‹"), () => snap("home again"),
  () => tap("Grid"), null,
  () => note("grid board: " + tilesOn() + " tiles on show; first square at " + boxOf(2) + ", the second at " + boxOf(3) + ", the next row at " + boxOf(9) + ", under the grid at " + boxOf(44) + " and " + boxOf(45)),
  () => note("a still square is " + getComputedStyle(btn(12)).backgroundColor + " (red, not greyed); bar: " + first()),
  () => press(), null, null, null, null, () => note("one press, the highlight starts on: " + lit()),
  null, null, null, null, null, () => note("then: " + lit()),
  null, null, null, null, () => note("then: " + lit() + " (never a still square)"),
  () => press(), null, () => note("pressed: " + stat()),
  null, null, null, null, null, null,
  () => tap("‹"), null, () => note("back home: " + tilesOn() + " tiles on show"),
  () => tap("TV"), null, () => note("TV board: " + tilesOn() + " tiles on show, second tile at " + boxOf(3)),
];
