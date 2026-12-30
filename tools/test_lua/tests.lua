-- 每个用例都在全新的 Lua 环境里跑（见 run.py）
local W, SCRIPT = ...
local A = "ABILITY_LUOYUN_"
local HAN, SEC, QU = "UNIT_LUOYUN_HANLI", "UNIT_LUOYUN_DIERYUANYING", "UNIT_LUOYUN_QUHUN"
local DANG, SHADAN = A .. "QUHUN_DANGZAI", A .. "QUHUN_SHADAN"
-- 分级能力现在开的是第几级；同时开了两级算错
local function lv(u, group)
	local on
	for n = 1, 110 do
		if (u.ab[A .. group .. "_" .. n] or 0) ~= 0 then assert(not on, group .. " 同时开了两级"); on = n end
	end
	return on or 0
end
local function eq(got, want, what) if got ~= want then error((what or "") .. " 期望 " .. tostring(want) .. " 实际 " .. tostring(got), 2) end end
local function start(opts)
	opts = opts or {}
	W.p = W.add_player(0, "CIVILIZATION_LUOYUN", "LEADER_HANLI"); W.q = W.add_player(1, "CIVILIZATION_ROME", "LEADER_TRAJAN"); W.add_player(63, "CIVILIZATION_BARBARIAN", "LEADER_BARBARIAN")
	W.p.era = opts.era or 0
	W.settler = W.unit(0, "UNIT_SETTLER", 5, 5); W.unit(1, "UNIT_SETTLER", 20, 20)
	for _, m in ipairs(opts.missing or {}) do W.missing[m] = true end
	W.load(SCRIPT)
	if not opts.late then W.fire("L", "NewGameInitialized") end
	W.fire("E", "LoadScreenClose"); W.turn_start(0); W.turn_start(1)
end
local function han() local l = W.all(0, HAN); eq(#l, 1, "韩立数量"); return l[1] end
local function quhun() local l = W.all(0, QU); eq(#l, 1, "曲魂数量"); return l[1] end
local function city(x, y) W.settler.gone = true; return W.found(0, x or 5, y or 5) end
local function enemy(x, y, t) local u = W.unit(1, t or "UNIT_WARRIOR", x, y); W.fire("E", "UnitAddedToMap", 1, u.id); return u end
local function governor(promo, established)
	local g = GameInfo.Governors.GOVERNOR_LUOYUN_NANGONGWAN.Index
	W.fire("E", "GovernorAssigned", 0, W.cap.id, 0, g)
	W.fire("E", "GovernorPromoted", 0, g, GameInfo.GovernorPromotions["GOVERNOR_PROMOTION_LUOYUN_NGW_" .. promo].Index)
	if established then W.fire("E", "GovernorEstablished", 0, W.cap.id, 0, g) end
end
local function no_errors() for _, p in ipairs(W.prints) do if p:find("出错") or p:find("失败") then error(p, 2) end end end

-- 新单位出现后，等有单位走完再看结果
local function arrive(...) local u = W.arrive(...); W.settle(); return u end

local T = {}
function T.start_spawns_once_and_survives_reload()
	start(); local h = han()
	eq(Map.GetPlotDistance(h.x, h.y, 5, 5), 1, "在开拓者旁"); eq(h.ab[A .. "LUOYANBU"], 1)
	W.turn_start(0); W.load(SCRIPT); W.fire("E", "LoadScreenClose"); W.turn_start(0)
	eq(han().id, h.id, "读档后同一个"); eq(h.ab[A .. "LUOYANBU"], 1, "能力不叠加"); no_errors()
end
function T.late_era_start()
	start({ era = 4, late = true }); local h = han()
	eq(lv(h, "JINGJIE"), 4); eq(h.ab[A .. "WEIYA"], 1); eq(#W.all(0, SEC), 1); eq(W.count_notes("LOC_LUOYUN_BREAKTHROUGH_4"), 0)
end
function T.adopts_hanli_given_by_data()
	W.unit(0, HAN, 6, 5); start(); han()
end
function T.capital_gets_lingyan_only_once()
	start(); local c = city(); eq(c.buildings[0], true); local d = W.found(0, 12, 5); eq(d.buildings[0], nil)
end
function T.first_specialty_district_population_once()
	start(); local c = city()
	W.district(c, "DISTRICT_AQUEDUCT", 5, 6); eq(c.pop, 1, "水渠不算")
	W.district(c, "DISTRICT_CAMPUS", 6, 5); eq(c.pop, 2)
	W.district(c, "DISTRICT_LUOYUN_DONGFU", 4, 5); eq(c.pop, 2)
	W.load(SCRIPT)
	W.fire("E", "DistrictBuildProgressChanged", 0, 1, c.id, 6, 5, 1, 0, 0, 100, 0, 0); eq(c.pop, 2, "读档重报不重复")
	local taken = W.city(0, 15, 5, 1); W.district(taken, "DISTRICT_CAMPUS", 16, 5); eq(taken.pop, 1, "占领城不算")
end
function T.jiyuan_five_rewards_and_dedupe()
	start({}); local camp, hut = GameInfo.Improvements.IMPROVEMENT_BARBARIAN_CAMP.Index, GameInfo.Improvements.IMPROVEMENT_GOODY_HUT.Index
	local u = W.unit(0, "UNIT_WARRIOR", 8, 8)
	local function go(roll, x, imp) W.rand = { roll }; W.fire("E", "ImprovementActivated", x, 8, 0, u.id, imp or camp, -1, 0) end
	go(0, 1); eq(W.p.tech.data[0], true, "尤里卡"); eq(W.p.tech.data[1], nil, "太远的科技不给"); eq(W.count_notes("LOC_LUOYUN_JIYUAN_EUREKA"), 1)
	go(25, 2); eq(W.p.civic.data[0], true, "鼓舞"); eq(W.count_notes("LOC_LUOYUN_JIYUAN_INSPIRATION"), 1)
	go(50, 3); eq(W.p.gold, 40); eq(W.count_notes("LOC_LUOYUN_JIYUAN_GOLD"), 1)
	go(75, 4); eq(W.p.faith, 25); eq(W.count_notes("LOC_LUOYUN_JIYUAN_FAITH"), 1)
	go(95, 5); eq(W.attached[1], "LYZ_JIYUAN_RELIC"); eq(W.count_notes("LOC_LUOYUN_JIYUAN_RELIC"), 1)
	go(0, 6); eq(W.p.gold, 80, "没有可激发的科技时改给金币")
	go(50, 8, hut); W.fire("E", "GoodyHutReward", 0, u.id, 0, 0); eq(W.p.gold, 120, "同一村庄只给一次")
	W.turn = 2; W.fire("E", "GoodyHutReward", 0, u.id, 1, 0); eq(W.p.gold, 120, "陨石不算")
	go(50, 9, GameInfo.Improvements.IMPROVEMENT_FARM.Index); eq(W.p.gold, 120)
	W.p.era = 3; go(50, 10); eq(W.p.gold, 250, "数额随时代涨"); no_errors()
end
function T.kill_gold()
	start(); local me = W.unit(0, "UNIT_WARRIOR", 9, 9); W.kill(enemy(9, 10), me); eq(W.p.gold, 6)
	W.kill(enemy(9, 10, "UNIT_SWORDSMAN"), me); eq(W.p.gold, 16)
	W.kill(enemy(9, 10), { pid = 0, id = -1 }); eq(W.p.gold, 16, "城市击杀不算"); eq(W.q.gold, 0)
end
function T.five_eras()
	start(); local h = han()
	local want = { [0] = { 1, 0, 0, 0, 0 }, { 1, 1, 0, 0, 0 }, { 1, 1, 1, 0, 0 }, { 1, 1, 1, 1, 1 }, { 1, 1, 1, 1, 1 } }
	for era = 0, 4 do
		W.set_era(0, era); W.turn_start(0)
		for i, n in ipairs({ "LUOYANBU", "YUQI", "FENGLEICHI", "SHENSHI", "WEIYA" }) do eq(h.ab[A .. n] or 0, want[era][i], n .. era) end
		eq(lv(h, "JINGJIE"), era, "境界层")
		if era > 0 then eq(W.count_notes("LOC_LUOYUN_BREAKTHROUGH_" .. era), 1) end
	end
	W.set_era(0, 5); eq(lv(h, "JINGJIE"), 4); no_errors()
end
function T.base_strength_follows_melee()
	start(); local h = han(); eq(lv(h, "HANLI_BASE"), 0)
	local s = W.unit(0, "UNIT_SWORDSMAN", 9, 9); W.fire("E", "UnitAddedToMap", 0, s.id)
	eq(lv(h, "HANLI_BASE"), 15)
	s.gone = true; W.turn_start(0); eq(lv(h, "HANLI_BASE"), 15, "死了也算造过")
end
function T.hanli_escape_keeps_progress()
	for _, case in ipairs({ { 1, 99, 1 }, { 2, 50, 2 } }) do
		local era, damage, note = case[1], case[2], case[3]
		if era == 1 then start(); W.cap = city() end
		W.set_era(0, era)
		local h = han(); h.x, h.y = 10, 10; h.xp = 40
		h.promos[GameInfo.UnitPromotions.PROMOTION_LUOYUN_HANLI_QINGZHU.Index] = true
		W.fire("E", "UnitMoved", 0, h.id, 10, 10)
		if era == 1 then W.kill(enemy(10, 11), h); eq(lv(h, "SHILIAN"), 1) end
		h.dead = false; W.kill(h, enemy(10, 11))
		local n = han(); eq(n.id ~= h.id, true); eq(n.damage, damage, "血量")
		eq(Map.GetPlotDistance(n.x, n.y, 5, 5) <= 1, true, "回首都")
		eq(n.promos[GameInfo.UnitPromotions.PROMOTION_LUOYUN_HANLI_QINGZHU.Index], true, "晋升"); eq(n.xp, 40, "经验")
		eq(lv(n, "SHILIAN"), 1, "试炼层"); eq(lv(n, "JINGJIE"), era); eq(W.count_notes("LOC_LUOYUN_HANLI_ESCAPE_" .. note), 1)
		W.turn_start(0); eq(han().damage, damage, "不重复生成")
	end
	no_errors()
end
function T.hanli_escape_without_city_waits()
	start(); local h = han(); W.kill(h, enemy(6, 6)); eq(#W.all(0, HAN), 0); W.turn_start(0); eq(#W.all(0, HAN), 0)
	W.load(SCRIPT); W.fire("E", "LoadScreenClose"); city(); eq(han().damage, 99)
end
function T.hanli_escape_nearest_city_when_no_capital()
	start(); W.cap = city(); W.found(0, 20, 5); local h = han(); h.x, h.y = 19, 8; W.fire("E", "UnitMoved", 0, h.id, 19, 8)
	W.p.capital = nil; W.kill(h, enemy(19, 9)); eq(han().x >= 19, true, "最近的城")
end
function T.hanli_vanishing_outside_combat_returns()
	start(); W.cap = city(); han().gone = true; W.turn_start(0); eq(han().damage, 99)
end
function T.trial_cap_and_range()
	start(); local h, me = han(), W.unit(0, "UNIT_WARRIOR", 1, 1)
	W.kill(enemy(h.x + 2, h.y), me); eq(lv(h, "SHILIAN"), 0, "两格外不算")
	for _ = 1, 9 do W.kill(enemy(h.x + 1, h.y), me) end; eq(lv(h, "SHILIAN"), 6); W.turn_start(0); eq(lv(h, "SHILIAN"), 6)
end
function T.scripted_promotions_only_when_data_absent()
	start(); local h = han(); h.promos[GameInfo.UnitPromotions.PROMOTION_LUOYUN_HANLI_XUTIANDING.Index] = true
	h.promos[GameInfo.UnitPromotions.PROMOTION_LUOYUN_HANLI_CHANGCHUN.Index] = true
	h.damage = 70; W.kill(enemy(h.x + 1, h.y), h); eq(h.damage, 20)
	h.moves = 0; W.fire("E", "PlayerTurnDeactivated", 0); eq(h.damage, 10)
	local rows = { { UnitPromotionType = "PROMOTION_LUOYUN_HANLI_XUTIANDING" }, { UnitPromotionType = "PROMOTION_LUOYUN_HANLI_CHANGCHUN" } }
	GameInfo.UnitPromotionModifiers = setmetatable({}, { __call = function() local i = 0; return function() i = i + 1; return rows[i] end end })
	h.damage = 70; W.kill(enemy(h.x + 1, h.y), h); W.fire("E", "PlayerTurnDeactivated", 0); eq(h.damage, 70, "数据有效果就不重复")
end
function T.first_units_are_named()
	start()
	for _, c in ipairs({ { "TIHUN" }, { "QIANLANG", true } }) do
		local a, b = W.unit(0, "UNIT_LUOYUN_" .. c[1], 9, 9), W.unit(0, "UNIT_LUOYUN_" .. c[1], 9, 12)
		W.fire("E", "UnitAddedToMap", 0, a.id); W.fire("E", "UnitAddedToMap", 0, b.id)
		eq(a.name, "LOC_UNIT_LUOYUN_" .. c[1] .. "_HERO_NAME"); eq(b.name, "")
		if c[2] then eq(a.ab[A .. "LVLUO"], 1); eq(b.ab[A .. "LVLUO"], nil) end
		a.gone = true; local d = W.unit(0, "UNIT_LUOYUN_" .. c[1], 9, 9); W.fire("E", "UnitAddedToMap", 0, d.id); eq(d.name, "", "死后不顶替")
	end
end
function T.governor_powers()
	start(); W.cap = city(); W.p.props.LYZ_MUPEILING_SPAWNED = 1; W.p.props.LYZ_MUPEILING_GONE = 1
	local g = { "TAOLI", "KAISHAN", "DONGTIAN", "DAOLV" }
	for _, n in ipairs(g) do governor(n, false) end
	eq(#W.all(0, "UNIT_BUILDER"), 1, "当场的一份"); eq(W.p.titles, 1)
	local c = W.found(0, 12, 5); eq(#W.all(0, "UNIT_BUILDER"), 1, "未就职，新城没有"); eq(W.plot(14, 5).owner, -1)
	W.district(c, "DISTRICT_LUOYUN_DONGFU", 12, 6); eq(c.buildings[1], nil); W.set_era(0, 1); eq(W.p.titles, 1)
	governor("TAOLI", true)
	local d = W.found(0, 12, 15); eq(#W.all(0, "UNIT_BUILDER"), 2); eq(W.plot(14, 15).owner, 0); eq(W.plot(15, 15).owner, -1)
	W.district(d, "DISTRICT_LUOYUN_DONGFU", 12, 16); eq(d.buildings[1], true)
	W.set_era(0, 2); W.turn_start(0); eq(W.p.titles, 2); no_errors()
end
function T.governor_promotions_work_at_once()
	start(); W.cap = city(); local b = W.found(0, 12, 15); W.p.props.LYZ_MUPEILING_SPAWNED = 1; W.p.props.LYZ_MUPEILING_GONE = 1
	governor("TAOLI", false); eq(#W.all(0, "UNIT_BUILDER"), 2, "每城一个，不等就职"); governor("TAOLI", false); eq(#W.all(0, "UNIT_BUILDER"), 2, "不重复给")
	W.plot(14, 15).owner = 1; governor("KAISHAN", false)
	eq(W.plot(10, 15).owner, 0, "外扩一圈"); eq(W.plot(9, 15).owner, -1, "只扩一圈"); eq(W.plot(14, 15).owner, 1, "不抢别人的地")
	W.district(b, "DISTRICT_LUOYUN_DONGFU", 12, 16); eq(b.buildings[1], nil)
	governor("DONGTIAN", false); eq(b.buildings[1], true, "已有洞府补神社"); eq(W.cap.buildings[1], nil, "没洞府的城不给")
	governor("DAOLV", false); eq(W.p.titles, 1); governor("DAOLV", false); eq(W.p.titles, 1); no_errors()
end
function T.governor_time_fallback_and_reassign()
	start(); W.cap = city(); W.p.props.LYZ_MUPEILING_SPAWNED = 1; W.p.props.LYZ_MUPEILING_GONE = 1; governor("TAOLI", false); W.turn = 5; W.found(0, 12, 5); eq(#W.all(0, "UNIT_BUILDER"), 1)
	W.turn = 6; local c = W.found(0, 12, 15); eq(#W.all(0, "UNIT_BUILDER"), 2, "满 5 回合视为就职")
	W.fire("E", "GovernorAssigned", 0, c.id, 0, 1); W.found(0, 20, 8); eq(#W.all(0, "UNIT_BUILDER"), 2, "换城重新计时")
end
function T.second_yuanying_lifecycle()
	start(); W.cap = city(); W.set_era(0, 3); eq(#W.all(0, SEC), 0)
	W.set_era(0, 4); W.turn_start(0); local s = W.all(0, SEC); eq(#s, 1); s = s[1]
	eq(Map.GetPlotDistance(s.x, s.y, han().x, han().y), 1, "在韩立旁"); eq(lv(s, "HANLI_BASE"), 0); eq(lv(s, "JINGJIE"), 0)
	local m = W.unit(0, "UNIT_SWORDSMAN", 9, 9); W.fire("E", "UnitAddedToMap", 0, m.id); eq(lv(s, "HANLI_BASE"), 15)
	W.load(SCRIPT); W.fire("E", "LoadScreenClose"); W.turn_start(0); eq(#W.all(0, SEC), 1, "读档")
	W.turn = 100; W.kill(s, enemy(s.x + 1, s.y)); eq(#W.all(0, SEC), 0)
	W.load(SCRIPT); W.turn = 109; W.fire("E", "LoadScreenClose"); W.turn_start(0); eq(#W.all(0, SEC), 0, "第 9 回合")
	local cap = W.p.capital; W.p.capital = nil; W.turn = 110; W.turn_start(0); eq(#W.all(0, SEC), 0, "没有首都就顺延"); W.p.capital = cap
	W.turn_start(0); s = W.all(0, SEC); eq(#s, 1, "第 10 回合"); eq(s[1].damage, 0); eq(lv(s[1], "HANLI_BASE"), 15)
	eq(W.count_notes("LOC_LUOYUN_DIERYUANYING_REFORM"), 1); W.turn_start(0); eq(#W.all(0, SEC), 1); no_errors()
end
function T.second_yuanying_at_capital_when_hanli_absent()
	start(); W.cap = city(); han().gone = true
	GameInfo.Units[HAN] = nil -- 让韩立这时造不出来
	W.set_era(0, 4); eq(#W.all(0, HAN), 0); local s = W.all(0, SEC); eq(#s, 1)
	eq(Map.GetPlotDistance(s[1].x, s[1].y, 5, 5) <= 1, true, "放首都")
end
function T.new_continent_faith()
	start(); local s = W.unit(0, "UNIT_LUOYUN_LINGZHOU", 15, 15); W.plot(17, 15).continent = 7; W.plot(16, 15).continent = 7
	W.fire("E", "UnitMoved", 0, s.id, 15, 15); eq(W.p.faith, 50); W.fire("E", "UnitMoved", 0, s.id, 15, 15); eq(W.p.faith, 50)
	W.plot(3, 3).continent = 8; local w = W.unit(0, "UNIT_WARRIOR", 3, 3); W.fire("E", "UnitMoved", 0, w.id, 3, 3); W.fire("E", "UnitMoved", 0, s.id, 3, 4); eq(W.p.faith, 50, "陆军先发现的不算")
end
function T.other_civ_untouched()
	start(); local n = #W.notes; W.q.capital = nil; W.set_era(1, 4); local c = W.found(1, 20, 20); W.district(c, "DISTRICT_CAMPUS", 21, 20)
	local u = W.unit(1, "UNIT_WARRIOR", 22, 20); local t = W.unit(1, "UNIT_LUOYUN_TIHUN", 23, 20); W.fire("E", "UnitAddedToMap", 1, t.id)
	W.fire("E", "ImprovementActivated", 22, 20, 1, u.id, 1, -1, 0); W.fire("E", "GoodyHutReward", 1, u.id, 0, 0)
	local b = W.arrive(1, "UNIT_BUILDER", 22, 22); W.arrive(1, "UNIT_MILITARY_ENGINEER", 22, 23); local spy = W.arrive(1, "UNIT_SPY", 20, 20)
	W.build(b); W.spy_gone(spy, 0); eq(#W.all(1, "UNIT_SPY"), 0); eq(#W.all(1, "UNIT_MILITARY_ENGINEER"), 1); b.gone = true
	W.kill(W.unit(63, "UNIT_WARRIOR", 22, 21), u); W.fire("E", "GovernorAssigned", 1, c.id, 1, 1); W.turn = 50; W.turn_start(1); W.found(1, 25, 25)
	eq(c.pop, 1); eq(next(c.buildings), nil); eq(W.q.gold, 0); eq(W.q.faith, 0); eq(W.q.titles, 0); eq(t.name, ""); eq(next(W.q.props), nil, "没写属性")
	eq(#W.all(1, HAN), 0); eq(#W.all(1, SEC), 0); eq(#W.all(1, QU), 0); eq(u.gone, nil, "别人的勇士还在"); eq(#W.all(1, "UNIT_BUILDER"), 0); eq(#W.notes, n)
end
function T.missing_apis_do_not_break_the_rest()
	start({ missing = { "GetAbilityCount", "GetVeteranName", "IsDead", "IsDelayedDeath", "GetEras", "CreateBuilding" } })
	local c = city(); eq(c.buildings[0], true, "改用备用建造接口"); local h = han(); W.turn_start(0); eq(h.ab[A .. "LUOYANBU"], 1, "能力不叠加")
	NotificationManager = nil; Locale = nil; local me = W.unit(0, "UNIT_WARRIOR", 9, 9); W.kill(enemy(9, 10), me); eq(W.p.gold, 6)
	W.kill(h, enemy(h.x + 1, h.y)); eq(han().damage, 99)
end
function T.no_units_iteration_never_floods()
	-- 最坏情况：InitUnit 不返回对象
	local real = UnitManager.InitUnit; UnitManager.InitUnit = function(...) real(...) end
	start(); for _ = 1, 5 do W.turn_start(0) end; han()
end
function T.start_units_are_all_kept()
	local mine = { W.unit(0, "UNIT_LUOYUN_YUJIAN", 5, 6), W.unit(0, "UNIT_LUOYUN_YUJIAN", 5, 7), W.unit(0, "UNIT_WARRIOR", 5, 8) }
	start(); mine[#mine + 1] = W.settler
	W.turn_start(0); W.load(SCRIPT); W.fire("E", "LoadScreenClose"); W.turn_start(0); W.turn = 2; W.turn_start(0)
	for _, u in ipairs(mine) do eq(u.gone, nil, u.type .. " 还在") end
	local n = 0; for _, u in pairs(W.world.units) do if u.pid == 0 and not u.gone then n = n + 1 end end; eq(n, #mine + 2, "只多了韩立和曲魂")
	local q, h = quhun(), han(); eq(Map.GetPlotDistance(q.x, q.y, h.x, h.y), 1, "曲魂在韩立旁"); no_errors()
end
function T.late_start_quhun_has_shadan() start({ era = 3 }); eq(quhun().ab[SHADAN], 1) end
function T.companion_deaths_give_no_trial()
	start({ era = 4 }); W.cap = city(); local h, q, s = han(), quhun(), W.all(0, SEC)[1]; local function trial() return lv(h, "SHILIAN") end
	W.move(q, h.x + 1, h.y); W.move(s, h.x, h.y + 1)
	W.kill(q, enemy(15, 15)); eq(trial(), 0, "曲魂"); W.kill(s, enemy(15, 15)); eq(trial(), 0, "第二元婴"); eq(#W.all(0, QU) + #W.all(0, SEC), 0)
	W.kill(W.unit(0, "UNIT_WARRIOR", h.x + 1, h.y), enemy(15, 15)); eq(trial(), 1, "普通友军仍算"); W.kill(enemy(h.x + 1, h.y), h); eq(trial(), 2, "敌人仍算")
end
function T.quhun_strength_shadan_and_reform()
	start(); W.cap = city(); local q = quhun(); eq(lv(q, "HANLI_BASE"), 0); eq(lv(q, "JINGJIE"), 0)
	local m = W.unit(0, "UNIT_SWORDSMAN", 9, 9); W.fire("E", "UnitAddedToMap", 0, m.id); eq(lv(q, "HANLI_BASE"), 15)
	W.set_era(0, 1); eq(q.ab[SHADAN] or 0, 0); W.set_era(0, 2); eq(q.ab[SHADAN], 1); W.turn_start(0); eq(q.ab[SHADAN], 1, "不叠加")
	W.turn = 100; W.kill(q, enemy(q.x + 1, q.y)); W.turn_start(0); eq(#W.all(0, QU), 0)
	W.load(SCRIPT); W.turn = 109; W.fire("E", "LoadScreenClose"); W.turn_start(0); eq(#W.all(0, QU), 0, "第 9 回合")
	W.turn = 110; W.turn_start(0); q = quhun(); eq(q.damage, 0); eq(q.ab[SHADAN], 1, "煞丹补回"); eq(lv(q, "HANLI_BASE"), 15)
	eq(Map.GetPlotDistance(q.x, q.y, 5, 5) <= 2, true, "在首都"); eq(W.count_notes("LOC_LUOYUN_QUHUN_REFORM"), 1); eq(W.count_notes("LOC_LUOYUN_DIERYUANYING_REFORM"), 0)
	W.turn = 200; W.kill(q, enemy(q.x + 1, q.y)); W.turn = 209; W.turn_start(0); eq(#W.all(0, QU), 0, "第二次也等满"); W.turn = 210; W.turn_start(0); quhun(); no_errors()
end
function T.dangzai_follows_adjacency()
	start(); W.cap = city(); local h, q = han(), quhun(); local function on() return han().ab[DANG] or 0 end
	eq(on(), 1, "开局相邻"); W.turn_start(0); eq(on(), 1, "不叠加")
	W.move(q, 15, 15); eq(on(), 0, "曲魂走开"); W.move(h, 15, 16); eq(on(), 1, "韩立走近"); W.move(h, 15, 17); eq(on(), 0, "两格外")
	h.x, h.y = 15, 16; W.fire("E", "UnitTeleported", 0, h.id, 15, 16); eq(on(), 1, "瞬移")
	W.kill(h, enemy(16, 16)); eq(on(), 0, "韩立遁走后离开曲魂"); h = han(); W.move(q, h.x + 1, h.y); eq(on(), 1)
	W.turn = 50; W.kill(q, enemy(h.x + 2, h.y)); eq(on(), 0, "曲魂阵亡"); eq(lv(h, "SHILIAN"), 0)
	W.turn = 60; W.turn_start(0); q = quhun(); eq(on(), Map.GetPlotDistance(h.x, h.y, q.x, q.y) == 1 and 1 or 0, "重生当回合"); W.move(q, h.x + 1, h.y); eq(on(), 1, "重生后"); no_errors()
end
function T.dangzai_yields_to_data()
	GameInfo.UnitAbilities[DANG].Inactive = false; start(); eq(han().ab[DANG], nil, "数据常开带条件时不插手")
	GameInfo.UnitAbilities[DANG] = nil; W.turn_start(0); W.move(quhun(), 15, 15); eq(han().ab[DANG], nil, "数据没有这个能力也不报错"); no_errors()
end
function T.strength_follows_any_land_unit()
	start(); local h, q = han(), quhun()
	local boat = W.unit(0, "UNIT_LUOYUN_LINGZHOU", 9, 8); W.fire("E", "UnitAddedToMap", 0, boat.id); eq(lv(h, "HANLI_BASE"), 0, "船不算")
	local r = W.unit(0, "UNIT_LUOYUN_QIANLANG", 9, 9); W.fire("E", "UnitAddedToMap", 0, r.id)
	eq(lv(h, "HANLI_BASE"), 16, "骑兵也算"); eq(lv(q, "HANLI_BASE"), 16)
	local s = W.unit(0, "UNIT_SWORDSMAN", 9, 10); W.fire("E", "UnitAddedToMap", 0, s.id); eq(lv(h, "HANLI_BASE"), 16, "弱的不会拉低"); no_errors()
end
function T.quhun_copies_hanli_promotions()
	start(); W.cap = city(); local h, q = han(), quhun(); local P1, P2 = "PROMOTION_LUOYUN_HANLI_CHANGCHUN", "PROMOTION_LUOYUN_HANLI_QINGZHU"
	local function idx(n) return GameInfo.UnitPromotions[n].Index end
	h.promos[idx(P1)] = true; W.fire("E", "UnitPromoted", 0, h.id); eq(q.promos[idx(P1)], true, "当场同步"); eq(q.promos[idx(P2)], nil)
	h.promos[idx(P2)] = true; W.turn_start(0); eq(q.promos[idx(P2)], true, "回合开始也会补")
	W.turn = 100; W.kill(q, enemy(q.x + 1, q.y)); W.turn = 110; W.turn_start(0); q = quhun()
	eq(q.promos[idx(P1)] and q.promos[idx(P2)], true, "重炼后还在"); no_errors()
end
---------------------------------------------------------------- 同门故交
local MU, MUS, XIN, XINS = "UNIT_LUOYUN_MUPEILING", "UNIT_LUOYUN_MUPEILING_LIUSHOU", "UNIT_LUOYUN_XINRUYIN", "UNIT_LUOYUN_XINRUYIN_LIUSHOU"
local function one(t) local l = W.all(0, t); eq(#l, 1, t); return l[1] end
local function next_turn() W.turn = W.turn + 1; W.turn_start(0) end
function T.first_builder_and_engineer_are_swapped_once()
	for _, c in ipairs({ { "UNIT_BUILDER", MU, 3 }, { "UNIT_MILITARY_ENGINEER", XIN, 2 } }) do
		if c[2] == MU then start(); W.cap = city() end
		local b = arrive(0, c[1], 9, 9, { charges = c[3] + 2, moves = 1 }); eq(b.gone, true)
		local m = one(c[2]); eq(m.x, 9); eq(m.y, 9); eq(m.moves, 1, "剩余移动力"); eq(m.charges, c[3] + 3, "政策多给的 2 次还在，再加自己的 1 次"); eq(m.action, 0)
		arrive(0, c[1], 9, 10); W.load(SCRIPT); W.fire("E", "LoadScreenClose"); next_turn(); arrive(0, c[1], 9, 11)
		eq(one(c[2]).id, m.id, "读档不重复"); eq(#W.all(0, c[1]), 2, "第二个起是普通的")
	end
	no_errors()
end
function T.taoli_builder_can_be_the_first()
	start(); W.cap = city(); W.found(0, 12, 15); governor("TAOLI", true); W.settle(); local m = one(MU); eq(m.charges, 4); eq(#W.all(0, "UNIT_BUILDER"), 1, "两座城：一个是慕沛灵，一个是普通建造者")
	W.found(0, 20, 8); one(MU); eq(#W.all(0, "UNIT_BUILDER"), 2, "新城再送一个")
end
function T.swap_works_when_unit_event_is_missed()
	start(); W.cap = city(); W.unit(0, "UNIT_BUILDER", 9, 9); next_turn(); one(MU); eq(#W.all(0, "UNIT_BUILDER"), 0)
end
function T.no_swap_without_data()
	GameInfo.Units[MU] = nil; start(); W.cap = city(); arrive(0, "UNIT_BUILDER", 9, 9); eq(#W.all(0, "UNIT_BUILDER"), 1); no_errors()
end
function T.charges_api_missing_keeps_unit_and_action_charges()
	W.missing.ChangeBuildCharges = true; start(); W.cap = city(); arrive(0, "UNIT_BUILDER", 9, 9, { charges = 5 }); local m = one(MU); eq(m.charges, 4); eq(m.action, 0, "没用的改动要撤回")
end
function T.used_up_friend_stays_in_place()
	for _, late in ipairs({ false, true }) do
		for i, c in ipairs({ { "UNIT_BUILDER", MU, MUS, 4 }, { "UNIT_MILITARY_ENGINEER", XIN, XINS, 3 } }) do
			if i == 1 then for id in pairs(W.world.units) do W.world.units[id].gone = true end; W.settler = nil; start(); W.cap = city() end
			arrive(0, c[1], 9, 9); local m = one(c[2]); W.move(m, 15, 9 + i)
			for _ = 1, c[4] - 1 do W.build(m, late) end; eq(#W.all(0, c[3]), 0); W.build(m, late)
			local s = one(c[3]); eq(s.x, 15); eq(s.y, 9 + i, "原地"); eq(#W.all(0, c[2]), 0)
			W.load(SCRIPT); W.fire("E", "LoadScreenClose"); next_turn(); eq(one(c[3]).id, s.id, "只有一个")
		end
	end
	no_errors()
end
function T.mupeiling_rests_then_recharges()
	start(); W.cap = city(); arrive(0, "UNIT_BUILDER", 9, 9); local m = one(MU); W.move(m, 15, 9); for _ = 1, 4 do W.build(m) end
	W.turn = W.turn + 14; W.turn_start(0); one(MUS); eq(#W.all(0, MU), 0, "还没休整完")
	next_turn(); m = one(MU); eq(m.charges, 4, "次数回满"); eq(m.x, 15); eq(#W.all(0, MUS), 0); eq(W.count_notes("LOC_LUOYUN_MUPEILING_RESTED"), 1)
	for _ = 1, 4 do W.build(m) end; W.build(one(MUS)); next_turn(); eq(#W.all(0, MU) + #W.all(0, MUS), 0, "留守的 1 次被拿去砍树：不立刻回来")
	W.turn = W.turn + 14; W.turn_start(0); m = one(MU); eq(m.charges, 4); next_turn(); one(MU); eq(#W.all(0, MUS), 0); no_errors()
end
function T.quhun_xp_goes_to_hanli()
	start(); W.cap = city(); local h, q = han(), quhun(); local foe = enemy(15, 15)
	W.fire("G", "OnCombatOccurred", 0, q.id, 1, foe.id, -1, -1); eq(h.xp, 2, "进攻 1+1"); eq(q.xp, 0, "自己不攒")
	W.fire("G", "OnCombatOccurred", 1, foe.id, 0, q.id, -1, -1); eq(h.xp, 3, "挨打 1")
	W.kill(foe, q); eq(h.xp, 7, "进攻 2 加击杀 2"); W.kill(enemy(15, 16), W.unit(0, "UNIT_WARRIOR", 9, 9)); eq(h.xp, 7, "别人打的不算"); no_errors()
end
function T.deleted_friend_never_returns()
	for _, late in ipairs({ false, true }) do
		for _, stay in ipairs({ false, true }) do
			for id in pairs(W.world.units) do W.world.units[id].gone = true end; W.world.players[0] = nil; start(); W.cap = city()
			arrive(0, "UNIT_BUILDER", 9, 9); local m = one(MU); if stay then for _ = 1, 4 do W.build(m) end; m = one(MUS) end
			W.delete(m, late); next_turn(); W.load(SCRIPT); W.fire("E", "LoadScreenClose"); next_turn(); eq(#W.all(0, MU) + #W.all(0, MUS), 0, "删了就不再出现")
			arrive(0, "UNIT_BUILDER", 9, 9); eq(#W.all(0, MU), 0, "也不再换下一个")
		end
	end
	no_errors()
end
function T.captured_friend_returns_to_capital()
	for _, how in ipairs({ "added", "captured", "silent" }) do
		for _, stay in ipairs({ false, true }) do
			for id in pairs(W.world.units) do W.world.units[id].gone = true end; start(); W.cap = city()
			arrive(0, "UNIT_BUILDER", 9, 9); local m = one(MU); for _ = 1, stay and 4 or 2 do W.build(m) end
			local t = stay and MUS or MU; m = one(t); W.move(m, 15, 15); W.capture(m, stay and 63 or 1, how); W.settle(); if how == "silent" then next_turn() end
			local n = one(t); eq(Map.GetPlotDistance(n.x, n.y, 5, 5) <= 3, true, "首都附近"); if not stay then eq(n.charges, 2, "次数不重置") end
			for _, enemyID in ipairs({ 1, 63 }) do eq(#W.all(enemyID, t), 0, "敌方不留") end
			next_turn(); eq(one(t).id, n.id); eq(#W.all(0, stay and MU or MUS), 0)
		end
	end
	no_errors()
end
function T.captured_friend_waits_for_a_city()
	for _, how in ipairs({ "added", "captured" }) do
		for id in pairs(W.world.units) do W.world.units[id].gone = true end; for id in pairs(W.world.cities) do W.world.cities[id].gone = true end
		start(); arrive(0, "UNIT_BUILDER", 9, 9); local m = one(MU); W.capture(m, 1, how); W.settle(); eq(#W.all(0, MU), 0); eq(#W.all(1, MU), 0, "没城时敌方也不留")
		next_turn(); eq(#W.all(0, MU), 0); city(); one(MU)
	end
end
---------------------------------------------------------------- 间谍
local SPY, ACE = "UNIT_SPY", GameInfo.UnitPromotions.PROMOTION_SPY_ACE_DRIVER.Index
local function trained() local u = arrive(0, SPY, 5, 5); u.promos[ACE] = true; u.xp = 12; W.fire("E", "UnitPromoted", 0, u.id); return u end
function T.lost_spy_returns_with_level_and_name()
	start(); W.cap = city()
	for _, late in ipairs({ false, true }) do
		local a, b = trained(), trained(); W.move(b, 20, 20); W.spy_gone(b, 1, late)
		local l = W.all(0, SPY); eq(#l, 2, "数量不变"); local n = l[1] == a and l[2] or l[1]
		eq(n.x, 5); eq(n.y, 5); eq(n.name, b.born, "名字"); eq(n.promos[ACE], true, "等级"); eq(n.xp, 12); eq(a.gone, nil)
		next_turn(); W.load(SCRIPT); W.fire("E", "LoadScreenClose"); next_turn(); eq(#W.all(0, SPY), 2)
		for _, u in ipairs(W.all(0, SPY)) do W.delete(u) end
	end
	no_errors()
end
function T.ransomed_spy_does_not_double()
	start(); W.cap = city()
	for _, same_id in ipairs({ true, false }) do
		local b = trained(); W.spy_gone(b, 1); eq(#W.all(0, SPY), 1); W.load(SCRIPT); W.fire("E", "LoadScreenClose")
		if same_id then b.gone = nil; b.born = "名字变了"; W.fire("E", "UnitAddedToMap", 0, b.id); W.settle() else arrive(0, SPY, 5, 5, { born = b.born, promos = b.promos, xp = 12 }) end
		eq(#W.all(0, SPY), 1, "赎回后仍是一个"); next_turn(); eq(#W.all(0, SPY), 1); arrive(0, SPY, 5, 5); eq(#W.all(0, SPY), 2, "新训练的不受影响")
		for _, u in ipairs(W.all(0, SPY)) do W.delete(u) end
	end
end
function T.travelling_or_deleted_spy_is_not_rebuilt()
	start(); W.cap = city(); local a, b = trained(), trained()
	a.gone = true; W.fire("E", "UnitRemovedFromMap", 0, a.id); W.fire("E", "SpyRemoved", 0, -1); W.fire("E", "SpyRemoved", 0, 0); for _ = 1, 20 do next_turn() end; eq(#W.all(0, SPY), 1, "在路上不算没了")
	W.spy_gone(b, 1); local l = W.all(0, SPY); eq(#l, 1); eq(l[1].name, b.born, "丢的是后走的那个")
	a.gone = nil; W.fire("E", "UnitAddedToMap", 0, a.id); eq(#W.all(0, SPY), 2, "到站后还在")
	W.delete(a); W.fire("E", "SpyRemoved", 0, -1); W.fire("E", "SpyRemoved", 0, 1); next_turn(); eq(#W.all(0, SPY), 1, "自己删的、没对上人的都不补"); no_errors()
end
function T.lost_spy_without_city_never_exceeds_limit()
	start(); local a = trained(); W.spy_gone(a, 1); eq(#W.all(0, SPY), 0); W.cap = city(); eq(#W.all(0, SPY), 1, "建城后补回")
	W.world.cities[W.cap.id].gone = true; W.p.capital = nil; local b = W.all(0, SPY)[1]; W.spy_gone(b, 1); arrive(0, SPY, 9, 9); eq(#W.all(0, SPY), 1)
	W.settler = {}; W.found(0, 12, 12); next_turn(); eq(#W.all(0, SPY), 1, "名额被新人占了就不补")
end
---------------------------------------------------------------- 评审后补的
function T.first_builder_waits_for_a_safe_moment()
	start(); W.cap = city(); local b = W.arrive(0, "UNIT_BUILDER", 9, 9, { charges = 5 }); eq(b.gone, nil, "事件里不动"); eq(#W.all(0, MU), 0)
	W.load(SCRIPT); W.settle(); eq(#W.all(0, MU), 0, "读档后内存里的记录没了"); next_turn(); eq(one(MU).charges, 6, "回合开始补换"); eq(b.gone, true)
	local e = W.arrive(0, "UNIT_MILITARY_ENGINEER", 9, 10); W.settle(); one(XIN); eq(e.gone, true, "走完就换"); no_errors()
end
function T.friend_of_another_luoyun_player_is_left_alone()
	start(); W.cap = city(); W.add_player(2, "CIVILIZATION_LUOYUN", "LEADER_HANLI"); W.load(SCRIPT)
	arrive(0, "UNIT_BUILDER", 9, 9); arrive(2, "UNIT_BUILDER", 20, 9); local theirs = W.all(2, MU)[1]; local m = one(MU)
	W.capture(m, 2, "added"); W.settle(); one(MU); local l = W.all(2, MU); eq(#l, 1, "只收走抢来的"); eq(l[1].id, theirs.id)
end
function T.stay_and_spy_return_are_announced_once()
	start(); W.cap = city()
	for _, c in ipairs({ { "UNIT_BUILDER", MU, "MUPEILING", 4 }, { "UNIT_MILITARY_ENGINEER", XIN, "XINRUYIN", 3 } }) do
		arrive(0, c[1], 9, 9); local m, key = one(c[2]), "LOC_LUOYUN_" .. c[3] .. "_LIUSHOU"
		for _ = 1, c[4] do eq(W.count_notes(key), 0); W.build(m) end; eq(W.count_notes(key), 1)
		W.capture(one(c[2] .. "_LIUSHOU"), 1, "added"); W.settle(); one(c[2] .. "_LIUSHOU"); next_turn(); eq(W.count_notes(key), 1, "留守版回来不再报")
	end
	local s = trained(); eq(W.count_notes("LOC_LUOYUN_SPY_RETURN"), 0); W.spy_gone(s, 1); eq(W.count_notes("LOC_LUOYUN_SPY_RETURN"), 1); next_turn(); eq(W.count_notes("LOC_LUOYUN_SPY_RETURN"), 1); no_errors()
end
function T.lingyan_follows_the_capital()
	for _, how in ipairs({ "事件", "回合", "备用拆除" }) do
		for _, u in pairs(W.world.units) do u.gone = true end; for _, c in pairs(W.world.cities) do c.gone = true end
		start(); W.p.props = {}; local a = city(); local b = W.found(0, 12, 5); eq(a.buildings[0], true); eq(b.buildings[0], nil)
		if how == "备用拆除" then W.p.capital = nil; next_turn(); eq(a.buildings[0], true, "暂时没有首都就不动"); eq(b.buildings[0], nil) end
		W.p.capital = b.id; if how == "事件" then W.fire("E", "CapitalCityChanged", 0, b.id) else next_turn() end
		eq(b.buildings[0], true, "新首都补发"); eq(a.buildings[0], nil, "旧首都的拆掉")
		a.pid = 1; W.p.capital = b.id; next_turn(); a.pid = 0; W.p.capital = a.id; next_turn(); eq(a.buildings[0], true, "打回来"); eq(b.buildings[0], nil); eq(W.p.gold, 0)
	end
	no_errors()
end
function T.lingyan_stays_when_it_cannot_be_moved()
	start({ missing = { "RemoveBuilding" } }); local a = city(); local b = W.found(0, 12, 5); W.p.capital = b.id; next_turn(); eq(a.buildings[0], true); eq(b.buildings[0], true); W.turn_start(0)
end
function T.moving_does_not_rescan_players()
	start(); local u = W.unit(1, "UNIT_WARRIOR", 20, 20); W.move(u, 20, 21); W.config_reads = 0
	for i = 1, 20 do W.move(u, 20, i) end; eq(W.config_reads, 0)
end
function T.absent_luoyun_is_remembered_only_when_readable()
	W.add_player(0, "CIVILIZATION_ROME", "LEADER_TRAJAN"); local cfg = PlayerConfigurations; PlayerConfigurations = nil; W.load(SCRIPT)
	local u = W.unit(0, "UNIT_WARRIOR", 9, 9); W.move(u, 9, 10); PlayerConfigurations = cfg; W.config_reads = 0; W.move(u, 9, 11); eq(W.config_reads, 1, "配置刚能读，要重新问")
	W.world.players = {}; W.move(u, 9, 12); eq(W.config_reads, 1, "记住没有")
	local real, asked = Players, 0; Players = setmetatable({}, { __index = function(_, k) asked = asked + 1; return real[k] end })
	W.fire("E", "UnitMoved", 0, u.id, 9, 13); Players = real; eq(asked, 0, "不再逐个玩家问")
	W.add_player(3, "CIVILIZATION_LUOYUN", "LEADER_HANLI"); W.load(SCRIPT); W.unit(3, "UNIT_SETTLER", 5, 5); W.fire("E", "LoadScreenClose"); eq(#W.all(3, HAN), 1, "读档重新判断")
end
local function eras(score)
	W.score = score
	Game.GetEras = function() return { GetPlayerCurrentScore = function() return W.score end, ChangePlayerEraScore = function(_, _, n) W.score = W.score + n end } end
end
function T.nangongwan_gives_score_once()
	eras(5); start(); W.cap = city(); W.turn_start(0); eq(W.score, 5); governor("TAOLI", true); eq(W.score, 7, "南宫婉 +2"); governor("TAOLI", true); W.turn_start(0); eq(W.score, 7, "只给一次"); no_errors()
end
for name, f in pairs(T) do T[name] = function() f(); eq(W.bad[1], nil, "危险做法") end end
return T
