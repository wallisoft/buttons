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

## Styles and scripts

Nothing about a tile is built in. Beside its name and its steps (`"do"`), a tile can have:

- `"style": {"bg": "#B91C1C", "fg": "#FFFFFF", "size": 20}`: its own colours and size of writing;
- `"script": "Speak(os.date('It is %H:%M'))"`: Lua, run when the tile is chosen, after its steps;
- `"label": "'Count: ' .. Get('n')"`: Lua, giving what the tile says on it each time it is shown.

A board can have a `"style"` for all its tiles (with `"page"` for the background and `"lit"` and `"chosen"` for the
highlight) and `"scripts": {"name": "..."}`, which its tiles run with the step `run:name`. In a script, `Do("tv:mute")`
does steps, `Speak(text)` says something, `Go("talk")` shows a board, `Get(key)` and `Put(key, value)` keep things
between presses, and `Refresh()` shows the tiles again.

Everything is a tile. The settings are tiles (`set:voice`, `set:head:x:faster`...) on boards of their own; so is
setting up (`tv:find`, `tv:pair`, `tiles:fetch`), and the TV's pairing code is chosen on a board of sixteen tiles,
one for each character it can have. Only what needs a keyboard is a page: changing a tile, the smart plugs'
account, and the help (`open:tiles`, `open:plugs`, `open:help`).

The cog is a tile too: the board's `"corner"` (Home's, unless a board has its own). It is `"always": true`, so a
touch on it does it whichever ways of pressing are switched on, and `"twice": true`, so it takes two taps. Any tile
can be given either. The cog's script goes to Settings and calls `Helper()`: on boards marked `"helper": true`,
touching a tile then does that tile, so a carer can change things in the ordinary way, and can always get back
in. It ends on leaving for any other board.

A script can do anything the app can. So Buttons fetches boards only from this repository, and what is offered
to it is read before it goes in: send boards as pull requests.

## Trying it without a phone

`tools/try_page.py tests/tiles.js` builds the app, runs its page in a headless browser with a pretend phone (and a
pretend face, for the head pointer) behind it, does the steps in the file and prints what happened. `tests/` has
the ones the app is checked with before each change goes out.

## Smart plugs

A tile can switch a TP-Link Tapo plug or bulb: `plug:fan:toggle` (or `:on`, `:off`), where `fan` is the plug's
name in the Tapo app. Settings > Smart plugs takes the TP-Link account the plugs are set up on (it stays on the
phone: the plug checks it on every connection) and finds them. In the Tapo app, Me > Third-Party Services >
Third-Party Compatibility has to be on. TP-Link doesn't support this way in, and a firmware update can close it;
plugs that answer plain web requests (Shelly) will be the ones to recommend, once they are in.

A bulb does more: `light:lamp:toggle` (`:on`, `:off`), `:up` and `:down` (a fifth brighter or dimmer), `:50` (a
brightness, 1 to 100), a colour (`:red :orange :yellow :green :cyan :blue :purple :pink`), a white (`:warm :white
:cool`) and `:party` (a new colour every second and a half, until the light is asked anything else).
`light:all:...` is every bulb at once. The Lights board has them as tiles: name the bulbs Lamp and Main in the
Tapo app, or change the tiles to your names.

`tools/fake_tapo.py PORT` is a pretend plug for trying a client against (it needs python-kasa, whose own client
it has been checked with).

## Packs: a few boards as an app of their own

Buttons runs whatever boards it is given, so a set of boards can be an app in its own right, with its own name and
icon. A pack is a folder, `packs/NAME/`, with a `pack.json` (its name, version, icon, the boards it has, the first
being where it opens) and a `recipe.vml` for Bob. `python3 tools/pack.py` makes the pack's app (`NAME.vml`) from
`Buttons.vml` as it stands, so a pack is never a copy to keep up: it is as new as the Buttons it was made from.

A board can have a grid of its own: `"grid": [7, 6]` and its tiles are then that many squares, row by row, filling
the width (up to eight by eight), with up to four ordinary tiles beneath. A tile marked `"still": true` does nothing
and is not greyed for it (a square of a board), and the highlight steps past it. Without `grid` a board is the
sixteen places it always was. (`tests/grid.js` shows one.)

A board can be a game: `"game": "four"` and it is played on by `games/four.lua`, a file of rules that knows nothing
of screens (there are nine, on the Games board). `games/README.md` says what a rules file answers and how to add one.

A pack also says how it begins: `start` in `pack.json` gives any of Buttons' settings an opening value for that pack
(`"start": { "scan": "off", "direct": "on", "voice": "off" }`: an ordinary touch remote, no stepping, no speech), and
`setup` says what its first run opens (`plugs`: the smart-plug account; `tv`: finding the TV). So the same boards can
be one app for one press and another for everybody else; Settings can still change any of it afterwards.
`tools/pack.py` lists the settings and checks a pack's against them.

`packs/games/` is BoredGames: the Games board and its nine games as an app of its own, touched like any game.
`packs/tv/` is TV Remote: the TV board and the radio, touched like an ordinary remote. `packs/lights/` was the first: two big tiles, a lamp and a light, on and off, with the dimmer, the colours and a
party behind the sun. Everything else Buttons can do is still there, out of the way: a cog on the second board leads to Settings, and from
there to smart plugs, changing the tiles, and the latest tiles and drivers (so a new kind of device needs no new app).
