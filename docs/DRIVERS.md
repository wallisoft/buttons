# Buttons: drivers

A driver is the small piece that knows how to talk to one kind of device. Every driver
offers the same actions, so the scanner never needs to know what is on the other end:

- find devices of this kind on the home network
- pair with one (once), and remember it
- power, volume up and down, mute, channel up and down
- the arrow keys, OK, back and home
- open a named app, where the device can

## Planned

| Driver | Reaches | Needs | State |
|---|---|---|---|
| Samsung | Samsung smart TVs (Tizen, about 2016 onwards) | The TV on the same network; one "Allow" on the TV | Next, once there is a set to test on |
| Infrared | Anything with an infrared remote | A Wi-Fi infrared blaster near the device | Planned: the universal fallback |
| Home hub | Lamps, plugs, fans, heating | Home Assistant on the network | Planned |
| LG | LG smart TVs (webOS) | One "Allow" on the TV | Later |
| Sony | Sony Bravia | IP control switched on in the TV's settings | Later |
| Roku | Roku TVs and sticks | Nothing | Later |
| Android TV | Android TV and Google TV | A pairing code, once | Written (drivers/androidtv.py). Tested on one set: finds it, pairs, reads its state (on, volume, what is showing). A key was sent and accepted; not yet confirmed by eye |

## Samsung: working notes (not yet tested against a set)

These are notes to check against a real television, not established fact.

- The set listens on the home network for the same remote-control connection its phone app
  uses: a WebSocket on port 8001, or a secure one on port 8002 on newer sets.
- The first connection puts an "Allow this device?" prompt on the TV. Newer sets then hand
  back a token, which has to be kept and sent with every later connection.
- Keys are sent by name: KEY_VOLUP, KEY_VOLDOWN, KEY_MUTE, KEY_CHUP, KEY_CHDOWN,
  KEY_POWER, KEY_HOME, KEY_ENTER, KEY_RETURN and the four arrows.
- A set that is off or in deep standby usually drops off the network, so switching on needs
  Wake-on-LAN (its network card's address), the infrared driver, or a smart plug.
- A small web page on port 8001 describes the set (name, model), which is how to find one.

## Adding a driver

To be written once the first one exists: the aim is one short file per driver, and a test
that can be run against a real device.

## Android TV: what the first set taught us

- The TV holds its pairing code open only briefly. Whatever asks for the code must take it straight away: a
  setup screen with a box to type into, not a message passed along by someone else.
- A pairing code appearing over a programme is startling for anyone watching. Setup belongs at a time the
  person and whoever shares the room have agreed to, never sprung on them.
- Once paired, the set reports whether it is on, its volume and mute, and which app is showing, so tiles can
  show real state ("Volume 14") instead of guessing.
