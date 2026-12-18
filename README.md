# Umbrella Deathrun

[![Release](https://img.shields.io/github/v/release/Ayrton09/umbrella-deathrun?label=release&color=blue)](https://github.com/Ayrton09/umbrella-deathrun/releases/latest)
[![Compile](https://github.com/Ayrton09/umbrella-deathrun/actions/workflows/compile.yml/badge.svg)](https://github.com/Ayrton09/umbrella-deathrun/actions/workflows/compile.yml)
![SourceMod](https://img.shields.io/badge/SourceMod-1.12%2B-orange)
![Game](https://img.shields.io/badge/game-CS%3AS-orange)
[![License](https://img.shields.io/badge/license-GPLv3-blue)](LICENSE)

Deathrun for Counter-Strike: Source: one random terrorist every round, the rest on CT, and team changes that never restart the game, so `mp_timelimit`, the score and the frags keep going for the whole map.

**[Download the latest release](https://github.com/Ayrton09/umbrella-deathrun/releases/latest)** · [Installation](#installation) · [How it works](#how-it-works) · [ConVars](#convars) · [Map prefixes](#map-prefixes) · [Translations](#translations)

---

## Features

- **A random T every round.** When a round ends, a random player becomes the terrorist of the next round and everyone else goes to CT. Nobody is T two rounds in a row while someone else can take the turn.
- **No game restart.** Players are moved without dying, without the class menu and without losing frags or deaths, and the T team is never left empty. CS:S never runs its "Game Commencing" restart because of a team change, so the map time keeps counting down.
- **If the T leaves** (disconnects, is kicked, or another plugin moves him) in the middle of a round, the round ends as a CT win, counted on the scoreboard, and a random CT is drawn as the next T right away.
- **Only the plugin sends players to T.** Picking Terrorist or Auto-assign in the team menu puts the player in CT. The T cannot change teams, pick T again or go to spectator while there are at least 2 players.
- **Team balance off on deathrun maps.** `mp_autoteambalance` and `mp_limitteams` are kept at `0` while the plugin is active, and get their previous values back when it stops.
- **Map prefixes:** active only on maps that start with `deathrun_` or `dr_` by default. On any other map it does nothing.
- Chat messages in all 33 SourceMod languages.
- Safe to load, reload or unload with players on the server.

## Requirements

- SourceMod 1.12 or newer.
- Counter-Strike: Source.
- Only the extensions that come with SourceMod (`sdktools`, `cstrike`).

## Installation

1. Download `umbrella-deathrun-X.Y.Z.zip` from the [latest release](https://github.com/Ayrton09/umbrella-deathrun/releases/latest).
2. Extract it into the `cstrike/` folder.
3. Restart the server or change the map.

Installed files:

```text
addons/sourcemod/plugins/umbrella_deathrun.smx
addons/sourcemod/scripting/umbrella_deathrun.sp
addons/sourcemod/translations/umbrella_deathrun.phrases.txt
```

The translation file is required: without it the plugin does not load.

If your deathrun map configs set `mp_maxrounds`, the map still ends after that many rounds. Set it to `0` to let only `mp_timelimit` end the map.

## How it works

**Round end.** Half a second after a round ends, the plugin draws the next T among the players in T or CT (spectators and players still choosing a class are never drawn), moves him to T first and then moves every other T to CT. The half second lets other plugins that act on `round_end` (stats, rewards) still see the teams of the round that ended.

**No restart.** CS:S restarts the whole game ("Game Commencing") when a team had nobody able to spawn and then gets players again. That is what happens with the usual team change, which kills the player and leaves him choosing a class. Umbrella Deathrun moves players with the game's team switch instead, which keeps them alive and ready to spawn, and always fills T before emptying it.

**The T leaves during a round.** The next T is drawn among the CTs at that same moment, so the T team is never empty. If the drawn player was alive, he goes through spectator into T, without dying and without losing frags, and waits for the next round. With only players without life in T, the game itself gives the round to the CTs and adds it to the score. If the T was moved by another plugin (for example an AFK manager moving him to spectator), he dies before leaving so the game ends the round; stats plugins count it as a suicide, the same as when a living player goes to spectator from the team menu.

**The T leaves after the round ended.** Another T is drawn for the next round; no extra round is ended.

**Fewer than 2 players.** With fewer than 2 players in T or CT the plugin does not pick a T and does not lock anyone. When a second player arrives, the game does its usual start ("Game Commencing"), the same as without the plugin.

Other things to know:

- `mp_restartgame` (from an admin or another plugin) is not a round end: the T stays the same, and the map time restarts because a restart was asked for.
- If an admin command puts a second player in T or leaves CT empty, the plugin fixes the teams at the end of the round.
- Bots are treated like any other player.
- The round win is decided by the game, not by `CS_TerminateRound`, and the plugin does not touch the team score natives, which can break after game updates.

## ConVars

| ConVar | Default | Description |
| --- | --- | --- |
| `dr_enabled` | `1` | `1` turns the plugin on, `0` turns it off. |
| `dr_map_prefixes` | `deathrun_,dr_` | Comma-separated map name prefixes where the plugin is active. Empty = no map. |
| `dr_version` | | Plugin version, read only. |

ConVars are written to `cfg/sourcemod/umbrella_deathrun.cfg` on first run and can be changed at any time, without a map change. Turning the plugin off, or changing the prefixes so the current map no longer matches, stops all of it at once and gives `mp_autoteambalance` and `mp_limitteams` their previous values back. Turning it on again in the middle of a map picks a T right away if there is none.

## Map prefixes

`dr_map_prefixes` takes a comma-separated list, for example `"deathrun_, dr_, mg_dr_"`. Spaces around each prefix and empty entries are ignored, and the comparison is not case-sensitive (`DR_zombie_school` matches `dr_`). An empty list means no map.

## Translations

`umbrella_deathrun.phrases.txt` has the three chat messages (the new T, "the T is picked at random" for players who choose T, and "the T cannot change teams") in the 33 languages of SourceMod's `configs/languages.cfg`. Each player gets their own game language; a language that is not in the file falls back to the server language.

The languages other than English and Spanish have not been reviewed by native speakers yet: corrections are welcome.

## Building

Compile with SourceMod 1.12 or newer:

```text
spcomp addons/sourcemod/scripting/umbrella_deathrun.sp -o umbrella_deathrun.smx
```

Only the includes that come with SourceMod are needed.

## License

[GPLv3](LICENSE)
