-- ===========================================================================
--	ActionPanel replacement for BSM
--	All views keep manual End Turn. Switching POV must never auto-advance.
--	AI POV still blocks unit/production/congress actions through their own
--	handlers; the End Turn button itself stays usable.
-- ===========================================================================
include("ActionPanel_Expansion2");
include("BSM_Observer_Data.lua");
print("ActionPanel for Better Spectator Mod (manual End Turn in all views)")

local function BSM_EnsureEndTurnEnabled()
	if Controls.EndTurnButton ~= nil then
		Controls.EndTurnButton:SetDisabled(false)
	end
	if Controls.EndTurnButtonLabel ~= nil then
		Controls.EndTurnButtonLabel:SetDisabled(false)
	end
end

local BASE_DoEndTurn = DoEndTurn
function DoEndTurn( optionalNewBlocker:number )
	print("BSM EndTurn: AI_POV="..tostring(BSM_IsAIPOVMode()).." target="..tostring(BSM_GetObservedPlayerID()).." local="..tostring(Game.GetLocalPlayer()))
	return BASE_DoEndTurn(optionalNewBlocker)
end

local BASE_OnEndTurnClicked = OnEndTurnClicked
function OnEndTurnClicked()
	print("BSM EndTurn click: AI_POV="..tostring(BSM_IsAIPOVMode()).." target="..tostring(BSM_GetObservedPlayerID()).." local="..tostring(Game.GetLocalPlayer()))
	return BASE_OnEndTurnClicked()
end

local BASE_OnEndTurnBlockingChanged = OnEndTurnBlockingChanged
function OnEndTurnBlockingChanged( ePrevEndTurnBlockingType:number, eNewEndTurnBlockingType:number )
	BASE_OnEndTurnBlockingChanged(ePrevEndTurnBlockingType, eNewEndTurnBlockingType)
	BSM_EnsureEndTurnEnabled()
end

local BASE_OnLocalPlayerTurnBegin = OnLocalPlayerTurnBegin
function OnLocalPlayerTurnBegin()
	BASE_OnLocalPlayerTurnBegin()
	BSM_EnsureEndTurnEnabled()
end

Events.GameCoreEventPublishComplete.Add(BSM_EnsureEndTurnEnabled)
