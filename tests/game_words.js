// Word Cross on the page: the board and the letters, a letter put on the star and taken back, put again and played.
// As the app is, it carries its word list and judges for itself. With --no-carried --fetch tests/words-answer.json
// it has no list and asks the server, whose answer here is a canned one ("your word scores 7, the tablet has nothing").
const btn = i => document.querySelector('[data-name="t' + i + '"]') || document.getElementById("t" + i);
const txt = i => (btn(i).innerText || btn(i).textContent || "").trim();
const isOn = e => e && getComputedStyle(e).display != "none" && e.getBoundingClientRect().width > 0;
const tilesOn = () => { let n = 0; for (let i = 2; i <= 69; i++) if (isOn(btn(i))) n++; return n; };
const rackNow = () => { let r = []; for (let i = 58; i <= 64; i++) r.push(txt(i) || "_"); return r.join(" "); };
const steps = [
  () => tap("⚙"), () => tap("⚙"), () => tap("Ways to press"), () => tap("Touch a tile:"), () => tap("‹"), () => tap("‹"),
  () => tap("Games"), null, () => snap("games"),
  () => tap("Word Cross"), null,
  () => note("the board: " + tilesOn() + " tiles; my letters: " + rackNow() + "; play square: " + txt(65) + "; top row: " + [2,3,4,5,6,7,8,9].map(txt).join(" ") + "; star: " + txt(29) + " || " + stat()),
  () => note("a board square is " + Math.round(btn(2).getBoundingClientRect().width) + " by " + Math.round(btn(2).getBoundingClientRect().height) + ", text " + getComputedStyle(btn(2)).fontSize + "; a letter " + btn(58).scrollWidth + " wide in " + btn(58).clientWidth),
  () => btn(58).click(), null, () => btn(29).click(), null,
  () => note("a letter on the star: " + txt(29) + " (" + getComputedStyle(btn(29)).backgroundColor + "); my letters: " + rackNow() + "; play square: " + txt(65) + " || " + stat()),
  () => btn(29).click(), null, () => note("taken back: star " + txt(29) + "; my letters: " + rackNow()),
  () => btn(58).click(), null, () => btn(29).click(), null, () => btn(65).click(), null, null, null, null, null, null, null, null, null, null, null, null,
  () => note("played: " + stat() + " || my letters: " + rackNow() + "; star: " + txt(29)),
  // (with the word list carried, a letter by itself is turned down here and now; then the tablet is given the first go)
  () => btn(65).click(), null, null, null, null, null, null, null, null, null, null, null, null, null, null,
  () => note("after the play square with nothing down: " + stat() + " || letters on the board: " + [...Array(56).keys()].filter(k => /^[A-Z]/.test(txt(k + 2))).length),
  () => tap("Easy"), null, () => snap("after the level tile"),
  () => tap("‹"), null, () => note("out: " + first()),
];
