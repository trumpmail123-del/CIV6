-- ===========================================================================
--	CivicsTree Replacement
--	Civilization VI, Firaxis Games
-- ===========================================================================
include("CivicsTree_Expansion2.lua");
include("BSM_Observer_Data.lua");

-- ===========================================================================
--	Add to base tables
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
local m_baseInitialized	:boolean = false;			-- Phase 9: defer base init in pure Spectator.


-- ===========================================================================
--	OVERRIDE BASE FUNCTIONS
-- ===========================================================================

-- ===========================================================================
--	Fill out live data from base game and then add IsRevealed to items.
-- ===========================================================================
function GetCurrentData( ePlayer:number )
    local nativePlayerID = ePlayer;
    if BSM_IsLocalSpectator() then
        local targetPlayerID = BSM_GetObservedPlayerID();
        if targetPlayerID == nil then
            print("[BSM Fix5][CivicsTree] No selected AI; native player=" .. tostring(nativePlayerID));
            return nil;
        end
        ePlayer = targetPlayerID;
    end
    if ePlayer == nil or Players[ePlayer] == nil then return nil; end
    print("[BSM Fix5][CivicsTree] GetCurrentData target=" .. tostring(ePlayer) .. " native=" .. tostring(nativePlayerID));
    local kData:table = XP2_GetCurrentData(ePlayer);
    local pPlayerCultureManager:table = Players[ePlayer]:GetCulture();
    if kData ~= nil and pPlayerCultureManager ~= nil then
        for type,item in pairs(g_kItemDefaults) do
            if kData[DATA_FIELD_LIVEDATA] ~= nil and kData[DATA_FIELD_LIVEDATA][type] ~= nil then
                kData[DATA_FIELD_LIVEDATA][type]["IsRevealed"] = pPlayerCultureManager:IsCivicRevealed(item.Index);
            end
        end
    end
    return kData;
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
	Events.GameCoreEventPublishComplete.Remove( OnDiplomacyClick );
	
end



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
			print("[BSM Fix5][CivicsTree] deferred base init failed: "..tostring(err))
		end
	end
	local currentData = GetCurrentData(targetPlayerID);
	if currentData ~= nil and type(View) == "function" then
		print("[BSM Fix5][CivicsTree] View target=" .. tostring(targetPlayerID));
		View(currentData);
	end
end

function LateInitialize()
	m_bspec = BSM_IsLocalSpectator();
	if m_bspec and BSM_GetObservedPlayerID() == nil then
		-- Phase 9: base CivicsTree calls View(nil) if there is no target.
		LuaEvents.DiplomacyRibbon_Click.Add( OnDiplomacyClick );
		Events.GameCoreEventPublishComplete.Add( OnDiplomacyClick );
		print("[BSM Fix5][CivicsTree] deferred until an AI is selected");
		return
	end

	XP2_LateInitialize()
	m_baseInitialized = true

	if Game.GetLocalPlayer() == -1 or Game.GetLocalPlayer() == nil then
		return
	end

	print("[BSM Fix5][CivicsTree] LateInitialize local=" .. tostring(Game.GetLocalPlayer()) .. " spectator=" .. tostring(m_bspec));

	LuaEvents.DiplomacyRibbon_Click.Add( OnDiplomacyClick );
	Events.GameCoreEventPublishComplete.Add( OnDiplomacyClick );
	-- Populate the tree immediately if an observer target was already selected.
	OnDiplomacyClick();

end
