// The TV Remote pack, as a phone would open it: its opening settings (a touch does the tile; no stepping, no speech),
// the first run going straight to finding the TV, and from there to the remote and its radio page.
const steps = [
  () => snap("first screen"),
  () => note("status: " + stat()),
  () => tap("Find the TV"), null, null, null, null, null, null,
  () => snap("after Find the TV"),
  () => tap("\u2039 TV"), null,
  () => snap("the remote"),
  () => tap("Volume up"), null, null,
  () => note("after a touch on Volume up: " + stat()),
  () => tap("\u2039 Radio"), null,
  () => snap("radio"),
  () => tap("\u2039 TV"), null,
  () => note("back: " + first()),
];
