// A tile made always touchable; every way of pressing switched off; the cog as the way back in.
const steps = [() => tap("⚙"), () => tap("⚙"), () => tap("Change the tiles"), () => tap("+"), () => type(0, "Bell"), () => kind("say something"),
  () => tap("Always touchable"), () => note("the button: " + vis().filter(x => x.startsWith("Always")).pop()), () => tap("Save"), () => tap("⚙"),
  () => note("after changing: " + first() + " || " + stat()), () => tap("Bell"), null, () => note("Bell, touched with touch-a-tile off: " + stat()),
  null, null, () => tap("⚙"), () => tap("⚙"), () => tap("Ways to press"), () => tap("Touch anywhere:"), () => tap("‹"), () => tap("‹"), null, () => note("all off: " + stat()),
  () => tap("TV"), null, () => note("a touch on TV does nothing: " + first() + " || " + stat()), () => tap("Bell"), null, () => note("Bell still answers: " + stat()),
  null, null, () => tap("⚙"), () => tap("⚙"), () => note("the cog still opens: " + first() + " || " + stat()), () => tap("Ways to press"), () => tap("Touch anywhere:"), () => tap("‹"), () => tap("‹"), null,
  () => note("back on: " + stat())];
