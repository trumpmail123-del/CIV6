
-- Full Two-Mode POV bridge. Each UI context is isolated, so resolve target locally.
local function BSM_FullSpectatorID()
  local localID=Game.GetLocalPlayer()
  if localID~=nil and localID>=0 and PlayerConfigurations[localID] and PlayerConfigurations[localID]:GetLeaderTypeName()=="LEADER_SPECTATOR" then return localID end
  local n=Game:GetProperty("SPEC_NUM") or 0
  for k=1,n do local id=Game:GetProperty("SPEC_ID_"..k); if id~=nil and id==localID then return id end end
  return nil
end
local function BSM_FullTargetPlayer()
  local sid=BSM_FullSpectatorID(); if sid==nil then return nil end
  local id=GameConfiguration.GetValue("OBSERVER_ID_"..tostring(sid))
  if id~=nil and id~=1000 and id~=-1 and Players[id] and PlayerConfigurations[id] and PlayerConfigurations[id]:GetLeaderTypeName()~="LEADER_SPECTATOR" then return id end
  return nil
end
local function BSM_FullPlayerID() return BSM_FullTargetPlayer() or Game.GetLocalPlayer() end
-- Block user-issued player operations while viewing an AI. AI gameplay does not use UI.RequestPlayerOperation.
if UI and UI.RequestPlayerOperation then
  local _BSM_RequestPlayerOperation=UI.RequestPlayerOperation
  UI.RequestPlayerOperation=function(...)
    if BSM_FullTargetPlayer()~=nil and BSM_FullSpectatorID()~=nil then return false end
    return _BSM_RequestPlayerOperation(...)
  end
end

-- Copyright 2018-2019, Firaxis Games.

include("SupportFunctions");

-- ===========================================================================
--	Class Table
-- ===========================================================================
CongressButton = {
	worldCongressStartFunc = nil,
	worldCongressFinishedFunc = nil,
	updateCongressButtonFunc = nil,
	localPlayerTurnBeginFunc = nil,
	localPlayerTurnEnd = nil
};


-- ===========================================================================
--	CONSTANTS
-- ===========================================================================
local WORLD_CONGRESS_STAGE_1	:number = DB.MakeHash("TURNSEG_WORLDCONGRESS_1");
local WORLD_CONGRESS_STAGE_2	:number = DB.MakeHash("TURNSEG_WORLDCONGRESS_2");
local WORLD_CONGRESS_RESOLUTION	:number = DB.MakeHash("TURNSEG_WORLDCONGRESS_RESOLUTION");


-- ===========================================================================
--	FUNCTIONS
-- ===========================================================================
function CongressButton:GetInstance(instanceManager:table, uiNewParent:table)
	local instance :table = instanceManager:GetInstance(uiNewParent);
	return CongressButton:AttachInstance(instance);
end


-- ===========================================================================
--	Essentially the "new"
-- ===========================================================================
function CongressButton:AttachInstance( instance:table )
	if instance == nil then
		UI.DataError("NIL instance passed into CongressButton:AttachInstance.  Setting the value to the ContextPtr's 'Controls'.");
		instance = Controls;
	end
	setmetatable(instance, {__index = self });
	self.Controls = instance;
	self.Controls.Button:RegisterCallback( Mouse.eLClick, OnClick );		
	self:Reset();
	self:OnUpdateCongressButton();
	
	-- Ensures call is made by "self" and uses colon so "self" is available in the function.
	self.worldCongressStartFunc		= function() self:OnWorldCongressStart(); end;
	self.worldCongressFinishedFunc	= function() self:OnWorldCongressFinished(); end;
	self.updateCongressButtonFunc	= function() self:OnUpdateCongressButton(); end;
	self.localPlayerTurnBeginFunc	= function() self:OnLocalPlayerTurnBegin(); end;
	self.localPlayerTurnEndFunc		= function() self:OnLocalPlayerTurnEnd(); end;


	-- Attach game events
	Events.WorldCongressStage1.Add(			self.worldCongressStartFunc );
	Events.WorldCongressFinished.Add(		self.worldCongressFinishedFunc );
	Events.WorldCongressRibbonUpdate.Add(	self.updateCongressButtonFunc);
	Events.LocalPlayerTurnBegin.Add(		self.localPlayerTurnBeginFunc);
	Events.LocalPlayerTurnEnd.Add(			self.localPlayerTurnEndFunc );

	return instance;
end


-- ===========================================================================
function CongressButton:Reset()
	self.Controls.ProgressMeter:SetPercent(0.0);
end

-- ===========================================================================
--	Instance Manager Callback
-- ===========================================================================
--[[ TODO: Revisit - currently this will result in an event dispatch issue internally
function CongressButton:OnResetting()
	Events.WorldCongressStage1.Remove(			self.worldCongressStartFunc );
	Events.WorldCongressFinished.Remove(		self.worldCongressFinishedFunc );
	Events.WorldCongressRibbonUpdate.Remove(	self.updateCongressButtonFunc);
	Events.LocalPlayerTurnBegin.Remove(			self.localPlayerTurnBeginFunc);
	Events.LocalPlayerTurnEnd.Remove(			self.localPlayerTurnEndFunc );	
end
]]

-- ===========================================================================
--	Game Event
-- ===========================================================================
function CongressButton:OnWorldCongressStart()
	self:OnUpdateCongressButton();
	return self;
end

-- ===========================================================================
--	Game Event
-- ===========================================================================
function CongressButton:OnWorldCongressFinished()
	self:OnUpdateCongressButton();
	return self;
end

-- ===========================================================================
--	Game Event
-- ===========================================================================
function CongressButton:OnUpdateCongressButton()
	if IsInSession() then
		self.Controls.ProgressMeter:SetPercent( 1.0 );
		self.Controls.Button:SetToolTipString( Locale.Lookup("LOC_WORLD_CONGRESS_IS_CURRENTLY_IN_SESSION") );		
	else

		local pCongressMeetingData	:table = Game.GetWorldCongress():GetMeetingStatus();
		local filled				:number = GetMeterPercentage( pCongressMeetingData );
		local turnsLeft				:number = pCongressMeetingData.TurnsLeft + 1;
		local sessionTooltip		:string = Locale.Lookup("LOC_WORLD_CONGRESS_HUD_BAR_TIME_UNTIL_NEXT_SESSION", turnsLeft);

		self.Controls.ProgressMeter:SetPercent( filled );
		self.Controls.Button:SetToolTipString( sessionTooltip );	
	end
	return self;
end

-- ===========================================================================
--	Game Event
-- ===========================================================================
function CongressButton:OnLocalPlayerTurnBegin()
	local playerID :number = BSM_FullPlayerID();
	if playerID ~= -1 then
		local pPlayer :table = Players[ playerID ];
		if pPlayer:IsHuman() then
			self:OnUpdateCongressButton();
		end
	end
	return self;
end

-- ===========================================================================
--	Game Event
-- ===========================================================================
function CongressButton:OnLocalPlayerTurnEnd()
	local playerID :number = BSM_FullPlayerID();
	if playerID ~= -1 then
		local pPlayer :table = Players[ playerID ];
		if pPlayer:IsHuman() then
			self:OnUpdateCongressButton();
		end
	end
	return self;
end

-- ===========================================================================
function GetMeterPercentage( pCongressMeetingData:table )	
	return pCongressMeetingData.Percentage/100;
end


-- ===========================================================================
function IsInSession()	
	local turnSegment :number = Game.GetCurrentTurnSegment();
	if turnSegment == WORLD_CONGRESS_STAGE_1 or turnSegment == WORLD_CONGRESS_STAGE_2 or turnSegment == WORLD_CONGRESS_RESOLUTION then
		return true;
	end
	return false;
end

-- ===========================================================================
--	UI Callback
-- ===========================================================================
function OnClick()
	if IsInSession() then
		LuaEvents.CongressButton_ResumeCongress();		
	else
		LuaEvents.CongressButton_ShowCongressResults();		
	end
end
