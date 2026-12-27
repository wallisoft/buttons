// A key is a press (a switch through a switch interface types one): it starts the highlight and chooses, with
// touch anywhere on or off; a held key is one press; nothing happens while a box is being typed into.
const key = (k, more) => document.dispatchEvent(new KeyboardEvent("keydown", Object.assign({ key: k, bubbles: true }, more || {})));
const N = n => Array(n).fill(null);
const steps = [() => key(" "), () => key(" ", { repeat: true }), ...N(6), () => note(at() + "lit: " + lit() + " || " + stat()), () => key("Enter"), ...N(4),
  () => note("chosen, now on: " + first()), () => key("Shift"), null, () => note("Shift does nothing: " + stat()),
  () => tap("⚙"), () => tap("⚙"), () => tap("Ways to press"), () => tap("Touch anywhere:"), () => tap("‹"), () => tap("‹"), null, () => note("touch off: " + stat()),
  () => key(" "), null, () => note("a key still presses: " + stat())];
