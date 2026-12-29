-- 每个用例都在全新的 Lua 环境里跑（见 run.py）
local W, SCRIPT = ...
local A = "ABILITY_LUOYUN_"
local HAN, SEC, QU = "UNIT_LUOYUN_HANLI", "UNIT_LUOYUN_DIERYUANYING", "UNIT_LUOYUN_QUHUN"
local DANG, SHADAN = A .. "QUHUN_DANGZAI", A .. "QUHUN_SHADAN"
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

local T = {}
function T.start_spawns_once_and_survives_reload()
	start(); local h = han()
	eq(Map.GetPlotDistance(h.x, h.y, 5, 5), 1, "在开拓者旁"); eq(h.ab[A .. "LUOYANBU"], 1)
	W.turn_start(0); W.load(SCRIPT); W.fire("E", "LoadScreenClose"); W.turn_start(0)
	eq(han().id, h.id, "读档后同一个"); eq(h.ab[A .. "LUOYANBU"], 1, "能力不叠加"); no_errors()
end
function T.late_era_start()
	start({ era = 4, late = true }); local h = han()
	eq(h.ab[A .. "JINGJIE"], 4); eq(h.ab[A .. "WEIYA"], 1); eq(#W.all(0, SEC), 1); eq(W.count_notes("LOC_LUOYUN_BREAKTHROUGH_4"), 0)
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
		eq(h.ab[A .. "JINGJIE"] or 0, era, "境界层")
		if era > 0 then eq(W.count_notes("LOC_LUOYUN_BREAKTHROUGH_" .. era), 1) end
	end
	W.set_era(0, 5); eq(h.ab[A .. "JINGJIE"], 4); no_errors()
end
function T.base_strength_follows_melee()
	start(); local h = han(); eq(h.ab[A .. "HANLI_BASE_0"], 1)
	local s = W.unit(0, "UNIT_SWORDSMAN", 9, 9); W.fire("E", "UnitAddedToMap", 0, s.id)
	eq(h.ab[A .. "HANLI_BASE_15"], 1); eq(h.ab[A .. "HANLI_BASE_0"], 0)
	s.gone = true; W.turn_start(0); eq(h.ab[A .. "HANLI_BASE_15"], 1, "死了也算造过")
end
function T.hanli_escape_keeps_progress()
	for _, case in ipairs({ { 1, 99, 1 }, { 2, 50, 2 } }) do
		local era, damage, note = case[1], case[2], case[3]
		if era == 1 then start(); W.cap = city() end
		W.set_era(0, era)
		local h = han(); h.x, h.y = 10, 10; h.xp = 40
		h.promos[GameInfo.UnitPromotions.PROMOTION_LUOYUN_HANLI_QINGZHU.Index] = true
		W.fire("E", "UnitMoved", 0, h.id, 10, 10)
		if era == 1 then W.kill(enemy(10, 11), h); eq(h.ab[A .. "SHILIAN"], 1) end
		h.dead = false; W.kill(h, enemy(10, 11))
		local n = han(); eq(n.id ~= h.id, true); eq(n.damage, damage, "血量")
		eq(Map.GetPlotDistance(n.x, n.y, 5, 5) <= 1, true, "回首都")
		eq(n.promos[GameInfo.UnitPromotions.PROMOTION_LUOYUN_HANLI_QINGZHU.Index], true, "晋升"); eq(n.xp, 40, "经验")
		eq(n.ab[A .. "SHILIAN"], 1, "试炼层"); eq(n.ab[A .. "JINGJIE"], era); eq(W.count_notes("LOC_LUOYUN_HANLI_ESCAPE_" .. note), 1)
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
	W.kill(enemy(h.x + 2, h.y), me); eq(h.ab[A .. "SHILIAN"] or 0, 0, "两格外不算")
	for _ = 1, 9 do W.kill(enemy(h.x + 1, h.y), me) end; eq(h.ab[A .. "SHILIAN"], 6); W.turn_start(0); eq(h.ab[A .. "SHILIAN"], 6)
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
	start(); W.cap = city()
	local g = { "TAOLI", "KAISHAN", "DONGTIAN", "DAOLV" }
	for _, n in ipairs(g) do governor(n, false) end
	local c = W.found(0, 12, 5); eq(#W.all(0, "UNIT_BUILDER"), 0, "未就职"); eq(W.plot(14, 5).owner, -1)
	W.district(c, "DISTRICT_LUOYUN_DONGFU", 12, 6); eq(c.buildings[1], nil); W.set_era(0, 1); eq(W.p.titles, 0)
	governor("TAOLI", true)
	local d = W.found(0, 12, 15); eq(#W.all(0, "UNIT_BUILDER"), 1); eq(W.plot(14, 15).owner, 0); eq(W.plot(15, 15).owner, -1)
	W.district(d, "DISTRICT_LUOYUN_DONGFU", 12, 16); eq(d.buildings[1], true)
	W.set_era(0, 2); W.turn_start(0); eq(W.p.titles, 1); no_errors()
end
function T.governor_time_fallback_and_reassign()
	start(); W.cap = city(); governor("TAOLI", false); W.turn = 5; W.found(0, 12, 5); eq(#W.all(0, "UNIT_BUILDER"), 0)
	W.turn = 6; local c = W.found(0, 12, 15); eq(#W.all(0, "UNIT_BUILDER"), 1, "满 5 回合视为就职")
	W.fire("E", "GovernorAssigned", 0, c.id, 0, 1); W.found(0, 20, 8); eq(#W.all(0, "UNIT_BUILDER"), 1, "换城重新计时")
end
function T.second_yuanying_lifecycle()
	start(); W.cap = city(); W.set_era(0, 3); eq(#W.all(0, SEC), 0)
	W.set_era(0, 4); W.turn_start(0); local s = W.all(0, SEC); eq(#s, 1); s = s[1]
	eq(Map.GetPlotDistance(s.x, s.y, han().x, han().y), 1, "在韩立旁"); eq(s.ab[A .. "HANLI_BASE_0"], 1); eq(s.ab[A .. "JINGJIE"], nil)
	local m = W.unit(0, "UNIT_SWORDSMAN", 9, 9); W.fire("E", "UnitAddedToMap", 0, m.id); eq(s.ab[A .. "HANLI_BASE_15"], 1); eq(s.ab[A .. "HANLI_BASE_0"], 0)
	W.load(SCRIPT); W.fire("E", "LoadScreenClose"); W.turn_start(0); eq(#W.all(0, SEC), 1, "读档")
	W.turn = 100; W.kill(s, enemy(s.x + 1, s.y)); eq(#W.all(0, SEC), 0)
	W.load(SCRIPT); W.turn = 109; W.fire("E", "LoadScreenClose"); W.turn_start(0); eq(#W.all(0, SEC), 0, "第 9 回合")
	local cap = W.p.capital; W.p.capital = nil; W.turn = 110; W.turn_start(0); eq(#W.all(0, SEC), 0, "没有首都就顺延"); W.p.capital = cap
	W.turn_start(0); s = W.all(0, SEC); eq(#s, 1, "第 10 回合"); eq(s[1].damage, 0); eq(s[1].ab[A .. "HANLI_BASE_15"], 1)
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
	local mine = { W.unit(0, "UNIT_LUOYUN_YUJIAN", 5, 6), W.unit(0, "UNIT_LUOYUN_YUJIAN", 5, 7), W.unit(0, "UNIT_WARRIOR", 5, 8), W.unit(0, "UNIT_BUILDER", 6, 6) }
	start(); mine[#mine + 1] = W.settler
	W.turn_start(0); W.load(SCRIPT); W.fire("E", "LoadScreenClose"); W.turn_start(0); W.turn = 2; W.turn_start(0)
	for _, u in ipairs(mine) do eq(u.gone, nil, u.type .. " 还在") end
	local n = 0; for _, u in pairs(W.world.units) do if u.pid == 0 and not u.gone then n = n + 1 end end; eq(n, #mine + 2, "只多了韩立和曲魂")
	local q, h = quhun(), han(); eq(Map.GetPlotDistance(q.x, q.y, h.x, h.y), 1, "曲魂在韩立旁"); no_errors()
end
function T.late_start_quhun_has_shadan() start({ era = 3 }); eq(quhun().ab[SHADAN], 1) end
function T.companion_deaths_give_no_trial()
	start({ era = 4 }); W.cap = city(); local h, q, s = han(), quhun(), W.all(0, SEC)[1]; local function trial() return h.ab[A .. "SHILIAN"] or 0 end
	W.move(q, h.x + 1, h.y); W.move(s, h.x, h.y + 1)
	W.kill(q, enemy(15, 15)); eq(trial(), 0, "曲魂"); W.kill(s, enemy(15, 15)); eq(trial(), 0, "第二元婴"); eq(#W.all(0, QU) + #W.all(0, SEC), 0)
	W.kill(W.unit(0, "UNIT_WARRIOR", h.x + 1, h.y), enemy(15, 15)); eq(trial(), 1, "普通友军仍算"); W.kill(enemy(h.x + 1, h.y), h); eq(trial(), 2, "敌人仍算")
end
function T.quhun_strength_shadan_and_reform()
	start(); W.cap = city(); local q = quhun(); eq(q.ab[A .. "HANLI_BASE_0"], 1); eq(q.ab[A .. "JINGJIE"], nil)
	local m = W.unit(0, "UNIT_SWORDSMAN", 9, 9); W.fire("E", "UnitAddedToMap", 0, m.id); eq(q.ab[A .. "HANLI_BASE_15"], 1); eq(q.ab[A .. "HANLI_BASE_0"], 0)
	W.set_era(0, 1); eq(q.ab[SHADAN] or 0, 0); W.set_era(0, 2); eq(q.ab[SHADAN], 1); W.turn_start(0); eq(q.ab[SHADAN], 1, "不叠加")
	W.turn = 100; W.kill(q, enemy(q.x + 1, q.y)); W.turn_start(0); eq(#W.all(0, QU), 0)
	W.load(SCRIPT); W.turn = 109; W.fire("E", "LoadScreenClose"); W.turn_start(0); eq(#W.all(0, QU), 0, "第 9 回合")
	W.turn = 110; W.turn_start(0); q = quhun(); eq(q.damage, 0); eq(q.ab[SHADAN], 1, "煞丹补回"); eq(q.ab[A .. "HANLI_BASE_15"], 1)
	eq(Map.GetPlotDistance(q.x, q.y, 5, 5) <= 2, true, "在首都"); eq(W.count_notes("LOC_LUOYUN_QUHUN_REFORM"), 1); eq(W.count_notes("LOC_LUOYUN_DIERYUANYING_REFORM"), 0)
	W.turn = 200; W.kill(q, enemy(q.x + 1, q.y)); W.turn = 209; W.turn_start(0); eq(#W.all(0, QU), 0, "第二次也等满"); W.turn = 210; W.turn_start(0); quhun(); no_errors()
end
function T.dangzai_follows_adjacency()
	start(); W.cap = city(); local h, q = han(), quhun(); local function on() return han().ab[DANG] or 0 end
	eq(on(), 1, "开局相邻"); W.turn_start(0); eq(on(), 1, "不叠加")
	W.move(q, 15, 15); eq(on(), 0, "曲魂走开"); W.move(h, 15, 16); eq(on(), 1, "韩立走近"); W.move(h, 15, 17); eq(on(), 0, "两格外")
	h.x, h.y = 15, 16; W.fire("E", "UnitTeleported", 0, h.id, 15, 16); eq(on(), 1, "瞬移")
	W.kill(h, enemy(16, 16)); eq(on(), 0, "韩立遁走后离开曲魂"); h = han(); W.move(q, h.x + 1, h.y); eq(on(), 1)
	W.turn = 50; W.kill(q, enemy(h.x + 2, h.y)); eq(on(), 0, "曲魂阵亡"); eq(h.ab[A .. "SHILIAN"] or 0, 0)
	W.turn = 60; W.turn_start(0); q = quhun(); eq(on(), Map.GetPlotDistance(h.x, h.y, q.x, q.y) == 1 and 1 or 0, "重生当回合"); W.move(q, h.x + 1, h.y); eq(on(), 1, "重生后"); no_errors()
end
function T.dangzai_yields_to_data()
	GameInfo.UnitAbilities[DANG].Inactive = false; start(); eq(han().ab[DANG], nil, "数据常开带条件时不插手")
	GameInfo.UnitAbilities[DANG] = nil; W.turn_start(0); W.move(quhun(), 15, 15); eq(han().ab[DANG], nil, "数据没有这个能力也不报错"); no_errors()
end
return T
