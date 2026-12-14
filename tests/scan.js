// The stepping highlight, by touch: the lit tile is the one chosen; the bar lights first and leads back.
const N = n => Array(n).fill(null);
const steps = [() => press(), ...N(6), () => note(at() + "lit: " + lit()), () => press(), ...N(4), () => note("now on: " + first() + " || status: " + stat()),
  () => press(), ...N(10), () => note(at() + "lit: " + lit()), () => press(), () => note("status: " + stat()), ...N(5), () => note("status: " + stat()),
  () => press(), ...N(2), () => note(at() + "lit: " + lit()), () => press(), ...N(4), () => note("the bar chosen, now on: " + first())];
