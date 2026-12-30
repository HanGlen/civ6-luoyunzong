-- 落云宗 · 韩立：玩法脚本（Gameplay Script 上下文，风云变幻规则集）
-- 编号照 docs/DESIGN.md，和数据的接口照 docs/TECH.md，没在游戏里证实的接口见 docs/VERIFY.lua.md。

local CIV, LEADER = "CIVILIZATION_LUOYUN", "LEADER_HANLI"
local U_HANLI, U_QUHUN, U_SECOND = "UNIT_LUOYUN_HANLI", "UNIT_LUOYUN_QUHUN", "UNIT_LUOYUN_DIERYUANYING"
local U_TIHUN, U_QIANLANG, U_LINGZHOU = "UNIT_LUOYUN_TIHUN", "UNIT_LUOYUN_QIANLANG", "UNIT_LUOYUN_LINGZHOU"
local B_LINGYAN, B_SHRINE, D_DONGFU = "BUILDING_LUOYUN_LINGYAN", "BUILDING_SHRINE", "DISTRICT_LUOYUN_DONGFU"
local U_BUILDER, U_ENGINEER, U_SPY = "UNIT_BUILDER", "UNIT_MILITARY_ENGINEER", "UNIT_SPY"
local GOVERNOR, GOV_PROMO = "GOVERNOR_LUOYUN_NANGONGWAN", "GOVERNOR_PROMOTION_LUOYUN_NGW_"
local AB, PROMO = "ABILITY_LUOYUN_", "PROMOTION_LUOYUN_HANLI_"

-- 数值都在这里调
local TRIAL_MAX = 6
local JIEDAN_TIER = 2            -- 结丹：战败留 50 血
local HUASHEN_TIER = 4           -- 化神：第二元婴
local REFORM_TURNS = 10
local KILL_GOLD_PERCENT = 30
local JIYUAN_ERA_SCORE = 1
local NANGONGWAN_ERA_SCORE = 2    -- 首次任命南宫婉；其余特色的时代得分在 LYZ_EraScore.sql
local JIYUAN_WEIGHTS = { { "EUREKA", 25 }, { "INSPIRATION", 25 }, { "GOLD", 25 }, { "FAITH", 20 }, { "RELIC", 5 } }
local function JiyuanGold(era) return 40 + 30 * era end      -- era：远古 0，古典 1……
local function JiyuanFaith(era) return 25 + 20 * era end
local function NewLandFaith(era) return 50 + 25 * era end

---------------------------------------------------------------- 安全调用
local logged = {}
local function Log(msg) print("[LYZ] " .. tostring(msg)) end
local function LogOnce(msg)
	if not logged[msg] then logged[msg] = true; Log(msg) end
end

local function Method(obj, name)
	if obj == nil then return nil end
	local ok, f = pcall(function() return obj[name] end)
	if ok and type(f) == "function" then return f end
	LogOnce("缺少接口 " .. name)
	return nil
end
-- 两个调用器都返回：结果, 是否调用成功
local function M(obj, name, ...)
	local f = Method(obj, name)
	if not f then return nil, false end
	local ok, res = pcall(f, obj, ...)
	if not ok then LogOnce("调用 " .. name .. " 出错：" .. tostring(res)); return nil, false end
	return res, true
end
local function S(tbl, name, ...)
	local f = Method(tbl, name)
	if not f then return nil, false end
	local ok, res = pcall(f, ...)
	if not ok then LogOnce("调用 " .. name .. " 出错：" .. tostring(res)); return nil, false end
	return res, true
end

local function Row(tableName, key)
	if key == nil then return nil end
	local ok, row = pcall(function() return GameInfo[tableName][key] end)
	return ok and row or nil
end
local function Each(tableName, fn)
	local ok, err = pcall(function()
		for row in GameInfo[tableName]() do fn(row) end
	end)
	if not ok then LogOnce("读表 " .. tableName .. " 出错：" .. tostring(err)) end
end
local function IsRow(row, id) return row ~= nil and id ~= nil and (row.Index == id or row.Hash == id) end

local function Player(pid) return Players and Players[pid] or nil end
local function Get(pid, key) return (M(Player(pid), "GetProperty", "LYZ_" .. key)) end
local function Set(pid, key, value) return M(Player(pid), "SetProperty", "LYZ_" .. key, value) end
-- 交给界面脚本 LYZ_News.lua 弹出来。格式：图|标题|正文|参数|时代得分
local function News(pid, pic, titleKey, bodyKey, arg, score)
	local n = (Get(pid, "NEWS_N") or 0) + 1
	Set(pid, "NEWS_" .. n, table.concat({ pic, titleKey, bodyKey, tostring(arg or ""), tostring(score or 0) }, "|"))
	Set(pid, "NEWS_N", n)
end
local function AddEraScore(pid, amount, why)
	local _, ok = M(S(Game, "GetEras"), "ChangePlayerEraScore", pid, amount)
	Log("时代得分 " .. amount .. "（" .. why .. "）" .. (ok and "" or "没给成"))
	return ok
end
local function AddEraScoreOnce(pid, key, amount, why)
	if Get(pid, "SCORE_" .. key) then return end
	Set(pid, "SCORE_" .. key, 1)
	AddEraScore(pid, amount, why)
end
local function Turn() return (S(Game, "GetCurrentGameTurn")) or 0 end
local function Rand(n) return (S(Game, "GetRandNum", n, "LYZ")) or 0 end

---------------------------------------------------------------- 玩家判断
local MAX_PLAYER_ID = 62
local luoyunCache = {}
local function IsLuoyun(pid)
	if type(pid) ~= "number" or pid < 0 then return false end
	if luoyunCache[pid] ~= nil then return luoyunCache[pid] end
	local cfg = PlayerConfigurations and PlayerConfigurations[pid]
	if not cfg then return false end
	local civ = M(cfg, "GetCivilizationTypeName")
	local leader = M(cfg, "GetLeaderTypeName")
	if civ == nil and leader == nil then return false end
	luoyunCache[pid] = (civ == CIV or leader == LEADER)
	return luoyunCache[pid]
end
local function LuoyunPlayers()
	local list = {}
	for pid = 0, MAX_PLAYER_ID do
		if IsLuoyun(pid) and M(Player(pid), "IsAlive") ~= false then list[#list + 1] = pid end
	end
	return list
end

-- 场上有没有落云宗。每走一格都要问，所以记住答案；配置还没读全时不记「没有」
local anyLuoyun
local function AnyLuoyun()
	if anyLuoyun ~= nil then return anyLuoyun end
	local readable = false
	for pid = 0, MAX_PLAYER_ID do
		if IsLuoyun(pid) then anyLuoyun = true; return true end
		if Player(pid) then
			if luoyunCache[pid] == nil then return false end
			readable = true
		end
	end
	if readable then anyLuoyun = false end
	return false
end

---------------------------------------------------------------- 通知
-- Lookup 不收 nil 参数，没有参数时一个都不能传
local function Text(key, arg)
	if arg == nil then return (S(Locale, "Lookup", key)) or key end
	return (S(Locale, "Lookup", key, arg)) or key
end
local function Notify(pid, titleKey, bodyKey, x, y, ...)
	if M(Player(pid), "IsHuman") == false then return end
	local kind = NotificationTypes and NotificationTypes.USER_DEFINED_1
	if kind == nil then LogOnce("没有 USER_DEFINED_1 通知类型"); return end
	local title, body = Text(titleKey), Text(bodyKey, ...)
	if x and y then
		S(NotificationManager, "SendNotification", pid, kind, title, body, x, y)
	else
		S(NotificationManager, "SendNotification", pid, kind, title, body)
	end
end

---------------------------------------------------------------- 时代
-- 返回 0 起的时代序号；读不到返回 nil
local function EraIndex(pid)
	local player = Player(pid)
	local era = M(M(player, "GetEras"), "GetEra")
	if era == nil then era = M(player, "GetEra") end
	local row = Row("Eras", era)
	return row and row.ChronologyIndex and (row.ChronologyIndex - 1) or nil
end
local function Tier(pid) return math.max(0, math.min(EraIndex(pid) or 0, HUASHEN_TIER)) end

---------------------------------------------------------------- 地块和城市
local function Distance(x1, y1, x2, y2)
	if not (x1 and y1 and x2 and y2) then return nil end
	return (S(Map, "GetPlotDistance", x1, y1, x2, y2))
end
-- 按圈从内到外返回 radius 格内的地块（含中心）
local function PlotsWithin(x, y, radius)
	local center = S(Map, "GetPlot", x, y)
	if not center then return {} end
	local out, seen, frontier = { center }, { [x .. "," .. y] = true }, { center }
	for _ = 1, radius do
		local nextRing = {}
		for _, plot in ipairs(frontier) do
			for dir = 0, 5 do
				local near = S(Map, "GetAdjacentPlot", plot:GetX(), plot:GetY(), dir)
				if near then
					local key = near:GetX() .. "," .. near:GetY()
					if not seen[key] then
						seen[key] = true
						out[#out + 1], nextRing[#nextRing + 1] = near, near
					end
				end
			end
		end
		frontier = nextRing
	end
	return out
end
local function FindSpawnPlot(pid, x, y)
	for _, plot in ipairs(PlotsWithin(x, y, 3)) do
		local owner = M(plot, "GetOwner")
		if M(plot, "IsWater") ~= true and M(plot, "IsImpassable") ~= true and (M(plot, "GetUnitCount") or 0) == 0
			and (owner == nil or owner == -1 or owner == pid) then
			return plot
		end
	end
	return (S(Map, "GetPlot", x, y))
end

-- 先收进普通表再逐个处理：处理时可能增删单位或城市，不能边遍历集合边改
local function EachMember(collection, what, fn)
	if not Method(collection, "Members") then return end
	local list = {}
	local ok, err = pcall(function() for _, member in collection:Members() do list[#list + 1] = member end end)
	if not ok then LogOnce("遍历" .. what .. "出错：" .. tostring(err)); return end
	for _, member in ipairs(list) do
		ok, err = pcall(fn, member)
		if not ok then LogOnce("处理" .. what .. "出错：" .. tostring(err)) end
	end
end
local function EachCity(pid, fn) EachMember(M(Player(pid), "GetCities"), "城市", fn) end
local function GetCity(pid, cityID) return (M(M(Player(pid), "GetCities"), "FindID", cityID)) end
-- 首都；没有就取离 (x,y) 最近的己方城市
local function HomeCity(pid, x, y)
	local capital = M(M(Player(pid), "GetCities"), "GetCapitalCity")
	if capital then return capital end
	local best, bestDist
	EachCity(pid, function(city)
		local d = Distance(x, y, city:GetX(), city:GetY()) or 0
		if not best or d < bestDist then best, bestDist = city, d end
	end)
	return best
end
local function HasBuilding(city, index) return M(M(city, "GetBuildings"), "HasBuilding", index) == true end
local function GiveBuilding(city, buildingType)
	local row = Row("Buildings", buildingType)
	if not row or not city then return false end
	if HasBuilding(city, row.Index) then return true end
	local queue = M(city, "GetBuildQueue")
	M(queue, "CreateBuilding", row.Index)
	if not HasBuilding(city, row.Index) then
		local plotIndex = S(Map, "GetPlotIndex", city:GetX(), city:GetY())
		M(queue, "CreateIncompleteBuilding", row.Index, plotIndex, 100)
	end
	return HasBuilding(city, row.Index)
end
local function TakeBuilding(city, buildingType)
	local row = Row("Buildings", buildingType)
	if not row or not HasBuilding(city, row.Index) then return end
	for _, getter in ipairs({ "GetBuildings", "GetBuildQueue" }) do
		M(M(city, getter), "RemoveBuilding", row.Index)
		if not HasBuilding(city, row.Index) then return end
	end
	LogOnce("拆不掉 " .. buildingType)
end

---------------------------------------------------------------- 单位
local function UnitType(unit)
	local row = unit and Row("Units", (M(unit, "GetType")))
	return row and row.UnitType or nil
end
local function IsLiving(unit)
	return unit ~= nil and M(unit, "IsDead") ~= true and M(unit, "IsDelayedDeath") ~= true
end
local function GetUnit(pid, unitID) return (S(UnitManager, "GetUnit", pid, unitID)) end
local function EachUnit(pid, fn) EachMember(M(Player(pid), "GetUnits"), "单位", fn) end
local function FindUnit(pid, unitType, exceptID)
	local found
	EachUnit(pid, function(unit)
		if not found and unit:GetID() ~= exceptID and UnitType(unit) == unitType and IsLiving(unit) then
			found = unit
		end
	end)
	return found
end
-- exact：就放在 (x,y)，不找旁边的空格
local function CreateUnit(pid, unitType, x, y, exact)
	local row = Row("Units", unitType)
	if not row then LogOnce("数据库里没有 " .. unitType); return nil end
	local plot = exact and S(Map, "GetPlot", x, y) or FindSpawnPlot(pid, x, y)
	if not plot then return nil end
	local px, py = plot:GetX(), plot:GetY()
	local before = {}
	EachUnit(pid, function(unit) before[unit:GetID()] = true end)
	local function Newcomer()
		local found
		EachUnit(pid, function(unit)
			if not before[unit:GetID()] and UnitType(unit) == unitType and IsLiving(unit) then found = unit end
		end)
		return found
	end
	local unit = S(UnitManager, "InitUnit", pid, unitType, px, py)
	-- InitUnit 可能不返回单位对象，先找新冒出来的，确定没生成才换另一个接口，免得生成两个
	if not Method(unit, "GetID") then unit = Newcomer() end
	if not unit then
		M(M(Player(pid), "GetUnits"), "Create", row.Index, px, py)
		unit = Newcomer()
	end
	if not unit then Log("生成单位失败：" .. unitType) end
	return unit
end
local function RemoveUnit(pid, unit)
	local id = unit:GetID()
	S(UnitManager, "Kill", unit, false)
	unit = GetUnit(pid, id)
	if IsLiving(unit) then M(M(Player(pid), "GetUnits"), "Destroy", unit) end
	local gone = not IsLiving(GetUnit(pid, id))
	if not gone then Log("删不掉单位 " .. pid .. ":" .. id) end
	return gone
end

-- 把能力调到指定层数，重复调用不会叠加
local function SetAbility(unit, ability, want)
	if not Row("UnitAbilities", ability) then
		if want > 0 then LogOnce("数据库里没有 " .. ability) end
		return
	end
	local abilities = M(unit, "GetAbility")
	local now, ok = M(abilities, "GetAbilityCount", ability)
	local propKey = "LYZ_" .. ability
	if not ok or type(now) ~= "number" then now = M(unit, "GetProperty", propKey) or 0 end
	if now ~= want then
		M(abilities, "ChangeAbilityCount", ability, want - now)
	end
	-- 读不到层数时靠这个属性记账
	if M(unit, "GetProperty", propKey) ~= want then M(unit, "SetProperty", propKey, want) end
end

-- 分级能力（见 LYZ_HanLi.sql）：每组只开第 want 级；0 是全关
local levelMax = {}
local function SetLevel(unit, group, want)
	local prefix = AB .. group .. "_"
	if not levelMax[group] then
		local top = 0
		while Row("UnitAbilities", prefix .. (top + 1)) do top = top + 1 end
		levelMax[group] = top
	end
	want = math.min(want, levelMax[group])
	-- 先关旧的再开新的
	for n = 1, levelMax[group] do if n ~= want then SetAbility(unit, prefix .. n, 0) end end
	if want > 0 then SetAbility(unit, prefix .. want, 1) end
end
local function SyncBaseStrength(pid, unit)
	local best = Get(pid, "MAX_COMBAT") or 20
	SetLevel(unit, "HANLI_BASE", best - 20)
	LogOnce("战力跟随 " .. tostring(UnitType(unit)) .. " 目标" .. best .. " 实际" .. tostring((M(unit, "GetCombat"))))
end
-- 记录有过的最强陆地单位的基础战斗力（不分兵种），有提高返回 true
local function NoteStrength(pid, unitType)
	local row = Row("Units", unitType)
	if row and row.FormationClass == "FORMATION_CLASS_LAND_COMBAT" and (row.Combat or 0) > (Get(pid, "MAX_COMBAT") or 20) then
		Set(pid, "MAX_COMBAT", row.Combat)
		return true
	end
	return false
end

-- 阵亡事件触发时单位多半已经没了，所以平时记下每个单位的类型和位置（每次移动只写一条）
local unitCache = {}
local function CacheKey(pid, unitID) return pid .. ":" .. unitID end
local function CacheUnit(pid, unitID, unit, x, y)
	local key = CacheKey(pid, unitID)
	local entry = unitCache[key] or {}
	unit = unit or (entry.type == nil and GetUnit(pid, unitID)) or nil
	if unit then entry.type = UnitType(unit) or entry.type end
	entry.x = x or (unit and M(unit, "GetX")) or entry.x
	entry.y = y or (unit and M(unit, "GetY")) or entry.y
	unitCache[key] = entry
	return entry
end
local cacheReady = false
local function BuildCache()
	if cacheReady then return end
	cacheReady = true -- 每次载入只扫一次全部单位
	for pid = 0, MAX_PLAYER_ID + 1 do -- 63 是蛮族
		if Player(pid) and M(Player(pid), "IsAlive") ~= false then
			EachUnit(pid, function(unit) CacheUnit(pid, unit:GetID(), unit) end)
		end
	end
end

-- 返回：晋升列表（逗号分隔，读不到是 nil）、经验
local function ReadExperience(unit, wanted)
	local exp = M(unit, "GetExperience")
	if not exp then return nil, nil end
	local names, readable = {}, true
	Each("UnitPromotions", function(row)
		if wanted(row) then
			local has, ok = M(exp, "HasPromotion", row.Index)
			if not ok then readable = false elseif has then names[#names + 1] = row.UnitPromotionType end
		end
	end)
	return readable and table.concat(names, ",") or nil, (M(exp, "GetExperiencePoints"))
end
local function WriteExperience(unit, promos, xp)
	local exp = M(unit, "GetExperience")
	for name in string.gmatch(promos or "", "[^,]+") do
		local row = Row("UnitPromotions", name)
		if row and M(exp, "HasPromotion", row.Index) ~= true then M(exp, "SetPromotion", row.Index) end
	end
	local missing = (xp or 0) - (M(exp, "GetExperiencePoints") or 0)
	if missing > 0 then M(exp, "ChangeExperience", missing) end
end

---------------------------------------------------------------- 韩立
local HANLI_BY_TIER = {
	{ "LUOYANBU", 0 }, { "YUQI", 1 }, { "FENGLEICHI", 2 }, { "SHENSHI", 3 }, { "WEIYA", 3 },
}
local function FindTracked(pid, unitType, idKey)
	local unit = GetUnit(pid, Get(pid, idKey) or -1)
	if IsLiving(unit) and UnitType(unit) == unitType then return unit end
	unit = FindUnit(pid, unitType)
	if unit then Set(pid, idKey, unit:GetID()) end
	return unit
end
local function FindHanli(pid) return FindTracked(pid, U_HANLI, "HANLI_ID") end

local function SyncHanli(pid, unit)
	local tier = Tier(pid)
	for _, entry in ipairs(HANLI_BY_TIER) do SetAbility(unit, AB .. entry[1], tier >= entry[2] and 1 or 0) end
	SetLevel(unit, "JINGJIE", tier)
	SetLevel(unit, "SHILIAN", Get(pid, "TRIAL") or 0)
	SyncBaseStrength(pid, unit)
end

local function BackupHanli(pid, unit)
	local promos, xp = ReadExperience(unit, function(row) return string.find(row.UnitPromotionType, PROMO, 1, true) == 1 end)
	if xp then Set(pid, "HANLI_XP", xp) end
	-- 晋升只增不减；读到空的多半是单位已经失效，不拿它覆盖备份
	if promos and promos ~= "" then Set(pid, "HANLI_PROMOS", promos) end
	Set(pid, "HANLI_X", unit:GetX())
	Set(pid, "HANLI_Y", unit:GetY())
end

local function SpawnHanliAt(pid, x, y)
	local unit = CreateUnit(pid, U_HANLI, x, y)
	if unit then
		Set(pid, "HANLI_SPAWNED", 1)
		Set(pid, "HANLI_ID", unit:GetID())
		SyncHanli(pid, unit)
	end
	return unit
end
local function ReviveHanli(pid)
	local home = HomeCity(pid, Get(pid, "HANLI_X"), Get(pid, "HANLI_Y"))
	if not home then return nil end -- 一座城都没有：下次建城或下回合再试
	local unit = SpawnHanliAt(pid, home:GetX(), home:GetY())
	if not unit then return nil end
	WriteExperience(unit, Get(pid, "HANLI_PROMOS"), Get(pid, "HANLI_XP"))
	local early = Tier(pid) < JIEDAN_TIER
	M(unit, "SetDamage", (M(unit, "GetMaxDamage") or 100) - (early and 1 or 50))
	Notify(pid, "LOC_" .. U_HANLI .. "_NAME", "LOC_LUOYUN_HANLI_ESCAPE_" .. (early and 1 or 2), unit:GetX(), unit:GetY())
	return unit
end
-- 保证韩立在场：已有就认领，没生成过就开局生成，生成过却不在就遁回城里
local function EnsureHanli(pid)
	local unit = FindHanli(pid)
	if unit then Set(pid, "HANLI_SPAWNED", 1); return unit end
	if Get(pid, "HANLI_SPAWNED") then return ReviveHanli(pid) end
	local settler = FindUnit(pid, "UNIT_SETTLER")
	if settler then return SpawnHanliAt(pid, settler:GetX(), settler:GetY()) end
	local home = HomeCity(pid)
	if home then return SpawnHanliAt(pid, home:GetX(), home:GetY()) end
	return nil
end

local function AddTrial(pid, hanli)
	local trial = Get(pid, "TRIAL") or 0
	if trial >= TRIAL_MAX then return end
	Set(pid, "TRIAL", trial + 1)
	SetLevel(hanli, "SHILIAN", trial + 1)
end

---------------------------------------------------------------- 随从：曲魂、第二元婴
-- 都是全场唯一，基础战斗力跟随我方最强陆地单位，阵亡后过 10 回合在首都满血重生
local COMPANIONS = {
	{ unitType = U_QUHUN, key = "QUHUN", tier = 0, copyPromos = true, reformText = "LOC_LUOYUN_QUHUN_REFORM", abilities = { { "QUHUN_SHADAN", 2 } } },
	{ unitType = U_SECOND, key = "SECOND", tier = HUASHEN_TIER, reformText = "LOC_LUOYUN_DIERYUANYING_REFORM", abilities = {} },
}
local QUHUN = COMPANIONS[1]
-- 阵亡回合；活着是 nil
local function DeathTurn(pid, companion)
	local turn = Get(pid, companion.key .. "_DIED")
	return turn and turn >= 0 and turn or nil
end
local function FindCompanion(pid, companion) return FindTracked(pid, companion.unitType, companion.key .. "_ID") end
local function SyncCompanion(pid, companion, unit)
	Set(pid, companion.key .. "_SPAWNED", 1)
	Set(pid, companion.key .. "_ID", unit:GetID())
	Set(pid, companion.key .. "_DIED", -1)
	local tier = Tier(pid)
	for _, entry in ipairs(companion.abilities) do SetAbility(unit, AB .. entry[1], tier >= entry[2] and 1 or 0) end
	SyncBaseStrength(pid, unit)
	if companion.copyPromos then WriteExperience(unit, Get(pid, "HANLI_PROMOS")) end -- 韩立学了什么，他也会什么
end
local function EnsureCompanion(pid, companion)
	local unit = FindCompanion(pid, companion)
	if unit then SyncCompanion(pid, companion, unit); return end
	local capital = M(M(Player(pid), "GetCities"), "GetCapitalCity")
	local anchor, reform = capital, Get(pid, companion.key .. "_SPAWNED") ~= nil
	if reform then
		local died = DeathTurn(pid, companion)
		if not died then Set(pid, companion.key .. "_DIED", Turn()); return end -- 天灾等没有战斗事件的死法
		if Turn() < died + REFORM_TURNS then return end
	else
		if Tier(pid) < companion.tier then return end
		anchor = FindHanli(pid) or capital
	end
	if not anchor then return end
	unit = CreateUnit(pid, companion.unitType, anchor:GetX(), anchor:GetY())
	if not unit then return end
	SyncCompanion(pid, companion, unit)
	if reform then
		Notify(pid, "LOC_" .. companion.unitType .. "_NAME", companion.reformText, unit:GetX(), unit:GetY())
	end
end

-- 替主挡灾：曲魂和韩立相邻时打开。数据没建这个能力，或没设 Inactive（自带条件、常开），就不插手
local function SyncDangzai(pid)
	local row = Row("UnitAbilities", AB .. "QUHUN_DANGZAI")
	if not row or not (row.Inactive == true or row.Inactive == 1) then return end
	local hanli = FindHanli(pid)
	if not hanli then return end
	local quhun = not DeathTurn(pid, QUHUN) and FindCompanion(pid, QUHUN) or nil
	local near = quhun and Distance(hanli:GetX(), hanli:GetY(), quhun:GetX(), quhun:GetY()) == 1
	SetAbility(hanli, AB .. "QUHUN_DANGZAI", near and 1 or 0)
end

---------------------------------------------------------------- 同门：慕沛灵、辛如音
-- 玩家得到的第一个 from 换成 unitType；建造次数用完后原地留下 stay（只能维修）；丢了就在首都重新出现。
-- rest：留守这么多回合后变回 unitType，次数回满
-- 玩家属性：_SPAWNED 换过了；_ID 当前单位；_FORM 1 是留守版；_CHARGES 最后知道的次数；_GONE 1 是玩家自己删的；_REST 哪一回合休整完
local FRIENDS = {
	{ key = "MUPEILING", rest = 15, from = U_BUILDER, unitType = "UNIT_LUOYUN_MUPEILING", stay = "UNIT_LUOYUN_MUPEILING_LIUSHOU" },
	{ key = "XINRUYIN", from = U_ENGINEER, unitType = "UNIT_LUOYUN_XINRUYIN", stay = "UNIT_LUOYUN_XINRUYIN_LIUSHOU" },
}
local function SetCharges(unit, want)
	for _, name in ipairs({ "ChangeBuildCharges", "ChangeActionCharges" }) do
		local now = M(unit, "GetBuildCharges")
		if type(now) ~= "number" or now == want then return end
		local _, done = M(unit, name, want - now)
		-- 这个接口改的不是建造次数：改回去，再试下一个
		if done and M(unit, "GetBuildCharges") == now then M(unit, name, now - want) end
	end
	if M(unit, "GetBuildCharges") ~= want then LogOnce("建造次数改不动") end
end
local function TrackFriend(pid, friend, unit, isStay)
	Set(pid, friend.key .. "_SPAWNED", 1)
	Set(pid, friend.key .. "_ID", unit:GetID())
	Set(pid, friend.key .. "_FORM", isStay and 1 or 0)
	Set(pid, friend.key .. "_GONE", 0)
	if not isStay then
		local charges = M(unit, "GetBuildCharges")
		if type(charges) == "number" then Set(pid, friend.key .. "_CHARGES", charges) end
	end
end
local function SwapFirst(pid, unit, unitType)
	for _, friend in ipairs(FRIENDS) do
		if unitType == friend.from and not Get(pid, friend.key .. "_SPAWNED") and Row("Units", friend.unitType) and IsLiving(unit) then
			local x, y = unit:GetX(), unit:GetY()
			local moves, charges = M(unit, "GetMovesRemaining"), M(unit, "GetBuildCharges")
			Set(pid, friend.key .. "_SPAWNED", 1) -- 先占住，生成时的事件不会再换一次
			local new = CreateUnit(pid, friend.unitType, x, y, true)
			if not new then Set(pid, friend.key .. "_SPAWNED", nil); return end
			RemoveUnit(pid, unit)
			if new:GetX() ~= x or new:GetY() ~= y then S(UnitManager, "PlaceUnit", new, x, y) end
			local movesNow = M(new, "GetMovesRemaining")
			if moves and movesNow and moves ~= movesNow then M(new, "ChangeMovesRemaining", moves - movesNow) end
			if type(charges) == "number" then
				-- 政策、奇观给建造者加的次数照样算上，再加上她自己多的那几次
				local extra = (Row("Units", friend.unitType).BuildCharges or 0) - (Row("Units", friend.from).BuildCharges or 0)
				local want = charges + math.max(0, extra)
				if (M(new, "GetBuildCharges") or want) < want then SetCharges(new, want) end
			end
			TrackFriend(pid, friend, new, false)
			return
		end
	end
end
local function FriendOfType(unitType)
	for _, friend in ipairs(FRIENDS) do
		if unitType == friend.unitType or unitType == friend.stay then return friend end
	end
end
local function FriendOfID(pid, unitID)
	for _, friend in ipairs(FRIENDS) do
		if Get(pid, friend.key .. "_ID") == unitID and unitID ~= -1 then return friend end
	end
end
-- 刚出现的单位不当场删换，记下来，等有单位走完或回合开始再处理。只存在内存里：读档后回合开始会整个扫一遍。
-- .units：有要换或要收的单位；.friends：有同门落到别人手里
local pending = {}
local function Defer(pid, what)
	pending[pid] = pending[pid] or {}
	pending[pid][what] = true
end
-- 被别人抓走的这两个人一律拿掉；对方也是落云宗时，不动他自己的那个
local function RemoveForeignCopies(friend, ownerPid)
	for pid = 0, MAX_PLAYER_ID + 1 do
		if pid ~= ownerPid and Player(pid) and M(Player(pid), "IsAlive") ~= false then
			EachUnit(pid, function(unit)
				if FriendOfType(UnitType(unit)) ~= friend or not IsLiving(unit) then return end
				local original = M(unit, "GetOriginalOwner")
				if original == ownerPid or (original == nil and not IsLuoyun(pid)) then RemoveUnit(pid, unit) end
			end)
		end
	end
end
-- 在场就更新记录；不在就按原因处理：自己删的不管，次数用完原地留守，其余在首都重新出现
local function EnsureFriend(pid, friend)
	if not Get(pid, friend.key .. "_SPAWNED") then return end
	local key, oldID = friend.key, Get(pid, friend.key .. "_ID") or -1
	local isStay = Get(pid, key .. "_FORM") == 1
	local rested = false
	if isStay and friend.rest then
		local due = Get(pid, key .. "_REST")
		if not due then due = Turn() + friend.rest; Set(pid, key .. "_REST", due) end
		rested = Turn() >= due
	end
	local unit = GetUnit(pid, oldID)
	if not IsLiving(unit) or FriendOfType(UnitType(unit)) ~= friend then
		unit = FindUnit(pid, friend.unitType) or FindUnit(pid, friend.stay)
	end
	if unit and rested and UnitType(unit) == friend.stay then
		local new = CreateUnit(pid, friend.unitType, unit:GetX(), unit:GetY(), true)
		if new then
			local x, y = unit:GetX(), unit:GetY()
			RemoveUnit(pid, unit)
			if new:GetX() ~= x or new:GetY() ~= y then S(UnitManager, "PlaceUnit", new, x, y) end
			Set(pid, key .. "_REST", nil)
			TrackFriend(pid, friend, new, false)
			Notify(pid, "LOC_" .. friend.unitType .. "_NAME", "LOC_LUOYUN_" .. key .. "_RESTED", x, y)
		end
		return
	end
	if unit then TrackFriend(pid, friend, unit, UnitType(unit) == friend.stay); return end
	if Get(pid, key .. "_GONE") == 1 then return end
	if isStay and Get(pid, key .. "_STAY_USED") == 1 then
		-- 留守时把仅有的 1 次花掉了（例如砍树）：等休整完再回来，不然能无限砍
		if friend.rest and not rested then return end
		Set(pid, key .. "_STAY_USED", 0)
		if rested then isStay = false; Set(pid, key .. "_REST", nil); Set(pid, key .. "_CHARGES", nil) end
	end

	local usedUp = not isStay and Get(pid, key .. "_CHARGES") == 0
	local last, new = unitCache[CacheKey(pid, oldID)], nil
	if usedUp and last and last.x then
		new = CreateUnit(pid, friend.stay, last.x, last.y, true)
	else
		local home = HomeCity(pid, last and last.x, last and last.y)
		RemoveForeignCopies(friend, pid)
		if not home then return end -- 没有城就等下次
		new = CreateUnit(pid, (isStay or usedUp) and friend.stay or friend.unitType, home:GetX(), home:GetY())
		local charges = Get(pid, key .. "_CHARGES")
		if new and not isStay and not usedUp and charges then SetCharges(new, charges) end
	end
	if not new then return end
	TrackFriend(pid, friend, new, isStay or usedUp)
	if usedUp and friend.rest then Set(pid, key .. "_REST", Turn() + friend.rest) end
	if usedUp then
		Notify(pid, "LOC_" .. friend.unitType .. "_NAME", "LOC_LUOYUN_" .. key .. "_LIUSHOU", new:GetX(), new:GetY())
	end
end
local function OnChargesChanged(pid, unitID, charges)
	if not IsLuoyun(pid) then return end
	local friend = FriendOfID(pid, unitID)
	if not friend or type(charges) ~= "number" then return end
	if Get(pid, friend.key .. "_FORM") == 1 then
		if charges == 0 then Set(pid, friend.key .. "_STAY_USED", 1) end
		return
	end
	Set(pid, friend.key .. "_CHARGES", charges)
	-- 「移除」比「次数变化」先到的情况：这里补上留守版
	if charges == 0 and not IsLiving(GetUnit(pid, unitID)) then EnsureFriend(pid, friend) end
end
local function OnFriendRemoved(pid, friend, unitID)
	local unit = GetUnit(pid, unitID) -- 次数用完的单位这时还读得到，处于「即将消失」
	if IsLiving(unit) then return end -- 只是暂时离开地图
	if unit and M(unit, "GetBuildCharges") == 0 then Set(pid, friend.key .. "_CHARGES", 0) end
	-- 原因不明（可能是玩家删的，命令事件还没到）就等下回合开始再说
	if Get(pid, friend.key .. "_FORM") ~= 1 and Get(pid, friend.key .. "_CHARGES") == 0 then EnsureFriend(pid, friend) end
end

---------------------------------------------------------------- 间谍
-- 间谍出远门时会暂时离开地图，所以「不在」不等于「没了」，只认 SpyRemoved 事件。
-- SPIES：在册间谍。SPY_LOST：没了的间谍；被扣押的以后可能赎回来，要靠它认出来，免得一个变两个。
-- 每行一条：编号|名字|晋升|经验|是否已补回
local function ReadList(pid, key)
	local list = {}
	for line in string.gmatch(Get(pid, key) or "", "[^\n]+") do
		local id, name, promos, xp, rebuilt = string.match(line, "^(%-?%d+)|([^|]*)|([^|]*)|(%-?[%d%.]+)|(%d)$")
		if id then
			list[#list + 1] = { id = tonumber(id), name = name, promos = promos, xp = tonumber(xp), rebuilt = tonumber(rebuilt) }
		end
	end
	return list
end
local function WriteList(pid, key, list)
	local lines = {}
	for i, e in ipairs(list) do lines[i] = table.concat({ e.id, e.name, e.promos, e.xp, e.rebuilt or 0 }, "|") end
	Set(pid, key, table.concat(lines, "\n"))
end
local function IndexOf(list, id)
	for i, e in ipairs(list) do if e.id == id then return i end end
end
local function DescribeSpy(unit)
	local class = (Row("Units", U_SPY) or {}).PromotionClass
	local promos, xp = ReadExperience(unit, function(row) return row.PromotionClass == class end)
	local name = M(M(unit, "GetExperience"), "GetVeteranName")
	if name == nil or name == "" then name = M(unit, "GetName") or "" end
	return { id = unit:GetID(), name = (string.gsub(tostring(name), "[|\n]", " ")), promos = promos or "", xp = xp or 0 }
end
local function NoteSpy(pid, unit)
	local list, entry = ReadList(pid, "SPIES"), DescribeSpy(unit)
	local at = IndexOf(list, entry.id)
	list[at or #list + 1] = entry
	WriteList(pid, "SPIES", list)
end
local function ForgetSpy(pid, unitID)
	local list = ReadList(pid, "SPIES")
	local at = IndexOf(list, unitID)
	if at then table.remove(list, at); WriteList(pid, "SPIES", list) end
end
local function RebuildSpies(pid)
	local lost = ReadList(pid, "SPY_LOST")
	for i, entry in ipairs(lost) do
		if entry.rebuilt == 0 then
			local home = HomeCity(pid)
			if not home then return end
			-- 先记账再生成：生成时的事件要能认出这是补回来的，不是赎回来的
			lost[i].rebuilt = 1
			WriteList(pid, "SPY_LOST", lost)
			Set(pid, "SPY_BUILDING", 1)
			local unit = CreateUnit(pid, U_SPY, home:GetX(), home:GetY(), true)
			Set(pid, "SPY_BUILDING", 0)
			if not unit then
				lost[i].rebuilt = 0
				WriteList(pid, "SPY_LOST", lost)
				return
			end
			WriteExperience(unit, entry.promos, entry.xp)
			if entry.name ~= "" then M(M(unit, "GetExperience"), "SetVeteranName", Text(entry.name)) end
			NoteSpy(pid, unit)
			Notify(pid, "LOC_UNIT_SPY_NAME", "LOC_LUOYUN_SPY_RETURN", unit:GetX(), unit:GetY())
		end
	end
end
-- 地图上出现一个间谍：是在册的、赎回来的，还是新训练的。justAdded：在 UnitAddedToMap 里，不能当场删
local function OnSpySeen(pid, unit, justAdded)
	if Get(pid, "SPY_BUILDING") == 1 or not IsLiving(unit) then return end
	if IndexOf(ReadList(pid, "SPIES"), unit:GetID()) then NoteSpy(pid, unit); return end
	local lost, seen = ReadList(pid, "SPY_LOST"), DescribeSpy(unit)
	for i, entry in ipairs(lost) do
		if entry.id == seen.id or (entry.name ~= "" and entry.name == seen.name and entry.promos == seen.promos) then
			if entry.rebuilt == 1 and justAdded then Defer(pid, "units"); return end
			table.remove(lost, i)
			WriteList(pid, "SPY_LOST", lost)
			-- 首都已经有一个补回来的，赎回来的这个就收掉；还没来得及补，就留下它
			if entry.rebuilt == 1 then RemoveUnit(pid, unit) else NoteSpy(pid, unit) end
			return
		end
	end
	for i, entry in ipairs(lost) do
		if entry.rebuilt == 0 then -- 空出来的名额已经被新间谍占了，不再补，免得超过上限
			table.remove(lost, i)
			WriteList(pid, "SPY_LOST", lost)
			break
		end
	end
	NoteSpy(pid, unit)
end
-- 被除名的是哪一个：在册、现在不在、最后离开地图的那个
local spyLeft, spyLeftCount = {}, 0
local function ResolveLostSpy(pid)
	if (Get(pid, "SPY_PENDING") or 0) <= 0 then return end
	local list, pick = ReadList(pid, "SPIES"), nil
	for i, entry in ipairs(list) do
		if not IsLiving(GetUnit(pid, entry.id)) then
			local order = spyLeft[CacheKey(pid, entry.id)] or 0
			if not pick or order > pick.order then pick = { at = i, order = order } end
		end
	end
	if not pick then return end
	Set(pid, "SPY_PENDING", Get(pid, "SPY_PENDING") - 1)
	local entry = table.remove(list, pick.at)
	WriteList(pid, "SPIES", list)
	local lost = ReadList(pid, "SPY_LOST")
	entry.rebuilt = 0
	lost[#lost + 1] = entry
	WriteList(pid, "SPY_LOST", lost)
	RebuildSpies(pid)
end
local function OnSpyRemoved(pid, counterSpyPlayer)
	if not IsLuoyun(pid) then return end
	if type(counterSpyPlayer) ~= "number" or counterSpyPlayer < 0 or counterSpyPlayer == pid then return end
	Set(pid, "SPY_PENDING", (Get(pid, "SPY_PENDING") or 0) + 1)
	ResolveLostSpy(pid)
end
local function SyncSpies(pid)
	EachUnit(pid, function(unit) if UnitType(unit) == U_SPY then OnSpySeen(pid, unit) end end)
	ResolveLostSpy(pid)
	Set(pid, "SPY_PENDING", 0) -- 到这时还找不到谁没了，就当没发生，宁可不补也不多给
	RebuildSpies(pid)
end

---------------------------------------------------------------- 单位离开、被俘、被删
local function OnUnitRemoved(pid, unitID)
	if not IsLuoyun(pid) then return end
	local friend = FriendOfID(pid, unitID)
	if friend then OnFriendRemoved(pid, friend, unitID); return end
	if IndexOf(ReadList(pid, "SPIES"), unitID) then
		spyLeftCount = spyLeftCount + 1
		spyLeft[CacheKey(pid, unitID)] = spyLeftCount
		ResolveLostSpy(pid) -- SpyRemoved 先到、单位后消失的情况
	end
end
local function OnUnitCaptured(newOwner, newID, oldOwner)
	if not IsLuoyun(oldOwner) or newOwner == oldOwner then return end
	local unit = GetUnit(newOwner, newID)
	local friend = FriendOfType(UnitType(unit))
	if not friend then return end
	Defer(oldOwner, "friends")
end
local function IsDeleteCommand(command)
	if command == nil then return false end
	return IsRow(Row("UnitCommands", "UNITCOMMAND_DELETE"), command) or (UnitCommandTypes and UnitCommandTypes.DELETE == command) or false
end
local function OnUnitCommand(pid, unitID, command)
	if not IsLuoyun(pid) or not IsDeleteCommand(command) then return end
	local friend = FriendOfID(pid, unitID)
	if friend then Set(pid, friend.key .. "_GONE", 1) end
	ForgetSpy(pid, unitID)
end

---------------------------------------------------------------- 首个单位有名字
local HEROES = {
	[U_TIHUN] = { key = "HERO_TIHUN", name = "LOC_UNIT_LUOYUN_TIHUN_HERO_NAME" },
	[U_QIANLANG] = { key = "HERO_QIANLANG", name = "LOC_UNIT_LUOYUN_QIANLANG_HERO_NAME", ability = AB .. "LVLUO" },
}
local function CheckHero(pid, unit, unitType)
	local hero = HEROES[unitType]
	if not hero then return end
	local heroID = Get(pid, hero.key)
	if heroID and heroID ~= unit:GetID() then return end
	if not heroID then Set(pid, hero.key, unit:GetID()) end
	local exp = M(unit, "GetExperience")
	local name = M(exp, "GetVeteranName")
	-- 玩家自己改过名就不动
	if name == nil or name == "" then M(exp, "SetVeteranName", Text(hero.name)) end
	if hero.ability then SetAbility(unit, hero.ability, 1) end
end

---------------------------------------------------------------- 南宫婉
-- 总督查询接口按资料只在 UI 上下文有，所以主要靠总督事件自己记账
local function GovernorEstablished(pid)
	if not GetCity(pid, Get(pid, "NGW_CITY") or -1) then return false end
	if Get(pid, "NGW_EST") == 1 then return true end
	local row = Row("Governors", GOVERNOR)
	local strength = row and row.TransitionStrength or 100
	local need = math.floor(500 / math.max(strength, 1)) -- 100 是 5 回合
	return Turn() >= (Get(pid, "NGW_TURN") or math.huge) + need
end
local function HasGovernorPower(pid, suffix)
	return Get(pid, "NGW_" .. suffix) == 1 and GovernorEstablished(pid)
end
local function OnGovernorAssigned(cityOwner, cityID, governorOwner, governorType)
	if not IsLuoyun(governorOwner) or not IsRow(Row("Governors", GOVERNOR), governorType) then return end
	AddEraScoreOnce(governorOwner, "NANGONGWAN", NANGONGWAN_ERA_SCORE, "任命南宫婉")
	if cityOwner == governorOwner and GetCity(governorOwner, cityID) then
		if Get(governorOwner, "NGW_CITY") == cityID then return end
		Set(governorOwner, "NGW_CITY", cityID)
		Set(governorOwner, "NGW_TURN", Turn())
	else
		Set(governorOwner, "NGW_CITY", -1)
	end
	Set(governorOwner, "NGW_EST", 0)
end
local function OnGovernorEstablished(cityOwner, cityID, governorOwner, governorType)
	if not IsLuoyun(governorOwner) or not IsRow(Row("Governors", GOVERNOR), governorType) then return end
	if cityOwner ~= governorOwner or not GetCity(governorOwner, cityID) then return end
	Set(governorOwner, "NGW_CITY", cityID)
	Set(governorOwner, "NGW_EST", 1)
end
-- 只占无主的地，不抢别人的（抢地会惹外交麻烦）
local function ClaimPlot(pid, cityID, plot)
	if M(plot, "GetOwner") ~= -1 then return end
	local manager = WorldBuilder and M(WorldBuilder, "CityManager")
	if manager then M(manager, "SetPlotOwner", plot:GetX(), plot:GetY(), pid, cityID) end
	if M(plot, "GetOwner") == -1 then M(plot, "SetOwner", pid, cityID, true) end
end
local function ClaimSecondRing(pid, cityID, x, y)
	for _, plot in ipairs(PlotsWithin(x, y, 2)) do ClaimPlot(pid, cityID, plot) end
end
-- 现有领土往外一圈，最远到市民能工作的三环
local EXPAND_RADIUS = 3
local function BorderPlots(pid, city)
	local out = {}
	for _, plot in ipairs(PlotsWithin(city:GetX(), city:GetY(), EXPAND_RADIUS)) do
		if M(plot, "GetOwner") == -1 then
			for dir = 0, 5 do
				local near = S(Map, "GetAdjacentPlot", plot:GetX(), plot:GetY(), dir)
				if near and M(near, "GetOwner") == pid then
					-- 问得到归属城市就要求是这座城的地，免得把远处的地算给它
					local holder = S(Cities, "GetPlotPurchaseCity", near)
					if not Method(holder, "GetID") or holder:GetID() == city:GetID() then out[#out + 1] = plot; break end
				end
			end
		end
	end
	return out
end
local function HasFinishedDongfu(city)
	local row = Row("Districts", D_DONGFU)
	for _, plot in ipairs(row and PlotsWithin(city:GetX(), city:GetY(), 3) or {}) do
		if M(plot, "GetDistrictType") == row.Index then
			local district = S(CityManager, "GetDistrictAt", plot:GetX(), plot:GetY())
			local owner = M(district, "GetCity")
			if M(district, "IsComplete") == true and owner and owner:GetID() == city:GetID() then return true end
		end
	end
	return false
end
-- 点下晋升的当场效果，每个只发一次，不等她就职；以后新城、新洞府、新时代的那份见 HasGovernorPower 的几处
local PROMOTED_NOW = {
	TAOLI = function(pid, cities)
		for _, city in ipairs(cities) do CreateUnit(pid, U_BUILDER, city:GetX(), city:GetY()) end
	end,
	KAISHAN = function(pid, cities)
		-- 先全部算好再占，不然后面的城会接着前面刚占的地继续扩
		local border = {}
		for i, city in ipairs(cities) do border[i] = BorderPlots(pid, city) end
		for i, city in ipairs(cities) do
			for _, plot in ipairs(border[i]) do ClaimPlot(pid, city:GetID(), plot) end
			Log("开山立派 城" .. city:GetID() .. " 外扩" .. #border[i] .. "格")
		end
	end,
	DONGTIAN = function(_, cities)
		for _, city in ipairs(cities) do if HasFinishedDongfu(city) then GiveBuilding(city, B_SHRINE) end end
	end,
	DAOLV = function(pid) M(M(Player(pid), "GetGovernors"), "ChangeGovernorPoints", 1) end,
}
local function OnGovernorPromoted(pid, governorType, promotion)
	if not IsLuoyun(pid) or not IsRow(Row("Governors", GOVERNOR), governorType) then return end
	for suffix, grant in pairs(PROMOTED_NOW) do
		if IsRow(Row("GovernorPromotions", GOV_PROMO .. suffix), promotion) and Get(pid, "NGW_" .. suffix) ~= 1 then
			Set(pid, "NGW_" .. suffix, 1)
			local cities = {}
			EachCity(pid, function(city) cities[#cities + 1] = city end)
			grant(pid, cities)
		end
	end
end

---------------------------------------------------------------- 时代推进
local function SyncEra(pid)
	local era = EraIndex(pid)
	if not era then return end
	local last = Get(pid, "ERA")
	if last == era then return end
	Set(pid, "ERA", era)
	if not last or era < last then return end
	if HasGovernorPower(pid, "DAOLV") then
		M(M(Player(pid), "GetGovernors"), "ChangeGovernorPoints", era - last)
	end
	local tier = Tier(pid)
	if tier > math.min(last, HUASHEN_TIER) then
		Notify(pid, "LOC_" .. U_HANLI .. "_NAME", "LOC_LUOYUN_BREAKTHROUGH_" .. tier)
		News(pid, "HANLI", "LOC_LUOYUN_NEWS_BREAKTHROUGH", "LOC_LUOYUN_BREAKTHROUGH_" .. tier)
	end
end

-- 灵眼之树跟着首都走：现在的首都没有就补，别的城里多出来的拆掉。还没有首都时先给第一座城
local function EnsureLingyan(pid, city)
	local capital = M(M(Player(pid), "GetCities"), "GetCapitalCity")
	if not capital then
		if Get(pid, "LINGYAN") then return end
		capital = city
	end
	if not capital or not GiveBuilding(capital, B_LINGYAN) then return end
	if not Get(pid, "LINGYAN") then
		News(pid, "LINGYAN", "LOC_BUILDING_LUOYUN_LINGYAN_NAME", "LOC_LUOYUN_NEWS_LINGYAN")
	end
	Set(pid, "LINGYAN", 1)
	EachCity(pid, function(other)
		if other:GetID() ~= capital:GetID() then TakeBuilding(other, B_LINGYAN) end
	end)
end
-- 进日志核对用：市中心那一格现在的产出
local function LogLingyanPlot(pid)
	local capital = M(M(Player(pid), "GetCities"), "GetCapitalCity")
	local plot = capital and Map.GetPlot(capital:GetX(), capital:GetY())
	if not plot then return end
	local parts = {}
	for _, key in ipairs({ "SCIENCE", "CULTURE", "FOOD", "FAITH" }) do
		local row = Row("Yields", "YIELD_" .. key)
		parts[#parts + 1] = key .. "=" .. tostring(row and M(plot, "GetYield", row.Index))
	end
	LogOnce("灵眼地块产出 时代" .. tostring(EraIndex(pid)) .. " " .. table.concat(parts, " "))
end
local function OnCapitalChanged(pid) if IsLuoyun(pid) then EnsureLingyan(pid) end end

local function MarkContinent(pid, plot)
	local continent = M(plot, "GetContinentType")
	if not continent or continent == -1 then return false end
	if Get(pid, "CONT_" .. continent) then return false end
	Set(pid, "CONT_" .. continent, 1)
	return true
end
local function MarkHomeContinents(pid)
	if Get(pid, "CONT_INIT") then return end
	local plot = M(Player(pid), "GetStartingPlot")
	if type(plot) == "number" then plot = S(Map, "GetPlotByIndex", plot) end
	if plot then MarkContinent(pid, plot) end
	EachUnit(pid, function(unit) MarkContinent(pid, S(Map, "GetPlot", unit:GetX(), unit:GetY())) end)
	EachCity(pid, function(city) MarkContinent(pid, S(Map, "GetPlot", city:GetX(), city:GetY())) end)
	Set(pid, "CONT_INIT", 1)
end

-- 每回合开始、开局、换时代、建城时调用；重复调用没有副作用
local function SyncPlayer(pid, city)
	pending[pid] = nil -- 下面会整个扫一遍
	SyncEra(pid)
	EachUnit(pid, function(unit)
		local unitType = UnitType(unit)
		NoteStrength(pid, unitType)
		CheckHero(pid, unit, unitType)
		SwapFirst(pid, unit, unitType)
	end)
	for _, friend in ipairs(FRIENDS) do EnsureFriend(pid, friend) end
	SyncSpies(pid)
	local hanli = EnsureHanli(pid)
	if hanli then SyncHanli(pid, hanli); BackupHanli(pid, hanli) end
	for _, companion in ipairs(COMPANIONS) do EnsureCompanion(pid, companion) end
	SyncDangzai(pid)
	EnsureLingyan(pid, city)
	LogLingyanPlot(pid)
end
local function FlushPending()
	if next(pending) == nil then return end
	local work = pending
	pending = {}
	for pid, what in pairs(work) do
		if what.units then
			EachUnit(pid, function(unit)
				local unitType = UnitType(unit)
				SwapFirst(pid, unit, unitType)
				if unitType == U_SPY then OnSpySeen(pid, unit) end
			end)
		end
		if what.friends then
			for _, friend in ipairs(FRIENDS) do EnsureFriend(pid, friend) end
		end
	end
end

---------------------------------------------------------------- 机缘
local function PickBoost(tableName, keyField, era, isOpen)
	local boostable = {}
	Each("Boosts", function(row) if row[keyField] then boostable[row[keyField]] = true end end)
	for limit = era, era + 1 do -- 先挑本时代及以前的，没有再看下一个时代
		local list = {}
		Each(tableName, function(row)
			local eraRow = Row("Eras", row.EraType)
			if eraRow and eraRow.ChronologyIndex - 1 <= limit and boostable[row[keyField]] and isOpen(row.Index) then
				list[#list + 1] = row
			end
		end)
		if #list > 0 then return list[Rand(#list) + 1] end
	end
	return nil
end
local function GiveBoost(pid, era, kind)
	local isTech = kind == "EUREKA"
	local progress = M(Player(pid), isTech and "GetTechs" or "GetCulture")
	local hasName = isTech and "HasTech" or "HasCivic"
	local row = PickBoost(isTech and "Technologies" or "Civics", isTech and "TechnologyType" or "CivicType", era,
		function(index)
			return M(progress, hasName, index) == false and M(progress, "HasBoostBeenTriggered", index) == false
		end)
	if not row then return nil end
	local _, ok = M(progress, "TriggerBoost", row.Index)
	return ok and Text(row.Name) or nil
end
local function GiveRelic(pid)
	-- 首选数据里自己的 Modifier，其次借用部落村庄给遗物的那个
	local goody = Row("GoodyHutSubTypes", "GOODYHUT_ONE_RELIC")
	for _, id in ipairs({ "LYZ_JIYUAN_RELIC", goody and goody.ModifierID or nil }) do
		if Row("Modifiers", id) then
			local _, ok = M(Player(pid), "AttachModifierByID", id)
			if ok then return true end
		end
	end
	return false
end
local function GrantJiyuan(pid, x, y)
	local era, roll, kind = EraIndex(pid) or 0, Rand(100), "GOLD"
	for _, entry in ipairs(JIYUAN_WEIGHTS) do
		if roll < entry[2] then kind = entry[1]; break end
		roll = roll - entry[2]
	end
	local detail
	if kind == "EUREKA" or kind == "INSPIRATION" then
		detail = GiveBoost(pid, era, kind)
		if not detail then kind = "GOLD" end -- 没有可激发的，改给金币
	elseif kind == "RELIC" and not GiveRelic(pid) then
		kind = "FAITH"
	end
	if kind == "GOLD" then
		detail = JiyuanGold(era)
		M(M(Player(pid), "GetTreasury"), "ChangeGoldBalance", detail)
	elseif kind == "FAITH" then
		detail = JiyuanFaith(era)
		M(M(Player(pid), "GetReligion"), "ChangeFaithBalance", detail)
	end
	local scored = AddEraScore(pid, JIYUAN_ERA_SCORE, "机缘")
	Notify(pid, "LOC_LUOYUN_JIYUAN_TITLE", "LOC_LUOYUN_JIYUAN_" .. kind, x, y, detail)
	News(pid, "JIYUAN", "LOC_LUOYUN_JIYUAN_TITLE", "LOC_LUOYUN_JIYUAN_" .. kind, detail, scored and JIYUAN_ERA_SCORE or 0)
end

-- 同一个村庄可能同时触发两个事件，同玩家同地块同回合只发一次
local jiyuanSeen = {}
local function TryJiyuan(pid, x, y)
	local key = pid .. ":" .. tostring(x) .. ":" .. tostring(y)
	if jiyuanSeen[key] == Turn() then return end
	jiyuanSeen[key] = Turn()
	GrantJiyuan(pid, x, y)
end
local function OnImprovementActivated(x, y, unitOwner, unitID, improvement)
	if not IsLuoyun(unitOwner) then return end
	if IsRow(Row("Improvements", "IMPROVEMENT_BARBARIAN_CAMP"), improvement)
		or IsRow(Row("Improvements", "IMPROVEMENT_GOODY_HUT"), improvement) then
		TryJiyuan(unitOwner, x, y)
	end
end
local function OnGoodyHutReward(pid, unitID, rewardType)
	if not IsLuoyun(pid) then return end
	if IsRow(Row("GoodyHuts", "METEOR_GOODIES"), rewardType) then return end -- 陨石坑不算村庄
	local unit = GetUnit(pid, unitID)
	if unit then TryJiyuan(pid, unit:GetX(), unit:GetY()) end
end

---------------------------------------------------------------- 战斗
-- 曲魂打仗的经验记给韩立。他自己不得经验（免得弹出单独的晋升），所以按原版规则算一份：
-- 双方基础战斗力之比，进攻 +1，打城区 3，击杀另加 2；韩立满 2 级后打蛮族只得 1
local function GiveHanliXP(pid, amount)
	local hanli = FindHanli(pid)
	if not hanli then Set(pid, "HANLI_XP", (Get(pid, "HANLI_XP") or 0) + amount); return end
	local exp = M(hanli, "GetExperience")
	local now, need = M(exp, "GetExperiencePoints"), M(exp, "GetExperienceForNextLevel")
	-- 和原版一样，攒满了没晋升就不再涨
	if type(now) == "number" and type(need) == "number" and need > 0 then amount = math.min(amount, need - now) end
	if amount > 0 then M(exp, "ChangeExperience", amount); BackupHanli(pid, hanli) end
end
local function IsQuhun(pid, unitID)
	return IsLuoyun(pid) and type(unitID) == "number" and unitID >= 0 and Get(pid, "QUHUN_ID") == unitID and not DeathTurn(pid, QUHUN)
end
local function BarbarianCapped(pid, foe)
	local level = M(M(FindHanli(pid), "GetExperience"), "GetLevel")
	return M(Player(foe), "IsBarbarian") == true and type(level) == "number" and level >= 2
end
local function ShareQuhunXP(pid, foe, foeUnit, attacking)
	local xp = 3
	if type(foeUnit) == "number" and foeUnit >= 0 then
		local foeType = (unitCache[CacheKey(foe, foeUnit)] or {}).type or UnitType(GetUnit(foe, foeUnit))
		local combat = (Row("Units", foeType) or {}).Combat or 0
		xp = math.max(1, math.min(5, math.floor(combat / (Get(pid, "MAX_COMBAT") or 20) + 0.5))) + (attacking and 1 or 0)
	end
	GiveHanliXP(pid, BarbarianCapped(pid, foe) and 1 or xp)
end
local function OnCombatOccurred(attacker, attackerUnit, defender, defenderUnit)
	if not AnyLuoyun() then return end
	if IsQuhun(attacker, attackerUnit) then ShareQuhunXP(attacker, defender, defenderUnit, true) end
	if IsQuhun(defender, defenderUnit) then ShareQuhunXP(defender, attacker, attackerUnit, false) end
	for _, side in ipairs({ { attacker, attackerUnit }, { defender, defenderUnit } }) do
		local pid, unitID = side[1], side[2]
		if type(pid) == "number" and type(unitID) == "number" and pid >= 0 and unitID >= 0 then
			local unit = GetUnit(pid, unitID)
			if unit then
				CacheUnit(pid, unitID, unit)
				if IsLuoyun(pid) and UnitType(unit) == U_HANLI then BackupHanli(pid, unit) end
			end
		end
	end
end

local function PromotionInData(promotion)
	local found = false
	Each("UnitPromotionModifiers", function(row) if row.UnitPromotionType == promotion then found = true end end)
	return found
end
-- 数据没给这个晋升挂效果时，才由脚本来做
local function ScriptedPromotion(hanli, suffix)
	local row = Row("UnitPromotions", PROMO .. suffix)
	return row and M(M(hanli, "GetExperience"), "HasPromotion", row.Index) == true and not PromotionInData(PROMO .. suffix)
end
local function Heal(unit, amount)
	M(unit, "SetDamage", math.max(0, (M(unit, "GetDamage") or 0) - amount))
end

local function OnUnitKilled(deadOwner, deadID, killerOwner, killerID)
	if not AnyLuoyun() or type(deadOwner) ~= "number" or type(deadID) ~= "number" then return end
	-- 已死单位的坐标不可信，平时记的优先，没有记录才去读它本人
	local dead = unitCache[CacheKey(deadOwner, deadID)] or CacheUnit(deadOwner, deadID)
	if dead.x and dead.x < 0 then dead.x, dead.y = nil, nil end

	if IsLuoyun(killerOwner) and killerOwner ~= deadOwner and type(killerID) == "number" and killerID >= 0 then
		local row = Row("Units", dead.type)
		local gold = math.floor((row and row.Combat or 0) * KILL_GOLD_PERCENT / 100)
		if gold > 0 then M(M(Player(killerOwner), "GetTreasury"), "ChangeGoldBalance", gold) end
		if IsQuhun(killerOwner, killerID) and not BarbarianCapped(killerOwner, deadOwner) then GiveHanliXP(killerOwner, 2) end
		if Get(killerOwner, "HANLI_ID") == killerID then
			local hanli = FindHanli(killerOwner)
			if hanli and ScriptedPromotion(hanli, "XUTIANDING") then Heal(hanli, 50) end
		end
	end

	local hanliDied = IsLuoyun(deadOwner) and (dead.type == U_HANLI or Get(deadOwner, "HANLI_ID") == deadID)
	-- 韩立自己和随从（能重生）的死不算试炼
	local noTrial = hanliDied
	for _, companion in ipairs(COMPANIONS) do
		if IsLuoyun(deadOwner) and (dead.type == companion.unitType or Get(deadOwner, companion.key .. "_ID") == deadID) then noTrial = true end
	end
	for _, pid in ipairs(LuoyunPlayers()) do
		if not noTrial then
			local hanli = FindHanli(pid)
			local d = hanli and Distance(hanli:GetX(), hanli:GetY(), dead.x, dead.y)
			if d and d <= 1 then AddTrial(pid, hanli) end
		end
	end

	if hanliDied then
		-- 先把旧编号清掉，免得把正在消失的单位当成还活着
		Set(deadOwner, "HANLI_SPAWNED", 1)
		Set(deadOwner, "HANLI_ID", -1)
		Set(deadOwner, "HANLI_X", dead.x)
		Set(deadOwner, "HANLI_Y", dead.y)
		if not FindUnit(deadOwner, U_HANLI, deadID) then ReviveHanli(deadOwner) end
	elseif IsLuoyun(deadOwner) then
		for _, companion in ipairs(COMPANIONS) do
			if dead.type == companion.unitType or Get(deadOwner, companion.key .. "_ID") == deadID then
				Set(deadOwner, companion.key .. "_SPAWNED", 1)
				Set(deadOwner, companion.key .. "_ID", -1)
				Set(deadOwner, companion.key .. "_DIED", Turn())
			end
		end
	end
	if IsLuoyun(deadOwner) then SyncDangzai(deadOwner) end
	unitCache[CacheKey(deadOwner, deadID)] = nil
end

---------------------------------------------------------------- 单位事件
local function OnUnitAdded(pid, unitID)
	if not AnyLuoyun() then return end
	local unit = GetUnit(pid, unitID)
	unitCache[CacheKey(pid, unitID)] = nil -- 编号可能被重复使用
	local entry = CacheUnit(pid, unitID, unit)
	if not unit then return end
	local friend = FriendOfType(entry.type)
	if friend then
		-- 出现在别人手里：稍后收掉，主人那边重新出现
		local owner = M(unit, "GetOriginalOwner")
		if IsLuoyun(owner) and owner ~= pid then Defer(owner, "friends"); return end
	end
	if not IsLuoyun(pid) then return end
	CheckHero(pid, unit, entry.type)
	for _, each in ipairs(FRIENDS) do
		if entry.type == each.from and not Get(pid, each.key .. "_SPAWNED") then Defer(pid, "units") end
	end
	if entry.type == U_SPY then OnSpySeen(pid, unit, true) end
	if NoteStrength(pid, entry.type) then
		local hanli = FindHanli(pid)
		if hanli then SyncBaseStrength(pid, hanli) end
		for _, companion in ipairs(COMPANIONS) do
			local follower = FindCompanion(pid, companion)
			if follower then SyncBaseStrength(pid, follower) end
		end
	end
end
local function OnUnitUpgraded(pid, unitID)
	if IsLuoyun(pid) then OnUnitAdded(pid, unitID) end
end
local function OnUnitMoved(pid, unitID, x, y)
	if not AnyLuoyun() then return end
	local entry = CacheUnit(pid, unitID, nil, x, y)
	if not IsLuoyun(pid) then return end
	if entry.type == U_HANLI or entry.type == U_QUHUN then SyncDangzai(pid) end
	if entry.type ~= U_LINGZHOU then
		MarkContinent(pid, S(Map, "GetPlot", x, y)) -- 别的单位先踏上去的不算神风舟发现
		return
	end
	local visibility = PlayerVisibilityManager and S(PlayerVisibilityManager, "GetPlayerVisibility", pid)
	for _, plot in ipairs(PlotsWithin(x, y, 2)) do
		local seen = visibility and M(visibility, "IsRevealed", plot:GetIndex())
		if seen ~= false and MarkContinent(pid, plot) then
			M(M(Player(pid), "GetReligion"), "ChangeFaithBalance", NewLandFaith(EraIndex(pid) or 0))
		end
	end
end
-- 走完或瞬移后再对一次位置：UnitMoved 触发时坐标可能还没更新
local function OnUnitSettled(pid, unitID)
	FlushPending()
	if not IsLuoyun(pid) then return end
	if unitID == Get(pid, "HANLI_ID") or unitID == Get(pid, "QUHUN_ID") then SyncDangzai(pid) end
end
local function OnUnitPromoted(pid, unitID)
	if not IsLuoyun(pid) then return end
	if IndexOf(ReadList(pid, "SPIES"), unitID) then
		local spy = GetUnit(pid, unitID)
		if IsLiving(spy) then NoteSpy(pid, spy) end
	end
	if Get(pid, "HANLI_ID") ~= unitID then return end
	local hanli = FindHanli(pid)
	if not hanli then return end
	BackupHanli(pid, hanli)
	for _, companion in ipairs(COMPANIONS) do
		local follower = companion.copyPromos and not DeathTurn(pid, companion) and FindCompanion(pid, companion)
		if follower then SyncCompanion(pid, companion, follower) end
	end
end

---------------------------------------------------------------- 城市事件
local function OnCityBuilt(pid, cityID, x, y)
	if not IsLuoyun(pid) then return end
	local city = GetCity(pid, cityID)
	SyncPlayer(pid, city)
	MarkContinent(pid, S(Map, "GetPlot", x, y))
	if HasGovernorPower(pid, "TAOLI") then CreateUnit(pid, U_BUILDER, x, y) end
	if HasGovernorPower(pid, "KAISHAN") then ClaimSecondRing(pid, cityID, x, y) end
end

-- fromBackup：来自备用事件，它在读档时可能把旧区域重报一遍，所以只认自己建的城
local function OnDistrictDone(pid, districtType, x, y, fromBackup)
	if not IsLuoyun(pid) then return end
	local row = Row("Districts", districtType)
	if not row then return end
	local district = S(CityManager, "GetDistrictAt", x, y)
	if district and M(district, "IsComplete") == false then return end
	local city = M(district, "GetCity") or S(Cities, "GetPlotPurchaseCity", S(Map, "GetPlot", x, y))
	if not city then return end
	local ownCity = M(city, "GetOriginalOwner") == pid
	if fromBackup and not ownCity then return end

	local plotKey = "DISTRICT_" .. x .. "_" .. y
	if Get(pid, plotKey) then return end
	Set(pid, plotKey, 1)

	local isSpecialty = row.RequiresPopulation == true or row.RequiresPopulation == 1
	if isSpecialty and ownCity then
		-- 按城市位置记，城丢了再打回来也不会给第二次
		local cityKey = "YOUJIAO_" .. city:GetX() .. "_" .. city:GetY()
		if not Get(pid, cityKey) then
			Set(pid, cityKey, 1)
			M(city, "ChangePopulation", 1)
		end
	end
	if row.DistrictType == D_DONGFU and HasGovernorPower(pid, "DONGTIAN") then GiveBuilding(city, B_SHRINE) end
end
local function OnDistrictConstructed(pid, districtType, x, y) OnDistrictDone(pid, districtType, x, y, false) end
local function OnDistrictProgress(pid, districtID, cityID, x, y, districtType, era, civ, percent)
	if type(percent) == "number" and percent >= 100 then OnDistrictDone(pid, districtType, x, y, true) end
end

---------------------------------------------------------------- 回合和开局
local function OnTurnStarted(pid)
	if not IsLuoyun(pid) then return end
	BuildCache()
	MarkHomeContinents(pid)
	SyncPlayer(pid)
end
local function OnTurnEnded(pid)
	if not IsLuoyun(pid) then return end
	local hanli = FindHanli(pid)
	if not hanli then return end
	-- 长春功的脚本版：这回合动过，原版不会回血，补 10
	if ScriptedPromotion(hanli, "CHANGCHUN")
		and (M(hanli, "GetMovesRemaining") or 0) < (M(hanli, "GetMaxMoves") or 0) then
		Heal(hanli, 10)
	end
	BackupHanli(pid, hanli)
end
local function OnEraChanged(pid) if IsLuoyun(pid) then SyncPlayer(pid) end end
local function SyncAll()
	for _, pid in ipairs(LuoyunPlayers()) do BuildCache(); SyncPlayer(pid) end
end

---------------------------------------------------------------- 注册
local function Register(source, sourceName, event, handler)
	local ok, err = pcall(function()
		source[event].Add(function(...)
			local fine, why = pcall(handler, ...)
			if not fine then Log(event .. " 处理出错：" .. tostring(why)) end
		end)
	end)
	Log((ok and "已注册 " or "注册失败 ") .. sourceName .. "." .. event .. (ok and "" or "：" .. tostring(err)))
end

Register(LuaEvents, "LuaEvents", "NewGameInitialized", SyncAll)
Register(Events, "Events", "LoadScreenClose", SyncAll)
Register(GameEvents, "GameEvents", "PlayerTurnStarted", OnTurnStarted)
Register(Events, "Events", "PlayerTurnDeactivated", OnTurnEnded)
Register(Events, "Events", "PlayerEraChanged", OnEraChanged)
Register(Events, "Events", "GameEraChanged", SyncAll)
Register(GameEvents, "GameEvents", "CityBuilt", OnCityBuilt)
Register(GameEvents, "GameEvents", "OnDistrictConstructed", OnDistrictConstructed)
Register(Events, "Events", "DistrictBuildProgressChanged", OnDistrictProgress)
Register(Events, "Events", "ImprovementActivated", OnImprovementActivated)
Register(Events, "Events", "GoodyHutReward", OnGoodyHutReward)
Register(GameEvents, "GameEvents", "OnCombatOccurred", OnCombatOccurred)
Register(Events, "Events", "UnitKilledInCombat", OnUnitKilled)
Register(Events, "Events", "UnitAddedToMap", OnUnitAdded)
Register(Events, "Events", "UnitUpgraded", OnUnitUpgraded)
Register(Events, "Events", "UnitMoved", OnUnitMoved)
Register(Events, "Events", "UnitMoveComplete", OnUnitSettled)
Register(Events, "Events", "UnitTeleported", OnUnitSettled)
Register(Events, "Events", "UnitPromoted", OnUnitPromoted)
Register(Events, "Events", "UnitChargesChanged", OnChargesChanged)
Register(Events, "Events", "UnitRemovedFromMap", OnUnitRemoved)
Register(Events, "Events", "UnitCaptured", OnUnitCaptured)
Register(Events, "Events", "UnitCommandStarted", OnUnitCommand)
Register(Events, "Events", "SpyRemoved", OnSpyRemoved)
Register(Events, "Events", "CapitalCityChanged", OnCapitalChanged)
Register(Events, "Events", "GovernorAssigned", OnGovernorAssigned)
Register(Events, "Events", "GovernorEstablished", OnGovernorEstablished)
Register(Events, "Events", "GovernorPromoted", OnGovernorPromoted)
Log("脚本加载完成")
