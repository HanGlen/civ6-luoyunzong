-- 外交界面：韩立没有 3D 模型，游戏会拿克娄巴特拉顶上（2026-12-29 实测，光藏 LeaderAnchor 没用）。
-- 3D 领袖画在外交界面下面一层，所以把一整张韩立的图垫到外交界面最底下，正好盖住她、又不挡文字。
-- 只影响显示，不改游戏状态。没进游戏验证，成没成看 Lua.log 里的 [LYZ_Diplo]。
local VIEW = "/InGame/DiplomacyActionView"
local g_current, g_attached = -1, false

local function Log(text) print("[LYZ_Diplo] " .. tostring(text)) end

local function IsHanLi(playerID)
	local config = type(playerID) == "number" and playerID >= 0 and PlayerConfigurations[playerID]
	return config and config:GetLeaderTypeName() == "LEADER_HANLI" or false
end

local g_busy = false
local function Refresh()
	if g_busy then return end  -- SetHide 会再触发 WhenShown，不拦就无限循环（2026-12-29 日志实测）
	g_busy = true
	local ok, err = pcall(function()
	local show = IsHanLi(g_current)
	if g_attached then Controls.LYZ_HanLiScene:SetHide(not show) end
	local anchor = ContextPtr:LookUpControl(VIEW .. "/LeaderAnchor")
	if anchor then anchor:SetHide(show) end
	end)
	g_busy = false
	if not ok then Log(err) end
end

local function Look(playerID)
	if type(playerID) ~= "number" then return end
	if playerID ~= g_current then Log("看向玩家 " .. playerID) end
	g_current = playerID
	local ok, err = pcall(Refresh)
	if not ok then Log(err) end
end

-- 从顶栏打开时不带玩家编号，看的是自己
local function LookSelf(playerID) Look(type(playerID) == "number" and playerID or Game.GetLocalPlayer()) end

local function OnStatement(fromPlayer, toPlayer)
	local me = Game.GetLocalPlayer()
	if fromPlayer == me then Look(toPlayer) elseif toPlayer == me then Look(fromPlayer) end
end

local function Attach()
	if g_attached then return end
	local view = ContextPtr:LookUpControl(VIEW)
	if not view then Log("找不到外交界面"); return end
	local image = Controls.LYZ_HanLiScene
	local ok, err = pcall(function() image:ChangeParent(view); view:AddChildAtIndex(image, 0) end)
	if not ok then  -- 垫不到底下就不用，免得挡住文字
		Log("垫图失败：" .. tostring(err)); pcall(function() image:SetHide(true) end); return
	end
	g_attached = true
	Log("垫图成功")
	local anchor = ContextPtr:LookUpControl(VIEW .. "/LeaderAnchor")
	if anchor then pcall(function() anchor:RegisterWhenShown(function() pcall(Refresh) end) end) end
end

Events.LoadScreenClose.Add(function()
	local ok, err = pcall(Attach)
	if not ok then Log(err) end
end)
Events.DiplomacyStatement.Add(OnStatement)
-- 换看哪位领袖时，外交界面会发这两个事件通知底下的场景
LuaEvents.DiploScene_LeaderSelect.Add(Look)
LuaEvents.DiploScene_CinemaSequence.Add(Look)
LuaEvents.DiplomacyRibbon_OpenDiplomacyActionView.Add(LookSelf)
LuaEvents.TopPanel_OpenDiplomacyActionView.Add(LookSelf)
LuaEvents.CityBannerManager_TalkToLeader.Add(LookSelf)
Log("已载入")
