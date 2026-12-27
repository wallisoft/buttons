// The BoredGames pack: opens on the games, a touch plays (no stepping, no speech), and a game and back.
const btn = i => document.querySelector('[data-name="t' + i + '"]') || document.getElementById("t" + i);
const steps = [
  () => snap("first screen"),
  () => tap("Four in a Row"), null, () => note("in: " + stat() + " || " + first()),
  () => btn(40).click(), null, null, null, null, null, () => note("after a touch and the answer: " + stat()),
  () => tap("‹"), null, () => note("back: " + first()),
];
