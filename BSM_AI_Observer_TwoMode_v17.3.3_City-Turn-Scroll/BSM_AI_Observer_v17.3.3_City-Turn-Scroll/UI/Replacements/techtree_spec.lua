-- ===========================================================================
--	TechTree Replacement
--	Civilization VI, Firaxis Games
-- ===========================================================================
include("TechTree_Expansion2");
include("BSM_Observer_Data.lua");
print("TechTree For Better Spectator Mod")
-- ===========================================================================
--	GLOBALS
--	May be augmented or redefinied in a MOD's replacement file(s).
-- ===========================================================================
DATA_FIELD_PLAYERINFO	= "_PLAYERINFO";-- Holds a table with summary information on that player.


-- ===========================================================================
--	CAHED FUNCTION
-- ===========================================================================

local m_lastDiplomacyTarget = nil
local XP2_GetCurrentData = GetCurrentData;
local XP2_LateInitialize = LateInitialize;
local XP2_OnShutdown = OnShutdown;
local BASE_OnOpen = OnOpen;
local XP2_OnLocalPlayerTurnEnd = OnLocalPlayerTurnEnd;
local XP2_OnLocalPlayerTurnBegin = OnLocalPlayerTurnBegin;

-- ===========================================================================
-- LOCALS
-- ===========================================================================
local m_bspec:boolean	 = false;
local m_kMarkerIM			:table = InstanceManager:new( "PlayerMarkerInstance",	"Top",		Controls.TimelineScrollbar );

local m_ePlayer				:number= -1;
local m_kCurrentData		:table = {};				-- Current set of data.
local m_baseInitialized		:boolean = false;			-- Phase 9: defer base init in pure Spectator.


-- ===========================================================================
-- Overrides
-- ===========================================================================
function GetCurrentData( ePlayer:number, eCompletedTech:number )
    local nativePlayerID = ePlayer;
    if BSM_IsLocalSpectator() then
        local targetPlayerID = BSM_GetObservedPlayerID();
        if targetPlayerID == nil then
            print("[BSM Fix5][TechTree] No selected AI; native player=" .. tostring(nativePlayerID));
            return nil;
        end
        ePlayer = targetPlayerID;
    end
    if ePlayer == nil or Players[ePlayer] == nil then return nil; end
    print("[BSM Fix5][TechTree] GetCurrentData target=" .. tostring(ePlayer) .. " native=" .. tostring(nativePlayerID));
    return XP2_GetCurrentData(ePlayer, eCompletedTech);
end


function LateInitialize()
	m_bspec = BSM_IsLocalSpectator();
	if m_bspec and BSM_GetObservedPlayerID() == nil then
		-- Phase 9: do not call the base TechTree initializer with no AI data.
		-- It calls View(nil) and throws "attempt to index a nil value".
		-- Initialize lazily on the first AI POV selection instead.
		LuaEvents.DiplomacyRibbon_Click.Add( OnDiplomacyClick );
		Events.GameCoreEventPublishComplete.Add ( OnDiplomacyClick );
		print("[BSM Fix5][TechTree] deferred until an AI is selected");
		return
	end

	XP2_LateInitialize()
	m_baseInitialized = true

	if Game.GetLocalPlayer() == -1 or Game.GetLocalPlayer() == nil then
		return
	end

	print("[BSM Fix5][TechTree] LateInitialize local=" .. tostring(Game.GetLocalPlayer()) .. " spectator=" .. tostring(m_bspec));

	LuaEvents.DiplomacyRibbon_Click.Add( OnDiplomacyClick );
	Events.GameCoreEventPublishComplete.Add ( OnDiplomacyClick );
	-- Populate the tree immediately if an observer target was already selected.
	OnDiplomacyClick();

end

function OnLocalPlayerTurnBegin()
	if not m_baseInitialized then return end
	XP2_OnLocalPlayerTurnBegin()
end

function OnLocalPlayerTurnEnd()
	if m_kCurrentData == nil or m_kCurrentData[DATA_FIELD_PLAYERINFO] == nil then
		return
	end
	XP2_OnLocalPlayerTurnEnd()
end

function OnOpen()
	m_lastDiplomacyTarget = nil
	BASE_OnOpen()
end

function OnShutdown()
	
	if m_baseInitialized then
		XP2_OnShutdown()
	end
	
	LuaEvents.DiplomacyRibbon_Click.Remove( OnDiplomacyClick );
	Events.GameCoreEventPublishComplete.Remove ( OnDiplomacyClick );
	
end

-- ===========================================================================
-- New Function
-- ===========================================================================

Events.LocalPlayerTurnBegin.Add(function() m_lastDiplomacyTarget = nil end)

function OnDiplomacyClick()
	if not m_bspec then return; end
	local targetPlayerID = BSM_GetObservedPlayerID();
	if targetPlayerID == nil then return; end
	if targetPlayerID == m_lastDiplomacyTarget then return; end
	m_lastDiplomacyTarget = targetPlayerID
	if not m_baseInitialized then
		local ok, err = pcall(XP2_LateInitialize)
		if ok then m_baseInitialized = true end
		if not ok then
			print("[BSM Fix5][TechTree] deferred base init failed: "..tostring(err))
		end
	end
	if targetPlayerID == m_ePlayer then
		-- Rebuild the view when the tree is opened again, even for the same target.
	else
		m_ePlayer = targetPlayerID;
	end
	debugShowAllMarkers = true;
	Resize();
	m_kCurrentData = GetCurrentData(targetPlayerID);
	if m_kCurrentData ~= nil then
		print("[BSM Fix5][TechTree] View target=" .. tostring(targetPlayerID));
		View(m_kCurrentData);
	end
end
