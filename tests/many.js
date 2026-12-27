// A building's Wi-Fi with more sets than the screen holds: a page at a time, More leading on and round again; each
// set by what it calls itself (its name, maker and model number), then what it is, then its address.
const exact = t => { const e = els(t).find(x => x.textContent.trim() === t); if (e) e.click(); else note("NOTHING EXACTLY " + t) };
const hosts = {};
for (let i = 1; i <= 20; i++) hosts["10.0.0." + (10 + i)] = { ports: [6466], says: { name: "Room " + i + " TV", maker: "MTC", model: "Android TV", number: "" } };
hosts["10.0.0.5"] = { ports: [55000, 80], panasonic: true, name: "Glin's telly", model: "TX-40JX800B", says: { name: "Glin's telly", maker: "Panasonic", model: "VIERA", number: "TX-40JX800B" } };
const steps = [() => { window.__LAN = { hosts } },
  () => tap("⚙"), () => tap("⚙"), () => tap("Ways to press"), () => tap("Touch a tile:"), () => tap("‹"), () => tap("TV and tiles"),
  () => exact("What's on this Wi-Fi"), null, null, null, null,
  () => note("page 1: " + first() + " || " + vis().length + " tiles || last: " + vis().slice(-3, -2)), () => note("says: " + stat()),
  () => note("a tile: " + vis().find(t => t.includes("Glin"))),
  () => tap("More ›"), null, () => note("page 2: " + first() + " || " + vis().slice(2, -2).join(" | ")),
  () => tap("‹ Back to the first"), null, () => note("round again: " + first())];
