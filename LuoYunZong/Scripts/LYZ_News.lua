-- 提示弹窗（机缘、灵眼之树、破境）和首都上的灵眼之树图标。只管显示，不改游戏状态。
-- 玩法脚本把消息写进玩家属性 LYZ_NEWS_1、LYZ_NEWS_2……，条数在 LYZ_NEWS_N；这里轮流弹出来。
-- 没进游戏验证，成没成看 Lua.log 里的 [LYZ_News]。
local SHOW_SECONDS = 9
local g_seen, g_queue, g_left = nil, {}, 0
local g_x, g_y = nil, nil

local function Log(text) print("[LYZ_News] " .. tostring(text)) end
local g_logged = {}
local function Try(what, f, ...)
	local ok, res = pcall(f, ...)
	if ok then return res end
	if not g_logged[what] then g_logged[what] = true; Log(what .. " 出错：" .. tostring(res)) end
end

local function Me()
	local pid = Game.GetLocalPlayer()
	local config = pid and pid >= 0 and PlayerConfigurations[pid]
	if config and config:GetCivilizationTypeName() == "CIVILIZATION_LUOYUN" then return Players[pid], pid end
end
local function Prop(player, key) return player:GetProperty("LYZ_" .. key) end

---------------------------------------------------------------- 弹窗
local function ShowNext()
	local news = table.remove(g_queue, 1)
	if not news then
		g_left = 0
		Controls.LYZ_NewsPanel:SetHide(true)
		ContextPtr:ClearUpdate()
		return
	end
	Controls.LYZ_NewsImage:SetTexture("NEWS_LUOYUN_" .. news.pic .. ".dds")
	Controls.LYZ_NewsTitle:SetText(Locale.Lookup(news.title))
	local body = news.arg ~= "" and Locale.Lookup(news.body, tonumber(news.arg) or news.arg) or Locale.Lookup(news.body)
	if news.score ~= "0" then body = body .. "[NEWLINE]" .. Locale.Lookup("LOC_LUOYUN_NEWS_ERA_SCORE", tonumber(news.score)) end
	Controls.LYZ_NewsBody:SetText(body)
	Controls.LYZ_NewsPanel:SetHide(false)
	Log("弹出 " .. news.title .. " / " .. news.body)
	g_left = SHOW_SECONDS
	ContextPtr:SetUpdate(function(delta)
		g_left = g_left - delta
		if g_left <= 0 then Try("换下一条", ShowNext) end
	end)
end

local function Read(player)
	local n = Prop(player, "NEWS_N") or 0
	if not g_seen then g_seen = n; return end  -- 读档：以前的不再弹
	while g_seen < n do
		g_seen = g_seen + 1
		local text = Prop(player, "NEWS_" .. g_seen)
		if type(text) == "string" then
			local pic, title, body, arg, score = text:match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)$")
			if pic then table.insert(g_queue, { pic = pic, title = title, body = body, arg = arg, score = score }) end
		end
	end
	if g_left <= 0 and #g_queue > 0 then ShowNext() end
end

---------------------------------------------------------------- 首都图标
local function MarkLingyan(player)
	local cities = player:GetCities()
	local capital = cities and cities:GetCapitalCity()
	local row = GameInfo.Buildings["BUILDING_LUOYUN_LINGYAN"]
	if not capital or not row or not capital:GetBuildings():HasBuilding(row.Index) then
		Controls.LYZ_LingyanAnchor:SetHide(true); g_x = nil
		return
	end
	local x, y = capital:GetX(), capital:GetY()
	if x ~= g_x or y ~= g_y then
		g_x, g_y = x, y
		local wx, wy, wz = UI.GridToWorld(x, y) -- 它返回四个数，SetWorldPositionVal 只收三个（第九版日志）
		Controls.LYZ_LingyanAnchor:SetWorldPositionVal(wx, wy, wz)
		Controls.LYZ_LingyanAnchor:SetHide(false)
		Log("灵眼图标放在 " .. x .. "," .. y)
	end
	Controls.LYZ_LingyanButton:SetToolTipString(Locale.Lookup("LOC_BUILDING_LUOYUN_LINGYAN_NAME") .. "[NEWLINE]" .. Locale.Lookup("LOC_BUILDING_LUOYUN_LINGYAN_DESCRIPTION"))
end

local g_busy = false
local function Refresh()
	if g_busy then return end
	g_busy = true
	local player = Try("找玩家", Me)
	if player then Try("读消息", Read, player); Try("标灵眼", MarkLingyan, player) end
	g_busy = false
end

---------------------------------------------------------------- 接上
Controls.LYZ_NewsClose:RegisterCallback(Mouse.eLClick, function() Try("关弹窗", ShowNext) end)
Controls.LYZ_LingyanButton:RegisterCallback(Mouse.eLClick, function()
	Try("开百科", function() LuaEvents.OpenCivilopedia("BUILDING_LUOYUN_LINGYAN") end)
end)
Events.LoadScreenClose.Add(function()
	-- 挪到城市名牌那一层，免得盖在别的窗口上
	Try("换层", function()
		local world = ContextPtr:LookUpControl("/InGame/WorldViewControls")
		if world then Controls.LYZ_Marks:ChangeParent(world) else Log("没有 WorldViewControls，图标留在原层") end
	end)
	Refresh()
	Log("已就绪")
end)
for _, name in ipairs({ "GameCoreEventPublishComplete", "LocalPlayerTurnBegin", "CapitalCityChanged", "CityAddedToMap" }) do
	Try("监听 " .. name, function() Events[name].Add(Refresh) end)
end
Log("已载入")
