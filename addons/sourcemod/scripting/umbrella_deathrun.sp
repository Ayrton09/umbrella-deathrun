/*
 * Umbrella Deathrun
 *
 * Picks a random terrorist every round on deathrun maps and moves players
 * without restarting the game, so mp_timelimit keeps running.
 */

#include <sourcemod>
#include <sdktools>
#include <cstrike>

#pragma semicolon 1
#pragma newdecls required

#define PLUGIN_VERSION "1.0.0"

#define STATE_PICKING_CLASS 3   /* CCSPlayer m_iPlayerState while the player is choosing a class */
#define SWAP_DELAY          0.5 /* seconds after round_end, so round_end handlers of other plugins see the old teams */
#define CHAT_PREFIX         "\x01\x04[Deathrun]\x01 "

public Plugin myinfo =
{
	name        = "Umbrella Deathrun",
	author      = "Ayrton09",
	description = "Random terrorist every round without restarting the game",
	version     = PLUGIN_VERSION,
	url         = "https://github.com/Ayrton09/umbrella-deathrun"
};

ConVar g_cvEnabled;
ConVar g_cvPrefixes;
ConVar g_cvAutoTeamBalance;
ConVar g_cvLimitTeams;

bool   g_bActive;            /* enabled and the current map is a deathrun map */
bool   g_bForcingCvars;      /* the plugin itself is writing the team cvars */
int    g_iSavedAutoTeamBalance;
int    g_iSavedLimitTeams;

bool   g_bRoundLive;         /* a round is in progress */
int    g_iRoundT;            /* userid of the T when the last round started ("T de la ronda") */
int    g_iChosen;            /* userid of the T for the next round ("T elegido"), 0 if none */
bool   g_bSwitching;         /* team changes made by the plugin itself */
Handle g_hSwapTimer;

public void OnPluginStart()
{
	LoadTranslations("umbrella_deathrun.phrases");

	CreateConVar("dr_version", PLUGIN_VERSION, "Umbrella Deathrun version.", FCVAR_NOTIFY | FCVAR_DONTRECORD).SetString(PLUGIN_VERSION);
	g_cvEnabled = CreateConVar("dr_enabled", "1", "Enable Umbrella Deathrun.", _, true, 0.0, true, 1.0);
	g_cvPrefixes = CreateConVar("dr_map_prefixes", "deathrun_,dr_", "Comma-separated map prefixes where Deathrun is active (case-insensitive). Empty disables every map.");
	AutoExecConfig(true, "umbrella_deathrun");

	g_cvEnabled.AddChangeHook(OnSettingChanged);
	g_cvPrefixes.AddChangeHook(OnSettingChanged);

	g_cvAutoTeamBalance = FindConVar("mp_autoteambalance");
	g_cvLimitTeams = FindConVar("mp_limitteams");
	g_cvAutoTeamBalance.AddChangeHook(OnTeamCvarChanged);
	g_cvLimitTeams.AddChangeHook(OnTeamCvarChanged);

	HookEvent("round_start", Event_RoundStart, EventHookMode_PostNoCopy);
	HookEvent("round_end", Event_RoundEnd);
	HookEvent("player_spawn", Event_PlayerSpawn, EventHookMode_PostNoCopy);
	HookEvent("player_team", Event_PlayerTeam);
	AddCommandListener(Command_JoinClass, "joinclass");
	AddCommandListener(Command_JoinTeam, "jointeam");
	AddCommandListener(Command_Spectate, "spectate");

	/* Loaded in the middle of a map: assume a round is running and the current T is the T de la ronda. */
	g_bRoundLive = true;
	int t = FirstInGame(CS_TEAM_T);
	g_iRoundT = t ? GetClientUserId(t) : 0;
}

public void OnConfigsExecuted()
{
	UpdateActive();
}

public void OnMapEnd()
{
	SetActive(false);
}

public void OnPluginEnd()
{
	SetActive(false);
}

public void OnSettingChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	UpdateActive();
}

/* RF9: while active, nobody turns the team balance back on. */
public void OnTeamCvarChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (g_bActive && !g_bForcingCvars && convar.IntValue != 0)
	{
		ForceCvar(convar, 0);
	}
}

void ForceCvar(ConVar convar, int value)
{
	g_bForcingCvars = true;
	convar.IntValue = value;
	g_bForcingCvars = false;
}

void UpdateActive()
{
	bool active = g_cvEnabled.BoolValue && IsDeathrunMap();
	if (active != g_bActive)
	{
		SetActive(active);
	}
}

void SetActive(bool active)
{
	if (active == g_bActive)
	{
		return;
	}
	g_bActive = active;
	g_iChosen = 0;
	delete g_hSwapTimer;

	if (active)
	{
		/* RF9 */
		g_iSavedAutoTeamBalance = g_cvAutoTeamBalance.IntValue;
		g_iSavedLimitTeams = g_cvLimitTeams.IntValue;
		ForceCvar(g_cvAutoTeamBalance, 0);
		ForceCvar(g_cvLimitTeams, 0);
		/* RF18 */
		CheckNoTerrorist();
	}
	else
	{
		/* RF10 */
		ForceCvar(g_cvAutoTeamBalance, g_iSavedAutoTeamBalance);
		ForceCvar(g_cvLimitTeams, g_iSavedLimitTeams);
	}
}

/* Definition "mapa de deathrun": the map name starts with one of the prefixes, ignoring case. */
bool IsDeathrunMap()
{
	char map[PLATFORM_MAX_PATH], list[256], prefixes[16][64];
	GetCurrentMap(map, sizeof(map));
	g_cvPrefixes.GetString(list, sizeof(list));

	int count = ExplodeString(list, ",", prefixes, sizeof(prefixes), sizeof(prefixes[]));
	for (int i = 0; i < count; i++)
	{
		TrimString(prefixes[i]);
		int length = strlen(prefixes[i]);
		if (length > 0 && strncmp(map, prefixes[i], length, false) == 0)
		{
			return true;
		}
	}
	return false;
}

/* Definition "en juego": in T or CT and able to spawn (not choosing a class), the same rule the game uses. */
bool IsInGame(int client)
{
	return IsClientInGame(client) && !IsClientSourceTV(client) && !IsClientReplay(client)
		&& GetClientTeam(client) >= CS_TEAM_T
		&& GetEntProp(client, Prop_Send, "m_iPlayerState") != STATE_PICKING_CLASS;
}

int CountInGame()
{
	int count;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsInGame(i))
		{
			count++;
		}
	}
	return count;
}

int FirstInGame(int team)
{
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsInGame(i) && GetClientTeam(i) == team)
		{
			return i;
		}
	}
	return 0;
}

/* Random player in game (only CTs when ctOnly), never the excluded one. RF6: the T de la ronda only when nobody else can be chosen. */
int Draw(bool ctOnly, int exclude = 0)
{
	int candidates[MAXPLAYERS + 1], count;
	int roundT = GetClientOfUserId(g_iRoundT);
	bool roundTAvailable;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (i == exclude || !IsInGame(i) || (ctOnly && GetClientTeam(i) != CS_TEAM_CT))
		{
			continue;
		}
		if (i == roundT)
		{
			roundTAvailable = true;
			continue;
		}
		candidates[count++] = i;
	}

	if (count == 0)
	{
		return roundTAvailable ? roundT : 0;
	}
	return candidates[GetRandomInt(0, count - 1)];
}

/* Records the T elegido and announces it once (RF14). */
void SetChosen(int client)
{
	g_iChosen = GetClientUserId(client);
	AnnounceNewTerrorist(client);
}

/* RF4, D2: the T elegido goes to T first, then every other T in game goes to CT, so the T team is never empty. */
void ApplyChosen()
{
	int chosen = GetClientOfUserId(g_iChosen);
	if (chosen == 0)
	{
		return;
	}

	MoveToTeam(chosen, CS_TEAM_T);
	for (int i = 1; i <= MaxClients; i++)
	{
		if (i != chosen && IsInGame(i) && GetClientTeam(i) == CS_TEAM_T)
		{
			MoveToTeam(i, CS_TEAM_CT);
		}
	}
}

/* D1: CS_SwitchTeam keeps the player alive, without menus, and spawnable for the game (RF7, RF8). */
void MoveToTeam(int client, int team)
{
	if (GetClientTeam(client) != team)
	{
		g_bSwitching = true;
		CS_SwitchTeam(client, team);
		g_bSwitching = false;
	}

	/* Without a class of his team the player never respawns (T1). T classes are 1-4, CT classes 5-8. */
	int first = (team == CS_TEAM_T) ? 1 : 5;
	int playerClass = GetEntProp(client, Prop_Send, "m_iClass");
	if (playerClass < first || playerClass > first + 3)
	{
		SetEntProp(client, Prop_Send, "m_iClass", GetRandomInt(first, first + 3));
	}
}

/* RF5: at least 2 players in game, nobody in T and no T elegido (map start, plugin activated). */
void CheckNoTerrorist()
{
	if (!g_bActive || GetClientOfUserId(g_iChosen) != 0 || FirstInGame(CS_TEAM_T) != 0 || CountInGame() < 2)
	{
		return;
	}

	int chosen = Draw(true);
	if (chosen != 0)
	{
		SetChosen(chosen);
		ApplyChosen();
	}
}

public void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
	g_bRoundLive = true;
	delete g_hSwapTimer;
	g_iChosen = 0;
	int t = FirstInGame(CS_TEAM_T);
	g_iRoundT = t ? GetClientUserId(t) : 0;
	CheckNoTerrorist();
}

public void Event_RoundEnd(Event event, const char[] name, bool dontBroadcast)
{
	g_bRoundLive = false;
	if (g_bActive && event.GetInt("reason") != view_as<int>(CSRoundEnd_GameStart))
	{
		delete g_hSwapTimer;
		g_hSwapTimer = CreateTimer(SWAP_DELAY, Timer_Swap);
	}
}

/* RF1, RF4: draw the T elegido (unless one was already drawn by RF2) and swap the teams. */
public Action Timer_Swap(Handle timer)
{
	g_hSwapTimer = null;
	if (!g_bActive || CountInGame() < 2)
	{
		return Plugin_Stop;
	}

	if (GetClientOfUserId(g_iChosen) == 0)
	{
		int chosen = Draw(false);
		if (chosen == 0)
		{
			return Plugin_Stop;
		}
		SetChosen(chosen);
	}
	ApplyChosen();
	return Plugin_Stop;
}

/* OnClientDisconnect runs before the game takes the player out of his team (T1). */
public void OnClientDisconnect(int client)
{
	if (g_bActive && IsClientInGame(client))
	{
		HandleLeave(client, true, CS_TEAM_NONE);
	}
}

/* player_team is fired before the change happens, while the player is still in his old team (T1). */
public void Event_PlayerTeam(Event event, const char[] name, bool dontBroadcast)
{
	if (!g_bActive || g_bSwitching || event.GetBool("disconnect"))
	{
		return;
	}
	int client = GetClientOfUserId(event.GetInt("userid"));
	if (client != 0 && IsClientInGame(client))
	{
		HandleLeave(client, false, event.GetInt("team"));
	}
}

/*
 * RF2, RF3, RF4, RF7 (D4, D5): the T, or the T elegido before his round, is leaving.
 * Everything happens right now: a moment later the game has already seen the T team empty.
 */
void HandleLeave(int client, bool disconnect, int newTeam)
{
	bool wasT = GetClientTeam(client) == CS_TEAM_T && IsInGame(client);
	bool wasChosen = GetClientUserId(client) == g_iChosen;
	if ((!wasT && !wasChosen) || newTeam == CS_TEAM_T)
	{
		return;
	}
	if (wasChosen)
	{
		g_iChosen = 0;
	}
	if (wasT && CountTeamInGame(CS_TEAM_T, client) > 0)
	{
		return;
	}

	/* Players in game without him: after a move he may be choosing a class, so he never counts. */
	int remaining = CountInGame() - (IsInGame(client) ? 1 : 0);
	if (remaining < 2)
	{
		return;
	}

	int chosen = Draw(true, client);
	if (chosen == 0)
	{
		return;
	}
	SetChosen(chosen);

	bool live = g_bRoundLive && wasT;
	if (live && IsPlayerAlive(chosen))
	{
		/* Out of the round without a death or a frag change: the T team keeps only players without life. */
		g_bSwitching = true;
		ChangeClientTeam(chosen, CS_TEAM_SPECTATOR);
		g_bSwitching = false;
	}
	MoveToTeam(chosen, CS_TEAM_T);

	/*
	 * RF3: with only lifeless players in T the game gives the round to the CTs at its next win check.
	 * A disconnect runs that check by itself; a T moved by another plugin is still alive in T here,
	 * and his death runs it.
	 */
	if (live && !disconnect && IsPlayerAlive(client))
	{
		ForcePlayerSuicide(client);
	}
}

int CountTeamInGame(int team, int exclude)
{
	int count;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (i != exclude && IsInGame(i) && GetClientTeam(i) == team)
		{
			count++;
		}
	}
	return count;
}

public void Event_PlayerSpawn(Event event, const char[] name, bool dontBroadcast)
{
	CheckNoTerrorist();
}

public Action Command_JoinClass(int client, const char[] command, int argc)
{
	if (g_bActive)
	{
		RequestFrame(Frame_CheckNoTerrorist);
	}
	return Plugin_Continue;
}

public void Frame_CheckNoTerrorist(any data)
{
	CheckNoTerrorist();
}

/* RF11: choosing T or auto-assign goes to CT. RF12: the T cannot use the team menu. RF13: everything else is allowed. */
public Action Command_JoinTeam(int client, const char[] command, int argc)
{
	if (!g_bActive || client == 0 || !IsClientInGame(client) || argc < 1)
	{
		return Plugin_Continue;
	}

	int team = GetCmdArgInt(1);
	if (GetClientTeam(client) == CS_TEAM_T)
	{
		/* Choosing T again also counts: the game kills him and reopens the class menu, and while it is open
		   the T team has nobody able to spawn (CA8). */
		if (IsLockedTerrorist(client))
		{
			PrintToChat(client, CHAT_PREFIX ... "%T", "T Cannot Switch", client);
			return Plugin_Handled;
		}
		return Plugin_Continue;
	}

	if (team == CS_TEAM_T || team == CS_TEAM_NONE)
	{
		PrintToChat(client, CHAT_PREFIX ... "%T", "T Is Chosen", client);
		if (GetClientTeam(client) != CS_TEAM_CT)
		{
			/* The normal way into CT, class menu included (D9). */
			FakeClientCommandEx(client, "jointeam %d", CS_TEAM_CT);
		}
		return Plugin_Handled;
	}
	return Plugin_Continue;
}

public Action Command_Spectate(int client, const char[] command, int argc)
{
	if (g_bActive && client != 0 && IsClientInGame(client) && GetClientTeam(client) == CS_TEAM_T && IsLockedTerrorist(client))
	{
		PrintToChat(client, CHAT_PREFIX ... "%T", "T Cannot Switch", client);
		return Plugin_Handled;
	}
	return Plugin_Continue;
}

/* RF12 applies while there are at least 2 players in game. */
bool IsLockedTerrorist(int client)
{
	return IsInGame(client) && CountInGame() >= 2;
}

void AnnounceNewTerrorist(int client)
{
	char name[MAX_NAME_LENGTH];
	GetClientName(client, name, sizeof(name));
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && !IsFakeClient(i))
		{
			PrintToChat(i, CHAT_PREFIX ... "%T", "New T", i, name);
		}
	}
}
