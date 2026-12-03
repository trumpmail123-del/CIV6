-- ===========================================================================
--	HUD's Launch Bar XP2
--	Copyright (c) 2018-2019 Firaxis Games
-- ===========================================================================

include("LaunchBar_Expansion2");
include("BSM_Observer_Data.lua");
print("LaunchBar for BSM")


local XP2_Unsubscribe = Unsubscribe
local XP2_Subscribe = Subscribe
------------------------------------------------------------

local BSM_CIV_BUTTONS = {
	"ScienceButton", "ScienceBolt", "ScienceMeter",
	"CultureButton", "CultureBolt", "CultureMeter",
	"GovernmentButton", "GovernmentBolt",
	"GreatWorksButton", "GreatWorksBolt",
	"GreatPeopleButton", "GreatPeopleBolt",
	"ReligionButton", "ReligionBolt",
	"LaunchBar_Hook_CityStates", "LaunchBar_Hook_Espionage", "LaunchBar_Hook_Era",
}

local function BSM_SetHidden(name, hide)
	local c = Controls[name]
	if c ~= nil then c:SetHide(hide) end
end

-- Pure Spectator: map + AI list + End Turn only.
-- AI POV: restore the full vanilla launch bar so the AI's screens are reachable.
local function BSM_RefreshMode()
	if not BSM_IsLocalSpectator() then return end
	local pure = (BSM_GetObservedPlayerID() == nil)
	for _, name in ipairs(BSM_CIV_BUTTONS) do
		BSM_SetHidden(name, pure)
	end
end

function OnDiplomacyClick()
	BSM_RefreshMode()
end

function Subscribe()
	XP2_Subscribe()
	LuaEvents.DiplomacyRibbon_Click.Add( OnDiplomacyClick );
	Events.GameCoreEventPublishComplete.Add ( OnDiplomacyClick );
	BSM_RefreshMode()
end

function Unsubscribe()
	XP2_Unsubscribe()
	LuaEvents.DiplomacyRibbon_Click.Remove( OnDiplomacyClick );
	Events.GameCoreEventPublishComplete.Remove ( OnDiplomacyClick );
end

LuaEvents.DiplomacyRibbon_Click.Add(BSM_RefreshMode)
Events.GameCoreEventPublishComplete.Add(BSM_RefreshMode)
