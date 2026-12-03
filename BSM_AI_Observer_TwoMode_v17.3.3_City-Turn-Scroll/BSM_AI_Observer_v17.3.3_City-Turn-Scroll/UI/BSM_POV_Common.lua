-- ===========================================================================
-- Shared POV resolver + mode gate for all FullPOV UI contexts.
-- Included by each FullPOV file. Uses only Game properties so it also works
-- after PlayerManager.SetLocalPlayerAndObserver(aiID) changes GetLocalPlayer.
-- ===========================================================================

function BSM_POV_SpectatorID()
	local id = Game:GetProperty("BSM_LOCAL_SPEC")
	if id ~= nil and id >= 0 and PlayerConfigurations[id] ~= nil and PlayerConfigurations[id]:GetLeaderTypeName() == "LEADER_SPECTATOR" then
		return id
	end
	local localID = Game.GetLocalPlayer()
	if localID ~= nil and localID >= 0 and PlayerConfigurations[localID] ~= nil and PlayerConfigurations[localID]:GetLeaderTypeName() == "LEADER_SPECTATOR" then
		return localID
	end
	local n = Game:GetProperty("SPEC_NUM") or 0
	for k = 1, n do
		local sid = Game:GetProperty("SPEC_ID_"..k)
		if sid ~= nil and PlayerConfigurations[sid] ~= nil and PlayerConfigurations[sid]:GetLeaderTypeName() == "LEADER_SPECTATOR" then
			return sid
		end
	end
	return nil
end

function BSM_POV_TargetPlayer()
	-- Gameplay authoritative: SPECTATOR means no AI target, even if the UI
	-- hint failed to clear.
	if Game:GetProperty("BSM_MODE") == "SPECTATOR" then return nil end

	-- UI-side immediate hint (Game:SetProperty is nil in the patched UI context).
	local uiTarget = GameConfiguration.GetValue("BSM_UI_TARGET")
	if uiTarget == 1000 or uiTarget == -1 then return nil end
	if uiTarget ~= nil and Players[uiTarget] ~= nil and PlayerConfigurations[uiTarget] ~= nil and PlayerConfigurations[uiTarget]:GetLeaderTypeName() ~= "LEADER_SPECTATOR" and Players[uiTarget]:IsAlive() ~= false then
		return uiTarget
	end

	local id = Game:GetProperty("BSM_TARGET_PLAYER")
	if id ~= nil and id ~= -1 and id ~= 1000 and Players[id] ~= nil and PlayerConfigurations[id] ~= nil and PlayerConfigurations[id]:GetLeaderTypeName() ~= "LEADER_SPECTATOR" and Players[id]:IsAlive() ~= false then
		return id
	end
	-- Compatibility with old saves that still have OBSERVER_ID_<spec>.
	-- Ignore it once an explicit BSM_MODE exists, otherwise a stale old key
	-- would resurrect AI POV after the user returned to Spectator.
	local sid = BSM_POV_SpectatorID()
	if sid ~= nil and Game:GetProperty("BSM_MODE") == nil then
		local legacy = GameConfiguration.GetValue("OBSERVER_ID_"..tostring(sid))
		if legacy ~= nil and legacy ~= -1 and legacy ~= 1000 and Players[legacy] ~= nil and PlayerConfigurations[legacy] ~= nil and PlayerConfigurations[legacy]:GetLeaderTypeName() ~= "LEADER_SPECTATOR" then
			return legacy
		end
	end
	return nil
end

function BSM_POV_PlayerID()
	return BSM_POV_TargetPlayer() or Game.GetLocalPlayer()
end

function BSM_POV_ShouldShow()
	return BSM_POV_TargetPlayer() ~= nil
end

-- Returns false (and closes the panel) in pure Spectator mode.
function BSM_POV_Gate()
	if BSM_POV_ShouldShow() then return true end
	if ContextPtr ~= nil and ContextPtr.IsVisible and ContextPtr:IsVisible() then
		if type(Close) == "function" then
			pcall(Close)
		end
		if ContextPtr.SetHide ~= nil then
			ContextPtr:SetHide(true)
		end
	end
	return false
end

-- Aliases used by the existing FullPOV bodies.
function BSM_FullSpectatorID() return BSM_POV_SpectatorID() end
function BSM_FullTargetPlayer() return BSM_POV_TargetPlayer() end
function BSM_FullPlayerID() return BSM_POV_PlayerID() end
function BSM_FullShouldShowCivUI() return BSM_POV_ShouldShow() end

-- Block player-issued operations in AI POV. AI gameplay does not use this API.
-- Phase 9 / Nov-2026 security patch: the UI table can be read-only. Never let
-- a failed assignment abort the whole FullPOV context; fall back silently and
-- log a compatibility line instead.
local BSM_OperationGuardApplied = false
if UI and UI.RequestPlayerOperation then
	local _BSM_RequestPlayerOperation = UI.RequestPlayerOperation
	BSM_OperationGuardApplied = pcall(function()
		UI.RequestPlayerOperation = function(...)
			if BSM_POV_TargetPlayer() ~= nil then return false end
			return _BSM_RequestPlayerOperation(...)
		end
	end)
end
print("BSM COMPAT [FullPOV] operation_guard="..tostring(BSM_OperationGuardApplied))

-- If the user returns to Spectator while this panel is open, close it.
local function BSM_POV_OnGameCoreEvent()
	if BSM_POV_ShouldShow() then return end
	if ContextPtr ~= nil and ContextPtr.IsVisible and ContextPtr:IsVisible() then
		if type(Close) == "function" then
			pcall(Close)
		end
		if ContextPtr.SetHide ~= nil then
			ContextPtr:SetHide(true)
		end
	end
end

Events.GameCoreEventPublishComplete.Add(BSM_POV_OnGameCoreEvent)

print("BSM COMPAT [FullPOV] common loaded; RequestPlayerOperation="..tostring(UI~=nil and UI.RequestPlayerOperation~=nil))
