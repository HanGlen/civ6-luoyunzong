-- 落云宗 · 韩立：玩法脚本（Gameplay Script 上下文，风云变幻规则集）
-- 编号照 docs/DESIGN.md，和数据的接口照 docs/TECH.md，没在游戏里证实的接口见 docs/VERIFY.lua.md。

local CIV, LEADER = "CIVILIZATION_LUOYUN", "LEADER_HANLI"
local U_HANLI, U_QUHUN, U_SECOND = "UNIT_LUOYUN_HANLI", "UNIT_LUOYUN_QUHUN", "UNIT_LUOYUN_DIERYUANYING"
local U_TIHUN, U_QIANLANG, U_LINGZHOU = "UNIT_LUOYUN_TIHUN", "UNIT_LUOYUN_QIANLANG", "UNIT_LUOYUN_LINGZHOU"
local B_LINGYAN, B_SHRINE, D_DONGFU = "BUILDING_LUOYUN_LINGYAN", "BUILDING_SHRINE", "DISTRICT_LUOYUN_DONGFU"
local GOVERNOR, GOV_PROMO = "GOVERNOR_LUOYUN_NANGONGWAN", "GOVERNOR_PROMOTION_LUOYUN_NGW_"
local AB, PROMO = "ABILITY_LUOYUN_", "PROMOTION_LUOYUN_HANLI_"

-- 数值都在这里调
local TRIAL_MAX = 6
local JIEDAN_TIER = 2            -- 结丹：战败留 50 血
local HUASHEN_TIER = 4           -- 化神：第二元婴
local REFORM_TURNS = 10
local KILL_GOLD_PERCENT = 30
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

---------------------------------------------------------------- 通知
local function Text(key, ...) return (S(Locale, "Lookup", key, ...)) or key end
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

local function EachCity(pid, fn)
	local cities = M(Player(pid), "GetCities")
	if not Method(cities, "Members") then return end
	local ok, err = pcall(function() for _, city in cities:Members() do fn(city) end end)
	if not ok then LogOnce("遍历城市出错：" .. tostring(err)) end
end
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

---------------------------------------------------------------- 单位
local function UnitType(unit)
	local row = unit and Row("Units", (M(unit, "GetType")))
	return row and row.UnitType or nil
end
local function IsLiving(unit)
	return unit ~= nil and M(unit, "IsDead") ~= true and M(unit, "IsDelayedDeath") ~= true
end
local function GetUnit(pid, unitID) return (S(UnitManager, "GetUnit", pid, unitID)) end
local function EachUnit(pid, fn)
	local units = M(Player(pid), "GetUnits")
	if not Method(units, "Members") then return end
	local ok, err = pcall(function() for _, unit in units:Members() do fn(unit) end end)
	if not ok then LogOnce("遍历单位出错：" .. tostring(err)) end
end
local function FindUnit(pid, unitType, exceptID, x, y)
	local found
	EachUnit(pid, function(unit)
		if not found and unit:GetID() ~= exceptID and UnitType(unit) == unitType and IsLiving(unit)
			and (x == nil or (unit:GetX() == x and unit:GetY() == y)) then
			found = unit
		end
	end)
	return found
end
local function CreateUnit(pid, unitType, x, y)
	local row = Row("Units", unitType)
	if not row then LogOnce("数据库里没有 " .. unitType); return nil end
	local plot = FindSpawnPlot(pid, x, y)
	if not plot then return nil end
	local px, py = plot:GetX(), plot:GetY()
	local unit = S(UnitManager, "InitUnit", pid, unitType, px, py)
	-- InitUnit 可能不返回单位对象，先在原地找，确定没生成才换另一个接口，免得生成两个
	if not Method(unit, "GetID") then unit = FindUnit(pid, unitType, nil, px, py) end
	if not unit then
		M(M(Player(pid), "GetUnits"), "Create", row.Index, px, py)
		unit = FindUnit(pid, unitType, nil, px, py)
	end
	if not unit then Log("生成单位失败：" .. unitType) end
	return unit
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
		local _, done = M(abilities, "ChangeAbilityCount", ability, want - now)
		if done then M(unit, "SetProperty", propKey, want) end
	end
end

local baseTiers
local function SyncBaseStrength(pid, unit)
	if not baseTiers then
		baseTiers = {}
		Each("UnitAbilities", function(row)
			local n = string.match(row.UnitAbilityType, "^ABILITY_LUOYUN_HANLI_BASE_(%d+)$")
			if n then baseTiers[#baseTiers + 1] = tonumber(n) end
		end)
		table.sort(baseTiers)
	end
	local need, pick = (Get(pid, "MAX_MELEE") or 20) - 20, nil
	for _, n in ipairs(baseTiers) do if n <= need then pick = n end end
	-- 先关旧档再开新档
	for _, n in ipairs(baseTiers) do if n ~= pick then SetAbility(unit, AB .. "HANLI_BASE_" .. n, 0) end end
	if pick then SetAbility(unit, AB .. "HANLI_BASE_" .. pick, 1) end
end
-- 记录造过的最强近战基础值，有提高返回 true
local function NoteMelee(pid, unitType)
	local row = Row("Units", unitType)
	if row and row.PromotionClass == "PROMOTION_CLASS_MELEE" and (row.Combat or 0) > (Get(pid, "MAX_MELEE") or 20) then
		Set(pid, "MAX_MELEE", row.Combat)
		return true
	end
	return false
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
	SetAbility(unit, AB .. "JINGJIE", tier)
	SetAbility(unit, AB .. "SHILIAN", Get(pid, "TRIAL") or 0)
	SyncBaseStrength(pid, unit)
end

local function BackupHanli(pid, unit)
	local exp = M(unit, "GetExperience")
	if not exp then return end
	local xp = M(exp, "GetExperiencePoints")
	if xp then Set(pid, "HANLI_XP", xp) end
	local names, readable = {}, true
	Each("UnitPromotions", function(row)
		if string.find(row.UnitPromotionType, PROMO, 1, true) == 1 then
			local has, ok = M(exp, "HasPromotion", row.Index)
			if not ok then readable = false elseif has then names[#names + 1] = row.UnitPromotionType end
		end
	end)
	-- 晋升只增不减；读到空的多半是单位已经失效，不拿它覆盖备份
	if readable and #names > 0 then Set(pid, "HANLI_PROMOS", table.concat(names, ",")) end
	Set(pid, "HANLI_X", unit:GetX())
	Set(pid, "HANLI_Y", unit:GetY())
end
local function RestoreHanli(pid, unit)
	local exp = M(unit, "GetExperience")
	for name in string.gmatch(Get(pid, "HANLI_PROMOS") or "", "[^,]+") do
		local row = Row("UnitPromotions", name)
		if row and M(exp, "HasPromotion", row.Index) ~= true then M(exp, "SetPromotion", row.Index) end
	end
	local missing = (Get(pid, "HANLI_XP") or 0) - (M(exp, "GetExperiencePoints") or 0)
	if missing > 0 then M(exp, "ChangeExperience", missing) end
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
	RestoreHanli(pid, unit)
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
	SetAbility(hanli, AB .. "SHILIAN", trial + 1)
end

---------------------------------------------------------------- 随从：曲魂、第二元婴
-- 都是全场唯一，基础战斗力跟随最强近战，阵亡后过 10 回合在首都满血重生
local COMPANIONS = {
	{ unitType = U_QUHUN, key = "QUHUN", tier = 0, reformText = "LOC_LUOYUN_QUHUN_REFORM", abilities = { { "QUHUN_SHADAN", 2 } } },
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
	elseif companion == QUHUN and not HomeCity(pid) then
		Set(pid, "START_TURN", Turn()) -- 还没建城才算开局，要顶掉一个勇士
	end
end

-- 曲魂顶掉开局送的那一个勇士。只在开局那一回合做，认准一个编号，绝不碰第二个
local function RemoveStartWarrior(pid)
	if Get(pid, "WARRIOR_GONE") or Get(pid, "START_TURN") ~= Turn() or HomeCity(pid) then return end
	local id = Get(pid, "WARRIOR_ID")
	local warrior
	if id then warrior = GetUnit(pid, id) else warrior = FindUnit(pid, "UNIT_WARRIOR") end
	if warrior then
		id = warrior:GetID()
		Set(pid, "WARRIOR_ID", id)
		S(UnitManager, "Kill", warrior, false)
		warrior = GetUnit(pid, id)
		if IsLiving(warrior) then M(M(Player(pid), "GetUnits"), "Destroy", warrior) end
	end
	if id and not IsLiving(GetUnit(pid, id)) then Set(pid, "WARRIOR_GONE", 1) end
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
local function OnGovernorPromoted(pid, governorType, promotion)
	if not IsLuoyun(pid) or not IsRow(Row("Governors", GOVERNOR), governorType) then return end
	for _, suffix in ipairs({ "TAOLI", "KAISHAN", "DONGTIAN", "DAOLV" }) do
		if IsRow(Row("GovernorPromotions", GOV_PROMO .. suffix), promotion) then Set(pid, "NGW_" .. suffix, 1) end
	end
end

local function ClaimSecondRing(pid, cityID, x, y)
	local manager = WorldBuilder and M(WorldBuilder, "CityManager")
	for _, plot in ipairs(PlotsWithin(x, y, 2)) do
		if M(plot, "GetOwner") == -1 then
			local px, py = plot:GetX(), plot:GetY()
			if manager then M(manager, "SetPlotOwner", px, py, pid, cityID) end
			if M(plot, "GetOwner") == -1 then M(plot, "SetOwner", pid, cityID, true) end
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
	end
end

local function EnsureLingyan(pid, city)
	if Get(pid, "LINGYAN") then return end
	city = M(M(Player(pid), "GetCities"), "GetCapitalCity") or city
	if city and GiveBuilding(city, B_LINGYAN) then Set(pid, "LINGYAN", 1) end
end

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
	SyncEra(pid)
	EachUnit(pid, function(unit)
		local unitType = UnitType(unit)
		NoteMelee(pid, unitType)
		CheckHero(pid, unit, unitType)
	end)
	local hanli = EnsureHanli(pid)
	if hanli then SyncHanli(pid, hanli); BackupHanli(pid, hanli) end
	for _, companion in ipairs(COMPANIONS) do EnsureCompanion(pid, companion) end
	RemoveStartWarrior(pid)
	SyncDangzai(pid)
	EnsureLingyan(pid, city)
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
	Notify(pid, "LOC_LUOYUN_JIYUAN_TITLE", "LOC_LUOYUN_JIYUAN_" .. kind, x, y, detail)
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

local function OnCombatOccurred(attacker, attackerUnit, defender, defenderUnit)
	if #LuoyunPlayers() == 0 then return end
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
	local players = LuoyunPlayers()
	if #players == 0 or type(deadOwner) ~= "number" or type(deadID) ~= "number" then return end
	-- 已死单位的坐标不可信，平时记的优先，没有记录才去读它本人
	local dead = unitCache[CacheKey(deadOwner, deadID)] or CacheUnit(deadOwner, deadID)
	if dead.x and dead.x < 0 then dead.x, dead.y = nil, nil end

	if IsLuoyun(killerOwner) and killerOwner ~= deadOwner and type(killerID) == "number" and killerID >= 0 then
		local row = Row("Units", dead.type)
		local gold = math.floor((row and row.Combat or 0) * KILL_GOLD_PERCENT / 100)
		if gold > 0 then M(M(Player(killerOwner), "GetTreasury"), "ChangeGoldBalance", gold) end
		if Get(killerOwner, "HANLI_ID") == killerID then
			local hanli = FindHanli(killerOwner)
			if hanli and ScriptedPromotion(hanli, "XUTIANDING") then Heal(hanli, 50) end
		end
	end

	local hanliDied = IsLuoyun(deadOwner) and (dead.type == U_HANLI or Get(deadOwner, "HANLI_ID") == deadID)
	for _, pid in ipairs(players) do
		if not (hanliDied and pid == deadOwner) then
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
	if #LuoyunPlayers() == 0 then return end
	local unit = GetUnit(pid, unitID)
	unitCache[CacheKey(pid, unitID)] = nil -- 编号可能被重复使用
	local entry = CacheUnit(pid, unitID, unit)
	if not IsLuoyun(pid) or not unit then return end
	CheckHero(pid, unit, entry.type)
	if NoteMelee(pid, entry.type) then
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
	if #LuoyunPlayers() == 0 then return end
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
	if not IsLuoyun(pid) then return end
	if unitID == Get(pid, "HANLI_ID") or unitID == Get(pid, "QUHUN_ID") then SyncDangzai(pid) end
end
local function OnUnitPromoted(pid, unitID)
	if not IsLuoyun(pid) or Get(pid, "HANLI_ID") ~= unitID then return end
	local hanli = FindHanli(pid)
	if hanli then BackupHanli(pid, hanli) end
end

---------------------------------------------------------------- 城市事件
local function OnCityBuilt(pid, cityID, x, y)
	if not IsLuoyun(pid) then return end
	local city = GetCity(pid, cityID)
	SyncPlayer(pid, city)
	MarkContinent(pid, S(Map, "GetPlot", x, y))
	if HasGovernorPower(pid, "TAOLI") then CreateUnit(pid, "UNIT_BUILDER", x, y) end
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
Register(Events, "Events", "GovernorAssigned", OnGovernorAssigned)
Register(Events, "Events", "GovernorEstablished", OnGovernorEstablished)
Register(Events, "Events", "GovernorPromoted", OnGovernorPromoted)
Log("脚本加载完成")
