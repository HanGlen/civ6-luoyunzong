-- 外交界面：韩立没有 3D 模型，游戏会拿别的领袖顶上。轮到韩立时藏掉 3D 模型，露出画着韩立的背景图。
-- 做法来自 CivFanatics 帖子 609621（Gedemon）。只影响显示，不改游戏状态。没进游戏验证。
local ANCHOR = "/InGame/DiplomacyActionView/LeaderAnchor"
local g_current = -1

local function IsHanLi(playerID)
	local config = playerID and playerID >= 0 and PlayerConfigurations[playerID]
	return config and config:GetLeaderTypeName() == "LEADER_HANLI"
end

local function Refresh()
	local anchor = ContextPtr:LookUpControl(ANCHOR)
	if anchor then anchor:SetHide(IsHanLi(g_current) == true) end
end

local function Look(playerID)
	g_current = playerID or -1
	pcall(Refresh)
end

local function OnStatement(fromPlayer, toPlayer)
	local me = Game.GetLocalPlayer()
	if fromPlayer == me then Look(toPlayer) elseif toPlayer == me then Look(fromPlayer) end
end

local function OnEnterGame()
	pcall(function()
		local anchor = ContextPtr:LookUpControl(ANCHOR)
		if anchor then anchor:RegisterWhenShown(function() pcall(Refresh) end) end
	end)
end

Events.LoadScreenClose.Add(OnEnterGame)
if Events.DiplomacyStatement then Events.DiplomacyStatement.Add(OnStatement) end
if LuaEvents.DiplomacyRibbon_OpenDiplomacyActionView then LuaEvents.DiplomacyRibbon_OpenDiplomacyActionView.Add(Look) end
