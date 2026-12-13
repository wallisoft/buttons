# Buttons

**One big button to run the telly, and then the rest of the room.**

Buttons is a free remote control for people who use a single switch. A highlight steps
round a few large tiles on a tablet (volume, channel, on/off, a favourite programme); press
the button when the one you want is lit. That is the whole interface.

Commercial switch-operated remotes do this well, and cost a great deal. Buttons aims to do
the same job on an ordinary Android tablet with an ordinary assistive switch, for nothing.

**Status: just started.** Nothing here works yet. The plan is in [docs/DESIGN.md](docs/DESIGN.md).

## What it will do

- **Scan and select.** One switch, a tap anywhere on the screen, or a key. The scan speed,
  the number of tiles and their size are set per person.
- **Drive the TV over the home network**, starting with Samsung smart TVs, with no extra
  hardware. Other makes follow as drivers (see [docs/DRIVERS.md](docs/DRIVERS.md)).
- **Drive anything with an infrared remote** through a small Wi-Fi infrared blaster, as the
  fallback that works with every set.
- **Then more than the TV:** lamps, plugs, a fan, through a home hub such as Home Assistant,
  each one just another tile.

## Who it is for

Anyone who finds a normal remote hard or impossible to use, and the families, carers and
occupational therapists who set things up for them. It is meant to be set up by someone
without technical training, in a few minutes.

## What it is not

It is not a medical device, and it is not a replacement for equipment someone already
relies on. A tablet needs charging and can be knocked over; a purpose-built switch remote
cannot. Use Buttons as a second option or a spare until it has earned more than that.

## Free, everywhere

Buttons is free to use, copy, change and share, for any purpose, under the
[MIT licence](LICENSE). No accounts, no subscription, no adverts, and nothing leaves the
home network.

## Part of the family

Buttons is a [Visualised](https://visualised.io) app from Wallisoft, alongside Bob, Pat,
Kato and the others. He is the pantomime pageboy: pillbox hat, always on hand.

## The tiles

The tiles are on boards, and each board is a file in `boards/` (`home.json`, `tv.json`, `radio.json`, `talk.json`...): sixteen places, each a
tile with a name and what it does, or empty. A tile is given steps: press a TV key (`tv:volume_up`), go to a channel by
number (`tv:digits:14`), have the TV on or off (`tv:on`, `tv:off`), open an app on it (`tv:app:netflix`), say
something aloud (`say:I'm thirsty`), wait (`wait:3`), or show another board (`go:talk`). Several steps go
one after another, `tv:on; wait:3; tv:digits:702`, and `x5` repeats one. No variables, no ifs: a tile should be
readable by whoever looks after the person using it. A press while the steps are running stops them. `tools/boards.py` puts them into the app, which
carries a copy, and into `boards/all.json`, which Settings > Get the latest tiles fetches from here.

Any tile can be changed on the phone (Settings > Change the tiles): its name, what it does, or leave the place
empty. A board changed on a phone is never overwritten by a fetch; "Put this whole board back as it came" undoes it.

Buttons opens on Home, a board whose tiles lead to the others; the bar along the top of each leads back. Neither
is built in: Home is a board like any other, and the bar is a tile (`"bar": {"name": "Home", "do": "go:home"}`), so the
first screen can be whatever suits the person using it.
