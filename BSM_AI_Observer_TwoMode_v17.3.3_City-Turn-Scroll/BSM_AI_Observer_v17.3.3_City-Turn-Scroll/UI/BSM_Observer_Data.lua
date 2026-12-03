-- ===========================================================================
-- BSM observer state (single source of truth)
-- Gameplay writes BSM_MODE / BSM_TARGET_PLAYER / BSM_LOCAL_SPEC with
-- Game:SetProperty (available in both UI and Script contexts).
-- UI must NOT write GameConfiguration from a gameplay script: SetValue is
-- UI-only in Civ6, so all old OBSERVER_ID_* writes have been removed.
-- ===========================================================================

local function BSM_IsSpectatorPlayerID(id)
  if id == nil or id < 0 or id == 1000 then return false end
  if PlayerConfigurations[id] == nil then return false end
  return PlayerConfigurations[id]:GetLeaderTypeName() == "LEADER_SPECTATOR"
end

function BSM_GetSpectatorID()
  local id = Game:GetProperty("BSM_LOCAL_SPEC")
  if BSM_IsSpectatorPlayerID(id) then return id end
  local localID = Game.GetLocalPlayer()
  if BSM_IsSpectatorPlayerID(localID) then return localID end
  local n = Game:GetProperty("SPEC_NUM") or 0
  for k = 1, n do
    local sid = Game:GetProperty("SPEC_ID_"..k)
    if BSM_IsSpectatorPlayerID(sid) then return sid end
  end
  return nil
end

function BSM_IsValidCivilizationPlayer(id)
  if id == nil or id == -1 or id == 1000 then return false end
  if Players[id] == nil or PlayerConfigurations[id] == nil then return false end
  if PlayerConfigurations[id]:GetLeaderTypeName() == "LEADER_SPECTATOR" then return false end
  if Players[id]:IsAlive() == false then return false end
  return true
end

function BSM_SetUITarget(id)
  if GameConfiguration ~= nil and GameConfiguration.SetValue ~= nil then
    pcall(function()
      GameConfiguration.SetValue("BSM_UI_TARGET", id)
    end)
  end
end

function BSM_GetObservedPlayerID()
  -- Gameplay is authoritative. When it says SPECTATOR, ignore any stale UI
  -- hint; otherwise a failed GameConfiguration clear could leave End Turn
  -- disabled after returning to Spectator.
  if Game:GetProperty("BSM_MODE") == "SPECTATOR" then return nil end

  -- UI-side immediate hint (Game:SetProperty is nil in the patched UI context).
  local uiTarget = GameConfiguration.GetValue("BSM_UI_TARGET")
  if uiTarget == 1000 or uiTarget == -1 then return nil end
  if BSM_IsValidCivilizationPlayer(uiTarget) then return uiTarget end

  local id = Game:GetProperty("BSM_TARGET_PLAYER")
  if BSM_IsValidCivilizationPlayer(id) then return id end
  -- Compatibility with old saves / old UI that still has OBSERVER_ID_<spec>.
  -- Only use it when no explicit BSM_MODE exists; otherwise a stale old key
  -- would resurrect AI POV after the user returned to Spectator.
  local sid = BSM_GetSpectatorID()
  if sid ~= nil and Game:GetProperty("BSM_MODE") == nil then
    local legacy = GameConfiguration.GetValue("OBSERVER_ID_"..tostring(sid))
    if BSM_IsValidCivilizationPlayer(legacy) then return legacy end
  end
  return nil
end

function BSM_IsSpectatorMode()
  return BSM_GetObservedPlayerID() == nil
end

function BSM_IsAIPOVMode()
  return BSM_GetObservedPlayerID() ~= nil
end

function BSM_IsLocalSpectator()
  return BSM_GetSpectatorID() ~= nil
end

function BSM_GetMode()
  if BSM_IsAIPOVMode() then return "AI_POV" end
  return "SPECTATOR"
end
