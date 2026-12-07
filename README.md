# Hearth

Keep an eye on your WoW: Forever character from the Omarchy desktop, in a
character sheet styled after the game: gear around the character's render,
in-game style item tooltips on hover, professions as skill bars, and the
experience bar along the bottom. Gold trim replaces the Omarchy accent here.

Data comes from the Battle.net API (`profile-forever-<region>` namespace).
Blizzard updates a character when you log out, and lists it from level 10.
Hearth refreshes every ten minutes and keeps the last answer in
`~/.cache/hearth/` so it shows something offline.

## Setup

On first start Hearth asks for:

- the character's **name and surname**, its **ruleset** (Normal, PvP,
  Roleplay, Roleplay PvP) and **region**;
- a Battle.net **client ID and secret**: create a free client at
  https://develop.battle.net/access/clients. **How do I get them?** in the
  setup window walks through it step by step, and explains where to find
  existing keys again.

It checks both with Battle.net before saving, and tells you if the character
plays on a different ruleset. Change them any time from the ☰ menu
(**Change character…**) or with `C`.

Settings are stored in `~/.config/hearth/`: `hearth.conf` for the character
and `credentials.env` (readable only by you) for the API keys.

## Shortcuts

| Key | Action |
|---|---|
| Space / R | Refresh from Battle.net |
| C | Change character |
| ? | Show or hide the shortcuts |
| Q | Quit |

## Build

```
bin/build     # build/hearth
bin/test      # backend tests, offscreen
bin/install   # makepkg -fsi, adds Hearth to the app launcher
```
