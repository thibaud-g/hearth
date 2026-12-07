# Hearth

Keep an eye on your WoW: Forever character from the Omarchy desktop: level and
XP to the next level, equipped gear in its quality colors, and professions.

Data comes from the Battle.net API (`profile-forever-<region>` namespace).
Blizzard updates a character when you log out, and lists it from level 10.
Hearth refreshes every ten minutes and keeps the last answer in
`~/.cache/hearth/` so it shows something offline.

## Setup

1. Create an API client at https://develop.battle.net (API Access).
2. `~/.config/wow-companion/credentials.env` (keep it `chmod 600`):

   ```
   BNET_CLIENT_ID=...
   BNET_CLIENT_SECRET=...
   ```

3. `~/.config/wow-companion/hearth.conf`:

   ```
   CHARACTER=name-surname
   REGION=eu
   ```

## Shortcuts

| Key | Action |
|---|---|
| Space / R | Refresh from Battle.net |
| ? | Show or hide the shortcuts |
| Q | Quit |

## Build

```
bin/build     # build/hearth
bin/test      # backend tests, offscreen
bin/install   # makepkg -fsi, adds Hearth to the app launcher
```
