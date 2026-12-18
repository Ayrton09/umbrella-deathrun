# Changelog

## 1.0.0

- First version.
- A random terrorist every round, drawn when the round ends; nobody is T two rounds in a row while someone else can take the turn.
- Team changes without killing the player, without the class menu and without touching frags or deaths, so the game never restarts and `mp_timelimit` keeps running.
- If the T leaves during a round, the round ends as a CT win and the next T is drawn right away.
- Players cannot join T from the team menu or with auto-assign, and the T cannot change teams or go to spectator.
- Team auto-balance (`mp_autoteambalance`, `mp_limitteams`) kept off on deathrun maps and restored afterwards.
- Map prefix filter (`dr_map_prefixes`, `deathrun_,dr_` by default).
- Chat messages in the 33 SourceMod languages.
