# Buttons: the design

This is the plan as it stands. It will change as soon as it meets a real television.

## The idea in one paragraph

A tablet shows a small grid of large tiles. A highlight moves from tile to tile at a steady
pace. The person presses their switch when the tile they want is lit, and Buttons does that
one thing: volume up, next channel, open a favourite app. Everything else is detail.

## The parts

1. **The scanner (the screen).** Tiles, a highlight, a timer. Built in Visualised, so the
   same app runs on Android, Windows and Linux.
2. **The button.** Whatever the person can press reliably:
   - an assistive switch through a USB or Bluetooth switch adaptor (these arrive as a key
     press, usually Space or Enter);
   - a tap anywhere on the screen;
   - later: a head movement or a look, using the input work already done for Andy and
     Look to Talk.
3. **The drivers (what gets controlled).** One small driver per kind of device, all offering
   the same few actions. See [DRIVERS.md](DRIVERS.md).
4. **The setup screen.** For the helper, not the user: find the TV, choose the tiles, set the
   pace. Protected so it cannot be opened by accident with the switch.

## The first version: touch to start

The screen itself is the button to begin with.

- The scan is at rest until the screen is touched.
- **Half a second** after that touch, the highlight starts stepping, with a soft click at each step.
- It moves on every **1.5 seconds**.
- The next touch chooses the tile that is lit, and the scan goes back to rest.

Both times are settings, with these as the defaults.

## Asked for by the first person to see the idea

Someone who uses a single-switch remote every day showed us what hers gets wrong. Her first request:

- **Other ways to "press", alongside the button.** A blink, seen by the tablet's camera, or a short sound such
  as a grunt, heard by its microphone, should count as a press too. On a tired day or in an awkward position
  one of these may be far easier than reaching the button.
- **A balance between them.** More than one can be on at once, each with its own sensitivity, so the mix can be
  tuned to the person: mostly the button with a sound as a back-up, say.

What this needs: a blink that is deliberate (longer than an ordinary one) and a sound above the room's usual
level, so the telly itself, a cough or a passing conversation does not press anything. Both are tested and set
up with the person, and either can be switched off.

## Scanning, in detail

- **Pace.** Seconds per tile, set per person; slow is the default.
- **First-tile pause.** A longer wait on the first tile, so the start of a cycle is not missed.
- **Hold-off.** After a press, further presses are ignored for a moment, so a tremor or a
  long press counts once.
- **Repeat tiles.** Volume and channel tiles can repeat while the highlight rests on them
  after a press, so ten presses are not needed for ten steps.
- **Few tiles.** Four to six on a page. More choices go on a second page reached by a
  "More" tile, never by shrinking the tiles.
- **Feedback.** A clear highlight, an optional spoken name for each tile, and an optional
  click on selection.
- **Rest.** After a while with no presses the scan stops and waits for a press to begin
  again, so it is not flashing all evening.

## More than the telly

A lamp, a plug, a fan or the heating is just another tile: "Lamp on", "Lamp off". Buttons reaches them the same
way it reaches the TV, through a driver:

- **A home hub (Home Assistant)** is the main route. One driver, and everything the hub already knows becomes
  available as a tile.
- **Smart plugs that answer on the home network** can be driven directly, for a home with no hub.
- Tiles for things that matter (heating, a door) ask "Sure?" with a second press before acting.

## Order of work

1. A Samsung driver, proven from a script: find the set, pair with it, turn the volume up.
2. The scanner with four fixed tiles, tap or Space as the button, calling that driver.
3. The setup screen: find the TV, choose and order the tiles, set the pace.
4. The infrared blaster driver, so any set works.
5. A hub driver (Home Assistant), so lamps and plugs become tiles.
6. Switch adaptors tested, and packaging for the Play Store.

## Principles

- **Local only.** Everything happens on the home network. No account, no cloud.
- **Fail quietly and obviously.** If the TV cannot be reached the tile says so in plain
  words; nothing is retried in a loop, and nothing unexpected is sent.
- **Never the only way.** Buttons sits beside the person's existing remote or device, not
  instead of it, until it has been proven for them.
- **Set up by a helper in minutes.** If setting it up needs a manual, the setup is wrong.
