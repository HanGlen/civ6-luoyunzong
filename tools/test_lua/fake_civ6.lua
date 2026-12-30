-- 假的游戏对象。只能证明脚本逻辑，不能证明真游戏里有这些接口。
local W = { turn = 1, prints = {}, notes = {}, rand = {}, attached = {} }
-- 真游戏里危险、假对象里看不出来的做法记在这里，每个用例结束时必须是空的
W.bad = {}
local adding, walking = 0, 0
local function changing(what)
	if walking > 0 then W.bad[#W.bad + 1] = "边遍历边" .. what end
	if adding > 0 and what == "删" then W.bad[#W.bad + 1] = "在 UnitAddedToMap 里删单位" end
end
local MISSING = {} -- 测试可以让某个接口“不存在”
W.missing = MISSING
function print(msg) W.prints[#W.prints + 1] = tostring(msg) end

local function table_of(typeKey, rows)
	local t = {}
	for i, row in ipairs(rows) do
		row.Index = i - 1; row.Hash = 100000 + i
		t[i - 1] = row
		if row[typeKey] then t[row[typeKey]] = row end
	end
	return setmetatable(t, { __call = function() local i = -1; return function() i = i + 1; return t[i] end end })
end
local function named(key, names) local r = {}; for i, n in ipairs(names) do r[i] = { [key] = n } end; return r end

local units = {
	{ UnitType = "UNIT_SETTLER", Combat = 0 }, { UnitType = "UNIT_BUILDER", Combat = 0, BuildCharges = 3 },
	{ UnitType = "UNIT_MILITARY_ENGINEER", Combat = 0, BuildCharges = 2 },
	{ UnitType = "UNIT_LUOYUN_MUPEILING", Combat = 0, BuildCharges = 4 }, { UnitType = "UNIT_LUOYUN_MUPEILING_LIUSHOU", Combat = 0, BuildCharges = 1 },
	{ UnitType = "UNIT_LUOYUN_XINRUYIN", Combat = 0, BuildCharges = 3 }, { UnitType = "UNIT_LUOYUN_XINRUYIN_LIUSHOU", Combat = 0, BuildCharges = 1 },
	{ UnitType = "UNIT_SPY", Combat = 0, PromotionClass = "PROMOTION_CLASS_SPY" },
	{ UnitType = "UNIT_LUOYUN_HANLI", Combat = 20, PromotionClass = "PROMOTION_CLASS_LUOYUN_HANLI" },
	{ UnitType = "UNIT_LUOYUN_DIERYUANYING", Combat = 20 },
	{ UnitType = "UNIT_LUOYUN_QUHUN", Combat = 20 },
	{ UnitType = "UNIT_LUOYUN_TIHUN", Combat = 10 }, { UnitType = "UNIT_LUOYUN_QIANLANG", Combat = 36 },
	{ UnitType = "UNIT_LUOYUN_LINGZHOU", Combat = 50 },
	{ UnitType = "UNIT_LUOYUN_YUJIAN", Combat = 20, PromotionClass = "PROMOTION_CLASS_MELEE" },
	{ UnitType = "UNIT_WARRIOR", Combat = 20, PromotionClass = "PROMOTION_CLASS_MELEE" },
	{ UnitType = "UNIT_SWORDSMAN", Combat = 35, PromotionClass = "PROMOTION_CLASS_MELEE" },
}
local abilities = {}
for _, n in ipairs({ "LUOYANBU", "YUQI", "FENGLEICHI", "SHENSHI", "WEIYA", "LVLUO", "QUHUN_SHADAN", "QUHUN_DANGZAI" }) do abilities[#abilities + 1] = { UnitAbilityType = "ABILITY_LUOYUN_" .. n, Inactive = true } end
for _, g in ipairs({ { "HANLI_BASE_", 110 }, { "JINGJIE_", 4 }, { "SHILIAN_", 6 } }) do
	for n = 1, g[2] do abilities[#abilities + 1] = { UnitAbilityType = "ABILITY_LUOYUN_" .. g[1] .. n, Inactive = true } end
end
for _, u in ipairs(units) do
	if u.UnitType == "UNIT_LUOYUN_LINGZHOU" then u.FormationClass = "FORMATION_CLASS_NAVAL"
	elseif u.Combat > 0 then u.FormationClass = "FORMATION_CLASS_LAND_COMBAT" end
end
local eras = named("EraType", { "ERA_ANCIENT", "ERA_CLASSICAL", "ERA_MEDIEVAL", "ERA_RENAISSANCE", "ERA_INDUSTRIAL", "ERA_MODERN" })
for i, e in ipairs(eras) do e.ChronologyIndex = i end
GameInfo = {
	Units = table_of("UnitType", units), UnitAbilities = table_of("UnitAbilityType", abilities), Eras = table_of("EraType", eras),
	Buildings = table_of("BuildingType", named("BuildingType", { "BUILDING_LUOYUN_LINGYAN", "BUILDING_SHRINE" })),
	Districts = table_of("DistrictType", { { DistrictType = "DISTRICT_AQUEDUCT", RequiresPopulation = false },
		{ DistrictType = "DISTRICT_CAMPUS", RequiresPopulation = true }, { DistrictType = "DISTRICT_LUOYUN_DONGFU", RequiresPopulation = true } }),
	Improvements = table_of("ImprovementType", named("ImprovementType", { "IMPROVEMENT_FARM", "IMPROVEMENT_BARBARIAN_CAMP", "IMPROVEMENT_GOODY_HUT" })),
	UnitPromotions = table_of("UnitPromotionType", named("UnitPromotionType", { "PROMOTION_BATTLECRY",
		"PROMOTION_LUOYUN_HANLI_CHANGCHUN", "PROMOTION_LUOYUN_HANLI_QINGZHU", "PROMOTION_LUOYUN_HANLI_XUTIANDING", "PROMOTION_SPY_ACE_DRIVER" })),
	UnitPromotionModifiers = table_of("x", {}), UnitCommands = table_of("CommandType", named("CommandType", { "UNITCOMMAND_WAKE", "UNITCOMMAND_DELETE" })),
	Governors = table_of("GovernorType", { { GovernorType = "GOVERNOR_X" }, { GovernorType = "GOVERNOR_LUOYUN_NANGONGWAN", TransitionStrength = 100 } }),
	GovernorPromotions = table_of("GovernorPromotionType", named("GovernorPromotionType", {
		"GOVERNOR_PROMOTION_LUOYUN_NGW_TAOLI", "GOVERNOR_PROMOTION_LUOYUN_NGW_KAISHAN",
		"GOVERNOR_PROMOTION_LUOYUN_NGW_DONGTIAN", "GOVERNOR_PROMOTION_LUOYUN_NGW_DAOLV" })),
	GoodyHuts = table_of("GoodyHutType", named("GoodyHutType", { "GOODYHUT_GOLD", "METEOR_GOODIES" })),
	GoodyHutSubTypes = table_of("SubTypeGoodyHut", {}),
	Modifiers = table_of("ModifierId", named("ModifierId", { "LYZ_JIYUAN_RELIC" })),
	Technologies = table_of("TechnologyType", { { TechnologyType = "TECH_A", Name = "TECH_A_NAME", EraType = "ERA_ANCIENT" },
		{ TechnologyType = "TECH_FAR", Name = "FAR", EraType = "ERA_MODERN" } }),
	Civics = table_of("CivicType", { { CivicType = "CIVIC_A", Name = "CIVIC_A_NAME", EraType = "ERA_ANCIENT" } }),
	Boosts = table_of("x", { { TechnologyType = "TECH_A" }, { CivicType = "CIVIC_A" }, { TechnologyType = "TECH_FAR" } }),
}

GameInfo.UnitPromotions.PROMOTION_SPY_ACE_DRIVER.PromotionClass = "PROMOTION_CLASS_SPY"

-- 对象：方法被列进 MISSING 就当不存在
local function object(methods)
	return setmetatable({}, { __index = function(_, k) if MISSING[k] then return nil end; return methods[k] end })
end
local function event_table()
	return setmetatable({}, { __index = function(t, k)
		local e = { list = {} }; e.Add = function(f) e.list[#e.list + 1] = f end; rawset(t, k, e); return e
	end })
end
local function fire(src, name, ...)
	local isAdd = name == "UnitAddedToMap"
	if isAdd then adding = adding + 1 end
	for _, f in ipairs(src[name].list) do f(...) end
	if isAdd then adding = adding - 1 end
end

-- 地图：30x30 轴向坐标六边形
local SIZE, DIRS, plots = 30, { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, -1 }, { -1, 1 } }, {}
local world = { players = {}, units = {}, cities = {}, districts = {}, nextID = 1 }
W.world = world
local function plot_at(x, y)
	if x < 0 or y < 0 or x >= SIZE or y >= SIZE then return nil end
	local i = y * SIZE + x
	if not plots[i] then
		local d = { owner = -1, continent = -1 }
		plots[i] = object({ GetX = function() return x end, GetY = function() return y end, GetIndex = function() return i end,
			GetDistrictType = function() return d.district or -1 end, GetOwner = function() return d.owner end, SetOwner = function(_, p) d.owner = p end,
			IsWater = function() return d.water == true end, IsImpassable = function() return false end,
			GetContinentType = function() return d.continent end,
			GetUnitCount = function() local n = 0
				for _, u in pairs(world.units) do if u.x == x and u.y == y and not u.gone then n = n + 1 end end; return n end })
		rawset(plots[i], "_d", d)
	end
	return plots[i]
end
W.plot = function(x, y) return plot_at(x, y)._d end
Map = { GetPlot = plot_at, GetPlotIndex = function(x, y) return y * SIZE + x end,
	GetPlotByIndex = function(i) return plot_at(i % SIZE, math.floor(i / SIZE)) end,
	GetAdjacentPlot = function(x, y, d) return plot_at(x + DIRS[d + 1][1], y + DIRS[d + 1][2]) end,
	GetPlotDistance = function(a, b, c, d) local q, r = a - c, b - d
		return (math.abs(q) + math.abs(r) + math.abs(q + r)) / 2 end }

local function props(store) return function(_, k) return store[k] end, function(_, k, v) store[k] = v end end
local function new_unit(pid, t, x, y)
	local id = world.nextID; world.nextID = id + 1
	local u = { id = id, pid = pid, type = t, x = x, y = y, damage = 0, xp = 0, promos = {}, ab = {}, name = "", props = {}, moves = 4,
		charges = GameInfo.Units[t].BuildCharges or 0, action = 0, original = pid, born = "SPY_NAME_" .. id }
	local get, set = props(u.props)
	local exp = object({ GetExperiencePoints = function() return u.xp end, ChangeExperience = function(_, n) u.xp = u.xp + n end,
		HasPromotion = function(_, i) return u.promos[i] == true end, SetPromotion = function(_, i) u.promos[i] = true end,
		GetVeteranName = function() return u.name end, SetVeteranName = function(_, n) u.name = n end })
	local ab = object({ GetAbilityCount = function(_, a) return u.ab[a] or 0 end,
		ChangeAbilityCount = function(_, a, n) u.ab[a] = (u.ab[a] or 0) + n end })
	u.obj = object({ GetID = function() return id end, GetOwner = function() return pid end, GetX = function() return u.x end,
		GetY = function() return u.y end, GetType = function() return GameInfo.Units[t].Index end, GetExperience = function() return exp end,
		GetAbility = function() return ab end, GetProperty = get, SetProperty = set, IsDead = function() return u.dead == true end,
		IsDelayedDeath = function() return u.delayed == true end,
		GetOriginalOwner = function() return u.original end, GetName = function() return u.born end, GetBuildCharges = function() return u.charges end,
		ChangeBuildCharges = function(_, n) u.charges = u.charges + n end, ChangeActionCharges = function(_, n) u.action = u.action + n end,
		ChangeMovesRemaining = function(_, n) u.moves = u.moves + n end, GetDamage = function() return u.damage end, SetDamage = function(_, n) u.damage = n end,
		GetMaxDamage = function() return 100 end, GetMovesRemaining = function() return u.moves end, GetMaxMoves = function() return 4 end })
	world.units[id] = u
	return u
end
local function find_unit(pid, id) local u = world.units[id]; return u and u.pid == pid and not u.gone and u.obj or nil end
UnitManager = { GetUnit = find_unit, InitUnit = function(pid, t, x, y)
	changing("建")
	local u = new_unit(pid, t, x, y); fire(Events, "UnitAddedToMap", pid, u.id); return u.obj end,
	PlaceUnit = function(obj, x, y) local u = world.units[obj:GetID()]; u.x, u.y = x, y end,
	Kill = function(obj) changing("删"); if W.kill_broken then return end; world.units[obj:GetID()].gone = true end }

local function sorted_members(tbl, pid)
	local ids = {}
	for id, o in pairs(tbl) do if o.pid == pid and not o.gone then ids[#ids + 1] = id end end
	table.sort(ids)
	local i = 0
	walking = walking + 1
	return function() i = i + 1; if ids[i] then return ids[i], tbl[ids[i]].obj end; walking = walking - 1 end
end
local function new_city(pid, x, y, original)
	local id = world.nextID; world.nextID = id + 1
	local c = { id = id, pid = pid, x = x, y = y, pop = 1, buildings = {}, original = original or pid }
	c.obj = object({ GetID = function() return id end, GetX = function() return x end, GetY = function() return y end,
		GetOriginalOwner = function() return c.original end, ChangePopulation = function(_, n) c.pop = c.pop + n end,
		GetBuildings = function() return object({ HasBuilding = function(_, b) return c.buildings[b] == true end,
			RemoveBuilding = function(_, b) c.buildings[b] = nil end }) end,
		GetBuildQueue = function() return object({ CreateBuilding = function(_, b) c.buildings[b] = true end,
			CreateIncompleteBuilding = function(_, b) c.buildings[b] = true end, RemoveBuilding = function(_, b) c.buildings[b] = nil end }) end })
	world.cities[id] = c
	for d = 0, 5 do W.plot(x + DIRS[d + 1][1], y + DIRS[d + 1][2]).owner = pid end
	W.plot(x, y).owner = pid
	return c
end
CityManager = { GetDistrictAt = function(x, y) local d = world.districts[x .. "," .. y]
	return d and object({ IsComplete = function() return true end, GetCity = function() return d.city.obj end }) end }

Players, PlayerConfigurations = {}, {}
local function boosts(name, has) local done = {}
	return { data = done, obj = object({ [has] = function() return false end, HasBoostBeenTriggered = function(_, i) return done[i] == true end,
		TriggerBoost = function(_, i) done[i] = true end }) } end
function W.add_player(pid, civ, leader)
	local p = { gold = 0, faith = 0, era = 0, titles = 0, props = {}, alive = true, tech = boosts("t", "HasTech"), civic = boosts("c", "HasCivic"), start = 0 }
	world.players[pid] = p
	local get, set = props(p.props)
	PlayerConfigurations[pid] = object({ GetCivilizationTypeName = function() W.config_reads = (W.config_reads or 0) + 1; return civ end, GetLeaderTypeName = function() return leader end })
	Players[pid] = object({ GetProperty = get, SetProperty = set, IsAlive = function() return p.alive end, IsHuman = function() return true end,
		GetEras = function() return object({ GetEra = function() return p.era end }) end,
		GetTreasury = function() return object({ ChangeGoldBalance = function(_, n) p.gold = p.gold + n end }) end,
		GetReligion = function() return object({ ChangeFaithBalance = function(_, n) p.faith = p.faith + n end }) end,
		GetTechs = function() return p.tech.obj end, GetCulture = function() return p.civic.obj end,
		GetGovernors = function() return object({ ChangeGovernorPoints = function(_, n) p.titles = p.titles + n end }) end,
		GetStartingPlot = function() return plot_at(5, 5) end,
		AttachModifierByID = function(_, id) W.attached[#W.attached + 1] = id end,
		GetUnits = function() return object({ Members = function() return sorted_members(world.units, pid) end,
			Destroy = function(_, obj) changing("删"); world.units[obj:GetID()].gone = true end,
			Create = function(_, i, x, y) new_unit(pid, GameInfo.Units[i].UnitType, x, y) end }) end,
		GetCities = function() return object({ Members = function() return sorted_members(world.cities, pid) end,
			FindID = function(_, id) local c = world.cities[id]; return c and c.pid == pid and c.obj or nil end,
			GetCapitalCity = function() local id = p.capital; return id and world.cities[id].obj or nil end }) end })
	return p
end

Game = { GetCurrentGameTurn = function() return W.turn end,
	GetRandNum = function(n) local v = table.remove(W.rand, 1) or 0; assert(v < n, "随机数超界"); return v end }
Locale = { Lookup = function(k, ...)
	local a = ...
	if select('#', ...) > 0 and a == nil then error("bad argument #2 to 'lLookup'") end -- 真游戏就是这样
	return a ~= nil and (k .. "|" .. tostring(a)) or k end }
NotificationTypes = { USER_DEFINED_1 = 1 }
NotificationManager = { SendNotification = function(pid, _, title, body) W.notes[#W.notes + 1] = { pid = pid, title = title, body = body } end }

-- 测试用的操作
W.unit, W.city = new_unit, new_city
function W.load(path) -- 重新执行脚本 = 读档（事件表和脚本内存全新，玩家属性保留）
	Events, GameEvents, LuaEvents = event_table(), event_table(), event_table()
	local f = assert(loadfile(path)); f()
end
function W.fire(src, name, ...) fire(({ E = Events, G = GameEvents, L = LuaEvents })[src], name, ...) end
function W.turn_start(pid) W.fire("G", "PlayerTurnStarted", pid) end
function W.found(pid, x, y) local c = new_city(pid, x, y); local p = world.players[pid]
	p.capital = p.capital or c.id; W.fire("G", "CityBuilt", pid, c.id, x, y); return c end
function W.move(u, x, y) u.x, u.y = x, y; W.fire("E", "UnitMoved", u.pid, u.id, x, y) end
function W.arrive(pid, t, x, y, change) local u = new_unit(pid, t, x, y)
	for k, v in pairs(change or {}) do u[k] = v end; W.fire("E", "UnitAddedToMap", pid, u.id); return u end
-- 场上有单位走完：脚本在这时处理推迟的事
function W.settle() W.fire("E", "UnitMoveComplete", 1, -1, 0, 0) end
-- 建造一次。次数用完的单位在真游戏里到下回合前还读得到，处于 IsDelayedDeath
function W.build(u, removed_first) local old = u.charges; u.charges = old - 1; local dies = u.charges == 0
	if dies then u.delayed = true end
	if dies and removed_first then u.gone = true; W.fire("E", "UnitRemovedFromMap", u.pid, u.id) end
	W.fire("E", "UnitChargesChanged", u.pid, u.id, u.charges, old)
	if dies and not removed_first then W.fire("E", "UnitRemovedFromMap", u.pid, u.id); u.gone = true end end
function W.delete(u, late) local c = GameInfo.UnitCommands.UNITCOMMAND_DELETE.Hash
	if not late then W.fire("E", "UnitCommandStarted", u.pid, u.id, c, 0) end
	u.gone = true; W.fire("E", "UnitRemovedFromMap", u.pid, u.id)
	if late then W.fire("E", "UnitCommandStarted", u.pid, u.id, c, 0) end end
-- how：added 只有新单位事件；captured 只有被俘事件；silent 什么事件都没有
function W.capture(u, by, how) u.gone = true; local c = new_unit(by, u.type, u.x, u.y); c.original = u.pid
	if how ~= "silent" then W.fire("E", "UnitRemovedFromMap", u.pid, u.id) end
	if how == "added" then W.fire("E", "UnitAddedToMap", by, c.id) end
	if how == "captured" then W.fire("E", "UnitCaptured", by, c.id, u.pid, by) end
	return c end
function W.spy_gone(u, by, removed_late) if not removed_late then u.gone = true; W.fire("E", "UnitRemovedFromMap", u.pid, u.id) end
	W.fire("E", "SpyRemoved", u.pid, by)
	if removed_late then u.gone = true; W.fire("E", "UnitRemovedFromMap", u.pid, u.id) end end
function W.kill(dead, killer) W.fire("G", "OnCombatOccurred", killer.pid, killer.id, dead.pid, dead.id, -1, -1)
	dead.dead = true; dead.gone = true
	W.fire("E", "UnitKilledInCombat", dead.pid, dead.id, killer.pid, killer.id) end
function W.district(city, t, x, y) world.districts[x .. "," .. y] = { city = city }; W.plot(x, y).district = GameInfo.Districts[t].Index
	W.fire("G", "OnDistrictConstructed", city.pid, GameInfo.Districts[t].Index, x, y) end
function W.set_era(pid, era) world.players[pid].era = era; W.fire("E", "PlayerEraChanged", pid, era) end
function W.all(pid, t) local r = {}; for _, u in pairs(world.units) do if u.pid == pid and u.type == t and not u.gone then r[#r + 1] = u end end; return r end
function W.count_notes(body) local n = 0; for _, m in ipairs(W.notes) do if m.body == body or m.body:sub(1, #body + 1) == body .. "|" then n = n + 1 end end; return n end
return W
