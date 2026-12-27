// Many squares to choose from (Pairs, eight by eight) by one press: a row of them lit at a time, then along the row.
const btn = i => document.querySelector('[data-name="t' + i + '"]') || document.getElementById("t" + i);
const isOn = e => e && getComputedStyle(e).display != "none" && e.getBoundingClientRect().width > 0;
const amber = () => { const out = []; for (let i = 1; i <= 69; i++) if (isOn(btn(i)) && getComputedStyle(btn(i)).backgroundColor == "rgb(251, 191, 36)") out.push(i); return out.length + " lit" + (out.length ? " (t" + out[0] + (out.length > 1 ? " to t" + out[out.length - 1] : "") + ")" : ""); };
const faces = () => { let n = 0; for (let i = 2; i <= 65; i++) if (isOn(btn(i)) && btn(i).textContent.trim()) n++; return n; };
const steps = [
  () => tap("⚙"), () => tap("⚙"), () => tap("Ways to press"), () => tap("Touch a tile:"), () => tap("‹"), () => tap("‹"),
  () => tap("Games"), null, () => tap("Pairs"), null,
  () => tap("Easy: 4 by 4"), null, () => tap("Hard: 6 by 6"), null, () => note("size: " + [...document.querySelectorAll("button")].map(b => b.textContent.trim()).filter(t => / by /.test(t)).join("") + " || " + stat()),
  () => press(), null, null, null, null, null, null, () => note("first stop: " + amber() + " || " + stat()),
  null, null, null, null, () => note("next: " + amber() + " || " + stat()),
  null, null, null, null, () => note("next: " + amber() + " || " + stat()),
  () => press(), null, () => note("a row taken: " + stat()),
  null, null, null, () => note("along it: " + amber() + " || " + stat()),
  null, null, null, null, () => note("next: " + amber() + " || " + stat()),
  () => press(), null, null, () => note("a card turned: " + faces() + " showing || " + stat()),
];
