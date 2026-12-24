// A Panasonic set, by its driver: Find the TV finds it beside an Android TV (a neighbour's, say) and asks which;
// the one chosen is driven a key at a time; and "What's on this Wi-Fi" lists everything that answered.
const exact = t => { const e = els(t).find(x => x.textContent.trim() === t); if (e) e.click(); else note("NOTHING EXACTLY " + t) };
const steps = [() => { window.__LAN = { hosts: { "10.0.0.23": { ports: [55000, 80], panasonic: true, name: "Lounge TV", model: "TX-49EX580B" },
                                                 "10.0.0.9": { ports: [6466, 8009], says: { name: "Living Room TV", maker: "MTC", model: "UK 4K Android TV" } },
                                                 "10.0.0.60": { ports: [80], says: { name: "", maker: "Brother", model: "HL-L2350DW" } }, "10.0.0.7": { ports: [8001, 8002] },
                                                 "10.0.0.1": { ports: [], says: { name: "EX5601-T1", maker: "ZYXEL", model: "EX5601-T1" } } } } },
  () => tap("⚙"), () => tap("⚙"), () => tap("Touch a tile:"), () => tap("TV and tiles"),
  () => exact("Find the TV"), null, null, null, () => note("two answered: " + first() + " || " + stat()),
  () => note("their tiles: " + vis().slice(2, 4).join(" | ")),
  () => tap("Panasonic TV: TX-49EX580B"), null, () => note("chosen: " + first() + " || " + stat()),
  () => exact("What's on this Wi-Fi"), null, null, null, () => note("the list: " + vis().slice(0, -2).join(" | ")), () => note("and says: " + stat()),
  () => tap("‹"), null, () => note("back: " + first()),
  () => tap("‹"), () => tap("‹"), () => tap("TV"), () => tap("Volume up"), null, () => tap("BBC Two"), null, null,
  () => tap("Film 4"), null, null, null, () => note("after keys: " + stat())];
