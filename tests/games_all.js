// Every game in turn on its board: how many tiles, what the status line asks, what is beneath; and a touched move
// in draughts, chess and pairs.
const btn = i => document.querySelector('[data-name="t' + i + '"]') || document.getElementById("t" + i);
const isOn = e => e && getComputedStyle(e).display != "none" && e.getBoundingClientRect().width > 0;
const tilesOn = () => { let n = 0; for (let i = 2; i <= 69; i++) if (isOn(btn(i))) n++; return n; };
const marked = () => { let n = 0; for (let i = 2; i <= 65; i++) if (isOn(btn(i)) && btn(i).textContent.trim()) n++; return n; };
const under = () => { const out = []; for (let i = 2; i <= 69; i++) if (isOn(btn(i)) && btn(i).getBoundingClientRect().width > 100) out.push(btn(i).textContent.trim()); return out.join(" / "); };
const look = name => [() => tap(name), null, () => note(name + ": " + tilesOn() + " tiles, " + marked() + " marked || " + stat() + " || beneath: " + under())];
const back = [() => tap("‹"), null];
const steps = [
  () => tap("⚙"), () => tap("⚙"), () => tap("Ways to press"), () => tap("Touch a tile:"), () => tap("‹"), () => tap("‹"),
  () => tap("Games"), null,
  ...look("Draughts"), () => btn(42).click(), null, () => note("  a piece picked: " + stat()), () => btn(35).click(), null, null, null, null, null, () => note("  moved, and the answer: " + marked() + " marked || " + stat()), ...back,
  ...look("Pairs"), () => btn(2).click(), null, () => btn(3).click(), null, () => note("  two cards turned: " + btn(2).textContent.trim() + " " + btn(3).textContent.trim() + " || " + stat()), ...back,
  ...look("Reversi"), ...back, ...look("Noughts and Crosses"), ...back,
  ...look("Chess"), () => btn(54).click(), null, () => btn(38).click(), null, null, null, null, null, () => note("  e4 and the answer: " + stat()), ...back,
  ...look("Battleships"), ...back, ...look("Solitaire"), ...back, ...look("Sliding Puzzle"), ...back,
];
