#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <entitylump>

#define PLUGIN_VERSION "1.2.0"

#define SF_DOOR_LOCKED 2048
#define RESCUE_CLOSET_PROTECT_RADIUS 160.0

public Plugin myinfo =
{
	name        = "[L4D2] CyberZoio Server Optimizer",
	author      = "CyberZoio",
	description = "Removes non-essential physics junk props, ragdolls, and breakable window glass directly from the map entity lump during OnMapInit (before entities spawn), preserving Tank hittables and map events.",
	version     = PLUGIN_VERSION,
	url         = ""
};

ConVar g_cvEnable;
ConVar g_cvRemovePhysics;
ConVar g_cvRemoveGlass;
ConVar g_cvRemoveRagdolls;
ConVar g_cvRemoveDoors;
ConVar g_cvLog;

int g_iLastTotal;
int g_iLastRemovedPhysics;
int g_iLastRemovedGlass;
int g_iLastRemovedRagdolls;
int g_iLastRemovedDoors;
char g_sLastMap[64];

// Models that Tanks can punch (hittables) or important gameplay items - NEVER remove these.
static const char g_sProtectedModelPatterns[][] =
{
	// Vehicles & Tank hittables
	"props_vehicles/",
	"car_",
	"cars/",
	"truck",
	"van_",
	"taxi",
	"police",
	"ambulance",
	"bus_",
	"tractor",
	"forklift",
	"handtruck",
	"dumpster",
	"bumpercar",
	"bumpcar",
	"atlas_break_ball",
	"statue_break_ball",
	"field_equipment_cart",
	"ibeam_breakable",
	"militiarock",
	"wrecked",
	"baggage_cart",
	"luggage_cart",
	"airport_baggage",
	"haybails",
	"haybale",
	"brick_pallet",
	"concrete_slab",
	"steel_beam",
	"shipping_container",
	"tree_trunk",
	"swamp_fallentree",
	"swamp_log",
	"log_",
	"boulder",
	"rock_",
	"generator",
	"vending_machine",
	"cola_machine",
	"refrigerator",
	"fridge",
	"pool_table",
	"billiard",
	"piano",
	"gurney",
	"hospital_bed",
	"cable_reel",
	"spool",
	"boat",
	"yacht",
	"tugboat",
	"helicopter",
	"airplane",
	"boxcar",
	"tanker",
	"bulldozer",
	"excavator",
	"crane",
	"barricade",
	"carousel",
	"coaster",
	"ferris",
	"cannon",
	"statue",
	"monument",
	"bell",
	"safe",

	// Interactive / explosive / objective / pickup props
	"gascan",
	"propanetank",
	"oxygentank",
	"explosive_barrel",
	"firework",
	"cola_bottles",
	"gnome",
	"ammo",
	"weapon_",
	"medkit",
	"first_aid",
	"pain_pills",
	"adrenaline",
	"defib",
	"molotov",
	"pipe_bomb",
	"vomitjar",
	"upgradepack",
	"laser_sight"
};

// Targetname keywords that indicate map events / objectives / scripted elements.
static const char g_sProtectedNamePatterns[][] =
{
	"alarm",
	"event",
	"crescendo",
	"panic",
	"finale",
	"escape",
	"rescue",
	"door",
	"gate",
	"bridge",
	"elevator",
	"lift",
	"scavenge",
	"gascan",
	"generator",
	"barricade",
	"blocker",
	"trigger",
	"relay",
	"director",
	"button",
	"switch",
	"chopper",
	"boat",
	"train",
	"plane",
	"car_"
};

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	if (GetEngineVersion() != Engine_Left4Dead2)
	{
		strcopy(error, err_max, "This plugin is designed for Left 4 Dead 2.");
		return APLRes_SilentFailure;
	}
	return APLRes_Success;
}

public void OnPluginStart()
{
	g_cvEnable         = CreateConVar("l4d2_cyberzoio_server_optimizer_enable",          "1", "0=Off, 1=On. Enable map entity lump optimization on map init.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvRemovePhysics  = CreateConVar("l4d2_cyberzoio_server_optimizer_remove_physics",  "1", "0=Off, 1=On. Remove movable physics junk props (keeps Tank hittables and gameplay/event props).", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvRemoveGlass    = CreateConVar("l4d2_cyberzoio_server_optimizer_remove_glass",    "1", "0=Off, 1=On. Remove breakable window glass (keeps alarm/event glass such as c1m3_mall).", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvRemoveRagdolls = CreateConVar("l4d2_cyberzoio_server_optimizer_remove_ragdolls", "1", "0=Off, 1=On. Remove static/map prop_ragdoll entities for performance.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvRemoveDoors    = CreateConVar("l4d2_cyberzoio_server_optimizer_remove_doors",    "1", "0=Off, 1=On. Remove non-essential prop_door_rotating doors (keeps saferoom, rescue closet, locked, and event doors).", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvLog            = CreateConVar("l4d2_cyberzoio_server_optimizer_log",             "1", "0=Off, 1=On. Print summary of removed lump entities on map load.", FCVAR_NOTIFY, true, 0.0, true, 1.0);

	CreateConVar("l4d2_cyberzoio_server_optimizer_version", PLUGIN_VERSION, "CyberZoio Server Optimizer version.", FCVAR_NOTIFY | FCVAR_DONTRECORD);
	AutoExecConfig(true, "l4d2_cyberzoio_server_optimizer");

	RegAdminCmd("sm_czopt_stats", Cmd_Stats, ADMFLAG_GENERIC, "Show how many entities were stripped from the current map lump.");
	RegAdminCmd("sm_czopt_aim",   Cmd_Aim,   ADMFLAG_GENERIC, "Inspect the entity you are aiming at (classname, model, hammerid, targetname).");
	RegAdminCmd("sm_czopt_near",  Cmd_Near,  ADMFLAG_GENERIC, "List all server entities near you (even without collision).");
}

public void OnMapInit(const char[] mapName)
{
	strcopy(g_sLastMap, sizeof(g_sLastMap), mapName);
	g_iLastTotal           = 0;
	g_iLastRemovedPhysics  = 0;
	g_iLastRemovedGlass    = 0;
	g_iLastRemovedRagdolls = 0;
	g_iLastRemovedDoors    = 0;

	if (!g_cvEnable.BoolValue)
	{
		return;
	}

	bool bRemovePhysics  = g_cvRemovePhysics.BoolValue;
	bool bRemoveGlass    = g_cvRemoveGlass.BoolValue;
	bool bRemoveRagdolls = g_cvRemoveRagdolls.BoolValue;
	bool bRemoveDoors    = g_cvRemoveDoors.BoolValue;

	if (!bRemovePhysics && !bRemoveGlass && !bRemoveRagdolls && !bRemoveDoors)
	{
		return;
	}

	int totalEntries = EntityLump.Length();
	g_iLastTotal = totalEntries;
	if (totalEntries <= 0)
	{
		return;
	}

	// Pass 1: Collect every targetname referenced by critical map logic, and all info_survivor_rescue positions.
	StringMap referencedNames = new StringMap();
	ArrayList rescuePositions = new ArrayList(3);
	CollectMapDependencies(totalEntries, referencedNames, rescuePositions);

	// Pass 2: Iterate backwards so EntityLump.Erase(i) does not shift unprocessed indices.
	for (int i = totalEntries - 1; i >= 0; i--)
	{
		EntityLumpEntry entry = EntityLump.Get(i);
		if (entry == null)
		{
			continue;
		}

		int category = ClassifyEntityForRemoval(entry, referencedNames, rescuePositions, bRemovePhysics, bRemoveGlass, bRemoveRagdolls, bRemoveDoors);
		delete entry;

		if (category == 1)
		{
			EntityLump.Erase(i);
			g_iLastRemovedPhysics++;
		}
		else if (category == 2)
		{
			EntityLump.Erase(i);
			g_iLastRemovedGlass++;
		}
		else if (category == 3)
		{
			EntityLump.Erase(i);
			g_iLastRemovedRagdolls++;
		}
		else if (category == 4)
		{
			EntityLump.Erase(i);
			g_iLastRemovedDoors++;
		}
	}

	delete referencedNames;
	delete rescuePositions;

	if (g_cvLog.BoolValue)
	{
		int totalRemoved = g_iLastRemovedPhysics + g_iLastRemovedGlass + g_iLastRemovedRagdolls + g_iLastRemovedDoors;
		LogMessage("[CyberZoioOpt] Map '%s': stripped %d physics props, %d glass, %d ragdolls, %d doors (total: %d / %d).",
			mapName, g_iLastRemovedPhysics, g_iLastRemovedGlass, g_iLastRemovedRagdolls, g_iLastRemovedDoors, totalRemoved, totalEntries);
	}
}

Action Cmd_Stats(int client, int args)
{
	int totalRemoved = g_iLastRemovedPhysics + g_iLastRemovedGlass + g_iLastRemovedRagdolls + g_iLastRemovedDoors;
	ReplyToCommand(client, "[CyberZoioOpt] Map '%s': stripped %d physics props, %d glass, %d ragdolls, %d doors (total: %d / %d lump entries).",
		g_sLastMap, g_iLastRemovedPhysics, g_iLastRemovedGlass, g_iLastRemovedRagdolls, g_iLastRemovedDoors, totalRemoved, g_iLastTotal);
	return Plugin_Handled;
}

Action Cmd_Aim(int client, int args)
{
	if (client <= 0 || !IsClientInGame(client))
	{
		ReplyToCommand(client, "[CyberZoioOpt] Use this command in-game.");
		return Plugin_Handled;
	}

	int ent = GetClientAimTarget(client, false);
	if (ent <= 0 || !IsValidEntity(ent))
	{
		ReplyToCommand(client, "[CyberZoioOpt] No server entity under crosshair (it is likely a prop_static or client-side prop, which uses 0 server entities).");
		return Plugin_Handled;
	}

	char classname[64], model[192], targetname[128];
	GetEntityClassname(ent, classname, sizeof(classname));
	if (HasEntProp(ent, Prop_Data, "m_ModelName"))
	{
		GetEntPropString(ent, Prop_Data, "m_ModelName", model, sizeof(model));
	}
	if (HasEntProp(ent, Prop_Data, "m_iName"))
	{
		GetEntPropString(ent, Prop_Data, "m_iName", targetname, sizeof(targetname));
	}
	int hammerId = HasEntProp(ent, Prop_Data, "m_iHammerID") ? GetEntProp(ent, Prop_Data, "m_iHammerID") : 0;
	int spawnFlags = HasEntProp(ent, Prop_Data, "m_spawnflags") ? GetEntProp(ent, Prop_Data, "m_spawnflags") : 0;

	ReplyToCommand(client, "[CyberZoioOpt] Ent %d | class='%s' | model='%s' | name='%s' | hammerid=%d | spawnflags=%d",
		ent, classname, model, targetname, hammerId, spawnFlags);
	return Plugin_Handled;
}

Action Cmd_Near(int client, int args)
{
	if (client <= 0 || !IsClientInGame(client))
	{
		ReplyToCommand(client, "[CyberZoioOpt] Use this command in-game.");
		return Plugin_Handled;
	}

	float clientPos[3], entPos[3];
	GetClientAbsOrigin(client, clientPos);

	char classname[64], model[192], targetname[128];
	int found = 0;

	for (int ent = MaxClients + 1; ent < 2048; ent++)
	{
		if (!IsValidEntity(ent) || !HasEntProp(ent, Prop_Send, "m_vecOrigin"))
		{
			continue;
		}

		GetEntPropVector(ent, Prop_Send, "m_vecOrigin", entPos);
		float dist = GetVectorDistance(clientPos, entPos);
		if (dist > 200.0)
		{
			continue;
		}

		GetEntityClassname(ent, classname, sizeof(classname));
		if (StrContains(classname, "prop_", false) == -1 && StrContains(classname, "breakable", false) == -1)
		{
			continue;
		}

		model[0] = '\0';
		targetname[0] = '\0';
		if (HasEntProp(ent, Prop_Data, "m_ModelName"))
		{
			GetEntPropString(ent, Prop_Data, "m_ModelName", model, sizeof(model));
		}
		if (HasEntProp(ent, Prop_Data, "m_iName"))
		{
			GetEntPropString(ent, Prop_Data, "m_iName", targetname, sizeof(targetname));
		}

		ReplyToCommand(client, "[CyberZoioOpt] Near (%.0fu) Ent %d | class='%s' | model='%s' | name='%s'",
			dist, ent, classname, model, targetname);
		found++;
	}

	if (found == 0)
	{
		ReplyToCommand(client, "[CyberZoioOpt] 0 server prop/breakable entities within 200 units (anything visible nearby is prop_static or client-side only = 0 server load).");
	}
	return Plugin_Handled;
}

void CollectMapDependencies(int totalEntries, StringMap referencedNames, ArrayList rescuePositions)
{
	char key[64];
	char val[256];
	char target[128];
	char inputName[64];
	char classname[64];
	char originStr[64];
	float pos[3];

	for (int i = 0; i < totalEntries; i++)
	{
		EntityLumpEntry entry = EntityLump.Get(i);
		if (entry == null)
		{
			continue;
		}

		// Record info_survivor_rescue positions so rescue closet doors are never removed
		if (entry.GetNextKey("classname", classname, sizeof(classname)) != -1
			&& StrEqual(classname, "info_survivor_rescue", false)
			&& entry.GetNextKey("origin", originStr, sizeof(originStr)) != -1
			&& ParseOriginString(originStr, pos))
		{
			rescuePositions.PushArray(pos, 3);
		}

		int kvLen = entry.Length;
		for (int k = 0; k < kvLen; k++)
		{
			entry.Get(k, key, sizeof(key), val, sizeof(val));
			if (key[0] == '\0' || val[0] == '\0')
			{
				continue;
			}

			// Entity I/O outputs: "OnTrigger" -> "targetname,Input,Param,Delay,Refire" (comma or 0x1B separator in L4D2)
			if (strncmp(key, "On", 2, false) == 0)
			{
				ExtractOutputTargetAndInput(val, target, sizeof(target), inputName, sizeof(inputName));
				if (target[0] != '\0' && target[0] != '!' && !IsNonCriticalCleanupInput(inputName))
				{
					AddLowercaseName(referencedNames, target);
				}
			}
			else if (StrEqual(key, "parentname", false)
				|| StrEqual(key, "target", false)
				|| StrEqual(key, "EntityName", false)
				|| StrEqual(key, "filtername", false)
				|| StrEqual(key, "m_iszTarget", false)
				|| StrEqual(key, "BreakableTarget", false))
			{
				if (val[0] != '!')
				{
					AddLowercaseName(referencedNames, val);
				}
			}
		}

		delete entry;
	}
}

bool ParseOriginString(const char[] originStr, float pos[3])
{
	char parts[3][24];
	if (ExplodeString(originStr, " ", parts, sizeof(parts), sizeof(parts[])) < 3)
	{
		return false;
	}
	pos[0] = StringToFloat(parts[0]);
	pos[1] = StringToFloat(parts[1]);
	pos[2] = StringToFloat(parts[2]);
	return true;
}

bool IsNearRescueCloset(EntityLumpEntry entry, ArrayList rescuePositions)
{
	int count = rescuePositions.Length;
	if (count <= 0)
	{
		return false;
	}

	char originStr[64];
	float doorPos[3], rescuePos[3];
	if (entry.GetNextKey("origin", originStr, sizeof(originStr)) == -1 || !ParseOriginString(originStr, doorPos))
	{
		// If origin can't be parsed, err on the side of safety
		return true;
	}

	for (int i = 0; i < count; i++)
	{
		rescuePositions.GetArray(i, rescuePos, 3);
		if (GetVectorDistance(doorPos, rescuePos) <= RESCUE_CLOSET_PROTECT_RADIUS)
		{
			return true;
		}
	}

	return false;
}

void ExtractOutputTargetAndInput(const char[] outputVal, char[] target, int targetMaxLen, char[] inputName, int inputMaxLen)
{
	int len = strlen(outputVal);
	int pos = 0;
	int i = 0;

	// Field 0: targetname
	for (; i < len; i++)
	{
		if (outputVal[i] == ',' || outputVal[i] == 0x1B)
		{
			i++;
			break;
		}
		if (pos < targetMaxLen - 1)
		{
			target[pos++] = outputVal[i];
		}
	}
	target[pos] = '\0';
	TrimString(target);

	// Field 1: input name
	pos = 0;
	for (; i < len; i++)
	{
		if (outputVal[i] == ',' || outputVal[i] == 0x1B)
		{
			break;
		}
		if (pos < inputMaxLen - 1)
		{
			inputName[pos++] = outputVal[i];
		}
	}
	inputName[pos] = '\0';
	TrimString(inputName);
}

bool IsNonCriticalCleanupInput(const char[] inputName)
{
	return (StrEqual(inputName, "Kill", false)
		|| StrEqual(inputName, "KillHierarchy", false)
		|| StrEqual(inputName, "Sleep", false)
		|| StrEqual(inputName, "Wake", false)
		|| StrEqual(inputName, "Break", false)
		|| StrEqual(inputName, "Dissolve", false)
		|| StrEqual(inputName, "EnableMotion", false)
		|| StrEqual(inputName, "DisableMotion", false)
		|| StrEqual(inputName, "Ignite", false)
		|| StrEqual(inputName, "Extinguish", false)
		|| StrEqual(inputName, "DisableShadow", false)
		|| StrEqual(inputName, "EnableShadow", false)
		|| StrEqual(inputName, "DisableDraw", false)
		|| StrEqual(inputName, "EnableDraw", false));
}

void AddLowercaseName(StringMap map, const char[] name)
{
	char lower[128];
	strcopy(lower, sizeof(lower), name);
	TrimString(lower);
	if (lower[0] == '\0')
	{
		return;
	}
	StringToLower(lower);
	map.SetValue(lower, 1);
}

void StringToLower(char[] str)
{
	int len = strlen(str);
	for (int i = 0; i < len; i++)
	{
		str[i] = CharToLower(str[i]);
	}
}

// Returns: 0 = Keep, 1 = Remove physics prop, 2 = Remove window glass, 3 = Remove ragdoll, 4 = Remove door
int ClassifyEntityForRemoval(EntityLumpEntry entry, StringMap referencedNames, ArrayList rescuePositions, bool bRemovePhysics, bool bRemoveGlass, bool bRemoveRagdolls, bool bRemoveDoors)
{
	char classname[64];
	if (entry.GetNextKey("classname", classname, sizeof(classname)) == -1)
	{
		return 0;
	}

	// Note: prop_door_rotating_checkpoint (saferoom doors), func_door, and func_door_rotating are NEVER matched here.
	bool isDoor          = StrEqual(classname, "prop_door_rotating", false);
	bool isRagdoll       = StrEqual(classname, "prop_ragdoll", false);
	bool isBreakableSurf = StrEqual(classname, "func_breakable_surf", false);
	bool isBreakable     = StrEqual(classname, "func_breakable", false);
	bool isPhysMulti     = StrEqual(classname, "prop_physics_multiplayer", false);
	bool isPhys          = StrEqual(classname, "prop_physics", false) || StrEqual(classname, "prop_physics_override", false);

	if (!isDoor && !isRagdoll && !isBreakableSurf && !isBreakable && !isPhysMulti && !isPhys)
	{
		return 0;
	}

	if (isDoor && !bRemoveDoors)
	{
		return 0;
	}

	if (isRagdoll && !bRemoveRagdolls)
	{
		return 0;
	}

	if ((isBreakableSurf || isBreakable) && !bRemoveGlass)
	{
		return 0;
	}

	char model[192];
	entry.GetNextKey("model", model, sizeof(model));
	StringToLower(model);

	bool isGlassProp = (isPhys || isPhysMulti) && IsWindowGlassModel(model);
	if ((isPhys || isPhysMulti) && !bRemovePhysics && !(bRemoveGlass && isGlassProp))
	{
		return 0;
	}

	// Universal safety check: NEVER remove entities involved in map logic, hierarchy, or explosions.
	if (HasProtectedLogicOrProps(entry, referencedNames, isDoor))
	{
		return 0;
	}

	// --- Regular Doors (prop_door_rotating) ---
	if (isDoor)
	{
		// Never remove checkpoint-model doors (even if misconfigured as prop_door_rotating)
		if (StrContains(model, "checkpoint", false) != -1)
		{
			return 0;
		}

		// Never remove locked doors (blocked paths, scripted/event doors, rescue closets)
		char val[32];
		if (entry.GetNextKey("spawnflags", val, sizeof(val)) != -1 && (StringToInt(val) & SF_DOOR_LOCKED) != 0)
		{
			return 0;
		}
		if (entry.GetNextKey("locked", val, sizeof(val)) != -1 && StringToInt(val) != 0)
		{
			return 0;
		}
		if (entry.GetNextKey("forceclosed", val, sizeof(val)) != -1 && StringToInt(val) != 0)
		{
			return 0;
		}

		// Never remove rescue closet doors near an info_survivor_rescue
		if (IsNearRescueCloset(entry, rescuePositions))
		{
			return 0;
		}

		return 4;
	}

	// --- Ragdolls ---
	if (isRagdoll)
	{
		return 3;
	}

	// --- Window Glass handling ---
	if (isBreakableSurf)
	{
		// surfacetype: "0" (or omitted) = Glass, "1" = Tile
		char surfType[16];
		if (entry.GetNextKey("surfacetype", surfType, sizeof(surfType)) == -1 || surfType[0] == '\0' || StringToInt(surfType) == 0)
		{
			return 2;
		}
		return 0;
	}

	if (isBreakable)
	{
		// material: "0" = Glass (matGlass). Keep wood/metal/concrete/etc. breakables.
		char material[16];
		if (entry.GetNextKey("material", material, sizeof(material)) != -1 && material[0] != '\0' && StringToInt(material) == 0)
		{
			return 2;
		}
		return 0;
	}

	// --- Physics Props handling ---
	// Always preserve Tank hittables and interactive/explosive/objective models.
	if (IsProtectedModel(model))
	{
		return 0;
	}

	if (isGlassProp && bRemoveGlass)
	{
		return 2;
	}

	if (bRemovePhysics)
	{
		return 1;
	}

	return 0;
}

bool HasProtectedLogicOrProps(EntityLumpEntry entry, StringMap referencedNames, bool isDoor = false)
{
	char key[64];
	char val[256];
	char lowerName[128];

	int kvLen = entry.Length;
	for (int k = 0; k < kvLen; k++)
	{
		entry.Get(k, key, sizeof(key), val, sizeof(val));
		if (key[0] == '\0')
		{
			continue;
		}

		// Any entity with an Output (OnBreak, OnDamaged, OnHealthChanged, OnTakeDamage, OnOpen, etc.)
		// Protects c1m3_mall alarm window/door and all crescendo/event triggers.
		if (strncmp(key, "On", 2, false) == 0 && val[0] != '\0')
		{
			return true;
		}

		// Attached to a parent entity (e.g. alarm car glass, elevator glass, vehicle parts)
		if (StrEqual(key, "parentname", false) && val[0] != '\0')
		{
			return true;
		}

		// Explosive props (barrels, canisters, etc.)
		if ((StrEqual(key, "ExplodeDamage", false) || StrEqual(key, "ExplodeRadius", false)) && StringToFloat(val) > 0.0)
		{
			return true;
		}

		// Check targetname against Pass-1 references and event keywords
		if (StrEqual(key, "targetname", false) && val[0] != '\0')
		{
			strcopy(lowerName, sizeof(lowerName), val);
			TrimString(lowerName);
			StringToLower(lowerName);

			int dummy;
			if (referencedNames.GetValue(lowerName, dummy))
			{
				return true;
			}

			if (MatchesProtectedNamePattern(lowerName, isDoor))
			{
				return true;
			}
		}
	}

	return false;
}

bool IsProtectedModel(const char[] lowerModel)
{
	if (lowerModel[0] == '\0')
	{
		return false;
	}

	for (int i = 0; i < sizeof(g_sProtectedModelPatterns); i++)
	{
		if (StrContains(lowerModel, g_sProtectedModelPatterns[i], false) != -1)
		{
			return true;
		}
	}

	return false;
}

bool IsWindowGlassModel(const char[] lowerModel)
{
	if (lowerModel[0] == '\0')
	{
		return false;
	}

	if (StrContains(lowerModel, "car_glass", false) != -1 || StrContains(lowerModel, "props_vehicles/", false) != -1)
	{
		return false;
	}

	return (StrContains(lowerModel, "glass", false) != -1 || StrContains(lowerModel, "window", false) != -1);
}

bool MatchesProtectedNamePattern(const char[] lowerName, bool isDoor = false)
{
	if (isDoor && (StrContains(lowerName, "checkpoint", false) != -1 || StrContains(lowerName, "saferoom", false) != -1 || StrContains(lowerName, "closet", false) != -1))
	{
		return true;
	}

	for (int i = 0; i < sizeof(g_sProtectedNamePatterns); i++)
	{
		// Don't skip regular doors solely because their targetname contains "door"
		if (isDoor && StrEqual(g_sProtectedNamePatterns[i], "door", false))
		{
			continue;
		}
		if (StrContains(lowerName, g_sProtectedNamePatterns[i], false) != -1)
		{
			return true;
		}
	}

	return false;
}
