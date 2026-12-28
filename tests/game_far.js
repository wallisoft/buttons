// The third way to play: a friend far away. (The pretend phone has no server to join through, so this is the way
// in, what it asks, and that a press which gets no proper answer leaves things as they were. tests/far.lua does the rest.)
const steps = [
  () => tap("⚙"), () => tap("⚙"), () => tap("Ways to press"), () => tap("Touch a tile:"), () => tap("‹"), () => tap("‹"),
  () => tap("Games"), null, () => tap("Four in a Row"), null,
  () => tap("Against: the tablet"), null, () => tap("Against: a friend"), null,
  () => snap("friend far away"),
  () => tap("Join up"), null, null, null, () => note("after a press with nobody there: " + stat()),
  () => tap("Friends"), null, () => snap("friends"),
  () => tap("My picture"), null, () => note("my picture, the next one: " + vis().filter(t => t.startsWith("My picture")).join("")),
  () => tap("‹"), null, () => note("back in the game: " + first()),
  () => tap("Friend far away"), null, () => snap("back to the tablet"),
  () => tap("‹"), null, () => tap("Pairs"), null, () => tap("Players: one"), null, () => note("a game not for far apart: " + vis().filter(t => t.startsWith("Players")).join("")),
];
