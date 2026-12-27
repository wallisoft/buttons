// A game on a board: Four in a Row from Home, by one press (the highlight goes along the columns), the tablet's
// answer, a move taken back, and the way out again.
const btn = i => document.querySelector('[data-name="t' + i + '"]') || document.getElementById("t" + i);
const isOn = e => e && getComputedStyle(e).display != "none" && e.getBoundingClientRect().width > 0;
const tilesOn = () => { let n = 0; for (let i = 2; i <= 69; i++) if (isOn(btn(i))) n++; return n; };
const discs = () => { let r = 0, y = 0; for (let i = 2; i <= 43; i++) { const c = getComputedStyle(btn(i)).backgroundColor; if (c == "rgb(239, 68, 68)") r++; if (c == "rgb(250, 204, 21)") y++; } return r + " red, " + y + " yellow"; };
const steps = [
  () => tap("⚙"), () => tap("⚙"), () => tap("Ways to press"), () => tap("Touch a tile:"), () => tap("‹"), () => tap("‹"),          // (touching a tile does it, as well as one press)
  () => tap("Games"), null, () => snap("games"),
  () => tap("Four in a Row"), null,
  () => note("the board: " + tilesOn() + " tiles; " + discs() + " || " + stat() + " || " + first()),
  () => btn(40).click(), null, null, null, null, null,      // the bottom of the middle column
  () => note("after a touch and the tablet's answer: " + discs() + " || " + stat()),
  () => press(), null, null, null, null, null, null, () => note("one press, lit: " + lit() + " || " + stat()),
  null, null, null, null, () => note("lit: " + lit() + " || " + stat()),
  () => press(), null, null, null, null, null, null, null,
  () => note("after a pressed move and its answer: " + discs() + " || " + stat()),
  () => tap("Oops"), null, null, () => note("Oops: " + discs() + " || " + stat()),
  () => tap("Against: the tablet"), null, () => snap("with a friend"),
  () => tap("New game"), null, () => note("new game: " + discs() + " || " + stat()),
  () => tap("‹"), null, () => note("the way out: " + first()),
];
