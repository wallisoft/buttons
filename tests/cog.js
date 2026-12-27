// The cog in an app that is simply touched (a pack that opens that way): one tap opens its short list.
const steps = [
  () => tap("⚙"), null, () => snap("one tap on the cog"),
  () => tap("About"), null, () => note("About: " + stat()),
  () => tap("Ways to press"), null, () => note("ways to press: " + first()),
  () => tap("‹"), null, () => tap("‹"), null, () => note("and out: " + first()),
];
