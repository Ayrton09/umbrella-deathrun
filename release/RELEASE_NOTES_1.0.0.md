# Umbrella Deathrun 1.0.0

Deathrun for Counter-Strike: Source: one random terrorist every round and team changes that never restart the game, so `mp_timelimit`, the score and the frags keep going for the whole map.

## Install

Extract `umbrella-deathrun-1.0.0.zip` into the `cstrike/` folder and restart the server or change the map. The translation file is required.

## Included Files

```text
addons/sourcemod/plugins/umbrella_deathrun.smx
addons/sourcemod/scripting/umbrella_deathrun.sp
addons/sourcemod/translations/umbrella_deathrun.phrases.txt
```

## Features

- A random T every round, drawn when the round ends; nobody is T two rounds in a row while someone else can take the turn. Everyone else goes to CT.
- Players are moved without dying, without the class menu and without losing frags or deaths, and the T team is never left empty, so the game never runs "Game Commencing" because of a team change.
- If the T leaves during a round (disconnect, kick or moved by another plugin), the round ends as a CT win, counted on the scoreboard, and the next T is drawn right away.
- Picking Terrorist or Auto-assign in the team menu puts the player in CT; the T cannot change teams, pick T again or go to spectator.
- `mp_autoteambalance` and `mp_limitteams` kept at `0` on deathrun maps and restored afterwards.
- Map prefix filter (`dr_map_prefixes`, `deathrun_,dr_` by default): on other maps the plugin does nothing.
- Chat messages in the 33 SourceMod languages.

## Notes

- Requires SourceMod 1.12 or newer. Counter-Strike: Source.
- Built against SourceMod 1.12.0-git7265.
- If your map configs set `mp_maxrounds`, the map still ends after that many rounds; set it to `0` to let only `mp_timelimit` end the map.
- A T moved out of his team by another plugin during a round (for example by an AFK manager) dies before leaving, so stats plugins count a suicide.
- Translations other than English and Spanish have not been reviewed by native speakers yet; corrections are welcome.
