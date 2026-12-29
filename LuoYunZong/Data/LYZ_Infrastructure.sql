-- 灵眼之树、洞府、药园、掌天瓶的地块产出

INSERT INTO Types (Type, Kind) VALUES
	('BUILDING_LUOYUN_LINGYAN', 'KIND_BUILDING'),
	('DISTRICT_LUOYUN_DONGFU', 'KIND_DISTRICT'),
	('IMPROVEMENT_LUOYUN_YAOYUAN', 'KIND_IMPROVEMENT');

---------------------------------------------------------------- 灵眼之树
-- 放进首都由 Lua 负责。EnabledByReligion = 1 又没有信条开放它：不能造也不能买，城市的建筑列表里照样显示（CivFanatics 帖子 607812 的写法；InternalOnly 会把它藏起来）。
INSERT INTO Buildings (BuildingType, Name, Description, PrereqDistrict, Cost, Maintenance, TraitType, EnabledByReligion) VALUES
	('BUILDING_LUOYUN_LINGYAN', 'LOC_BUILDING_LUOYUN_LINGYAN_NAME', 'LOC_BUILDING_LUOYUN_LINGYAN_DESCRIPTION', 'DISTRICT_CITY_CENTER', 1, 0, 'TRAIT_BUILDING_LUOYUN_LINGYAN', 1); -- VERIFY：生产列表里会不会露出一个点不了的条目
-- 产出不写在建筑上，写在首都市中心那一格：地图上开产出图标就看得见（车主 2026-12-29 定：科、文、粮、信仰，不要锤和金）。
-- 写法照原版：佩特拉（BuildingModifiers 改本城地块）+ 印加后期山脉（地块条件和世界时代条件放在同一组）。
INSERT INTO Requirements (RequirementId, RequirementType) VALUES
	('LYZ_REQ_PLOT_CITY_CENTER', 'REQUIREMENT_PLOT_DISTRICT_TYPE_MATCHES');
INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES
	('LYZ_REQ_PLOT_CITY_CENTER', 'DistrictType', 'DISTRICT_CITY_CENTER');
INSERT INTO Requirements (RequirementId, RequirementType)
	SELECT 'LYZ_REQ_LINGYAN_' || EraType, 'REQUIREMENT_GAME_ERA_ATLEAST_EXPANSION' FROM Eras WHERE ChronologyIndex > 1;
INSERT INTO RequirementArguments (RequirementId, Name, Value)
	SELECT 'LYZ_REQ_LINGYAN_' || EraType, 'EraType', EraType FROM Eras WHERE ChronologyIndex > 1;
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
	SELECT 'LYZ_REQSET_LINGYAN_' || EraType, 'REQUIREMENTSET_TEST_ALL' FROM Eras;
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
	SELECT 'LYZ_REQSET_LINGYAN_' || EraType, 'LYZ_REQ_PLOT_CITY_CENTER' FROM Eras;
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
	SELECT 'LYZ_REQSET_LINGYAN_' || EraType, 'LYZ_REQ_LINGYAN_' || EraType FROM Eras WHERE ChronologyIndex > 1;
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
	SELECT 'LYZ_LINGYAN_' || EraType, 'MODIFIER_CITY_PLOT_YIELDS_ADJUST_PLOT_YIELD', 'LYZ_REQSET_LINGYAN_' || EraType FROM Eras;
INSERT INTO ModifierArguments (ModifierId, Name, Value)
	SELECT 'LYZ_LINGYAN_' || EraType, 'YieldType', 'YIELD_SCIENCE,YIELD_CULTURE,YIELD_FOOD,YIELD_FAITH' FROM Eras;
INSERT INTO ModifierArguments (ModifierId, Name, Value)
	SELECT 'LYZ_LINGYAN_' || EraType, 'Amount', '1,1,1,1' FROM Eras;
INSERT INTO BuildingModifiers (BuildingType, ModifierId)
	SELECT 'BUILDING_LUOYUN_LINGYAN', 'LYZ_LINGYAN_' || EraType FROM Eras;

---------------------------------------------------------------- 洞府：照圣地复制，造价减半，住房 +2
INSERT INTO Districts -- VERIFY：全部列名
	(DistrictType, Name, Description, TraitType, Cost,
	 PrereqTech, PrereqCivic, Coast, RequiresPlacement, RequiresPopulation, NoAdjacentCity, CityCenter, Aqueduct, InternalOnly,
	 ZOC, FreeEmbark, HitPoints, CaptureRemovesBuildings, CaptureRemovesCityDefenses, PlunderType, PlunderAmount, TradeEmbark,
	 MilitaryDomain, CostProgressionModel, CostProgressionParam1, Appeal, Housing, Entertainment, OnePerCity, AllowsHolyCity,
	 Maintenance, AirSlots, CitizenSlots, TravelTime, CityStrengthModifier, AdjacentToLand, CanAttack, AdvisorType)
SELECT
	 'DISTRICT_LUOYUN_DONGFU', 'LOC_DISTRICT_LUOYUN_DONGFU_NAME', 'LOC_DISTRICT_LUOYUN_DONGFU_DESCRIPTION', 'TRAIT_DISTRICT_LUOYUN_DONGFU', Cost / 2,
	 PrereqTech, PrereqCivic, Coast, RequiresPlacement, RequiresPopulation, NoAdjacentCity, CityCenter, Aqueduct, InternalOnly,
	 ZOC, FreeEmbark, HitPoints, CaptureRemovesBuildings, CaptureRemovesCityDefenses, PlunderType, PlunderAmount, TradeEmbark,
	 MilitaryDomain, CostProgressionModel, CostProgressionParam1, Appeal, Housing + 2, Entertainment, OnePerCity, AllowsHolyCity,
	 Maintenance, AirSlots, CitizenSlots, TravelTime, CityStrengthModifier, AdjacentToLand, CanAttack, AdvisorType
FROM Districts WHERE DistrictType = 'DISTRICT_HOLY_SITE';

INSERT INTO DistrictReplaces (CivUniqueDistrictType, ReplacesDistrictType) VALUES ('DISTRICT_LUOYUN_DONGFU', 'DISTRICT_HOLY_SITE');
INSERT INTO District_GreatPersonPoints (DistrictType, GreatPersonClassType, PointsPerTurn)
	SELECT 'DISTRICT_LUOYUN_DONGFU', GreatPersonClassType, PointsPerTurn FROM District_GreatPersonPoints WHERE DistrictType = 'DISTRICT_HOLY_SITE';
INSERT INTO District_CitizenYieldChanges (DistrictType, YieldType, YieldChange)
	SELECT 'DISTRICT_LUOYUN_DONGFU', YieldType, YieldChange FROM District_CitizenYieldChanges WHERE DistrictType = 'DISTRICT_HOLY_SITE';
INSERT INTO District_TradeRouteYields (DistrictType, YieldType, YieldChangeAsOrigin, YieldChangeAsDomesticDestination, YieldChangeAsInternationalDestination)
	SELECT 'DISTRICT_LUOYUN_DONGFU', YieldType, YieldChangeAsOrigin, YieldChangeAsDomesticDestination, YieldChangeAsInternationalDestination
	FROM District_TradeRouteYields WHERE DistrictType = 'DISTRICT_HOLY_SITE';
INSERT INTO DistrictModifiers (DistrictType, ModifierId)
	SELECT 'DISTRICT_LUOYUN_DONGFU', ModifierId FROM DistrictModifiers WHERE DistrictType = 'DISTRICT_HOLY_SITE';

---------------------------------------------------------------- 药园
INSERT INTO Improvements (ImprovementType, Name, Description, Icon, TraitType, Buildable, PlunderType, PlunderAmount)
	SELECT 'IMPROVEMENT_LUOYUN_YAOYUAN', 'LOC_IMPROVEMENT_LUOYUN_YAOYUAN_NAME', 'LOC_IMPROVEMENT_LUOYUN_YAOYUAN_DESCRIPTION',
	       'ICON_IMPROVEMENT_LUOYUN_YAOYUAN', 'TRAIT_IMPROVEMENT_LUOYUN_YAOYUAN', 1, PlunderType, PlunderAmount
	FROM Improvements WHERE ImprovementType = 'IMPROVEMENT_FARM';
INSERT INTO Improvement_ValidTerrains (ImprovementType, TerrainType) VALUES
	('IMPROVEMENT_LUOYUN_YAOYUAN', 'TERRAIN_GRASS'),
	('IMPROVEMENT_LUOYUN_YAOYUAN', 'TERRAIN_GRASS_HILLS'),
	('IMPROVEMENT_LUOYUN_YAOYUAN', 'TERRAIN_PLAINS'),
	('IMPROVEMENT_LUOYUN_YAOYUAN', 'TERRAIN_PLAINS_HILLS');
INSERT INTO Improvement_ValidBuildUnits (ImprovementType, UnitType) VALUES ('IMPROVEMENT_LUOYUN_YAOYUAN', 'UNIT_BUILDER');
-- 科技写 0：只来自相邻的产出，原版也留一行 0
INSERT INTO Improvement_YieldChanges (ImprovementType, YieldType, YieldChange) VALUES
	('IMPROVEMENT_LUOYUN_YAOYUAN', 'YIELD_FOOD', 1),
	('IMPROVEMENT_LUOYUN_YAOYUAN', 'YIELD_FAITH', 1),
	('IMPROVEMENT_LUOYUN_YAOYUAN', 'YIELD_SCIENCE', 0);

---------------------------------------------------------------- 相邻加成
-- 山脉：不写死原版 ID。圣地现有的每条山脉加成照抄一份，数值 +1（1 变 2）；其余相邻加成原样挂上。
INSERT INTO Adjacency_YieldChanges (ID, Description, YieldType, YieldChange, TilesRequired, AdjacentTerrain)
	SELECT 'LYZ_DONGFU_' || a.AdjacentTerrain, a.Description, a.YieldType, a.YieldChange + 1, a.TilesRequired, a.AdjacentTerrain
	FROM Adjacency_YieldChanges a JOIN District_Adjacencies d ON d.YieldChangeId = a.ID
	WHERE d.DistrictType = 'DISTRICT_HOLY_SITE' AND a.AdjacentTerrain LIKE '%_MOUNTAIN';
INSERT INTO District_Adjacencies (DistrictType, YieldChangeId)
	SELECT 'DISTRICT_LUOYUN_DONGFU', ID FROM Adjacency_YieldChanges WHERE ID LIKE 'LYZ_DONGFU_TERRAIN_%';
INSERT INTO District_Adjacencies (DistrictType, YieldChangeId)
	SELECT 'DISTRICT_LUOYUN_DONGFU', d.YieldChangeId
	FROM District_Adjacencies d JOIN Adjacency_YieldChanges a ON d.YieldChangeId = a.ID
	WHERE d.DistrictType = 'DISTRICT_HOLY_SITE' AND (a.AdjacentTerrain IS NULL OR a.AdjacentTerrain NOT LIKE '%_MOUNTAIN');

-- 洞府那两条的 Description 显示在选址提示里；改良设施的相邻加成不显示说明
INSERT INTO Adjacency_YieldChanges (ID, Description, YieldType, YieldChange, TilesRequired, AdjacentImprovement) VALUES
	('LYZ_DONGFU_YAOYUAN',     'LOC_LUOYUN_ADJACENCY_YAOYUAN',    'YIELD_FAITH', 1, 1, 'IMPROVEMENT_LUOYUN_YAOYUAN'),
	('LYZ_DONGFU_PLANTATION',  'LOC_LUOYUN_ADJACENCY_PLANTATION', 'YIELD_FAITH', 1, 1, 'IMPROVEMENT_PLANTATION'),
	('LYZ_YAOYUAN_YAOYUAN',    'Placeholder', 'YIELD_FAITH', 1, 1, 'IMPROVEMENT_LUOYUN_YAOYUAN'),
	('LYZ_YAOYUAN_PLANTATION', 'Placeholder', 'YIELD_FAITH', 1, 1, 'IMPROVEMENT_PLANTATION');
INSERT INTO Adjacency_YieldChanges (ID, Description, YieldType, YieldChange, TilesRequired, AdjacentDistrict) VALUES
	('LYZ_YAOYUAN_DONGFU',     'Placeholder', 'YIELD_SCIENCE', 1, 1, 'DISTRICT_LUOYUN_DONGFU');
INSERT INTO District_Adjacencies (DistrictType, YieldChangeId) VALUES
	('DISTRICT_LUOYUN_DONGFU', 'LYZ_DONGFU_YAOYUAN'),
	('DISTRICT_LUOYUN_DONGFU', 'LYZ_DONGFU_PLANTATION');
INSERT INTO Improvement_Adjacencies (ImprovementType, YieldChangeId) VALUES
	('IMPROVEMENT_LUOYUN_YAOYUAN', 'LYZ_YAOYUAN_YAOYUAN'),
	('IMPROVEMENT_LUOYUN_YAOYUAN', 'LYZ_YAOYUAN_PLANTATION'),
	('IMPROVEMENT_LUOYUN_YAOYUAN', 'LYZ_YAOYUAN_DONGFU');

---------------------------------------------------------------- 掌天瓶：植物类设施的科技和文化
INSERT INTO Requirements (RequirementId, RequirementType) VALUES
	('LYZ_REQ_PLOT_FARM', 'REQUIREMENT_PLOT_IMPROVEMENT_TYPE_MATCHES'),
	('LYZ_REQ_PLOT_PLANTATION', 'REQUIREMENT_PLOT_IMPROVEMENT_TYPE_MATCHES'),
	('LYZ_REQ_PLOT_LUMBER_MILL', 'REQUIREMENT_PLOT_IMPROVEMENT_TYPE_MATCHES'),
	('LYZ_REQ_PLOT_YAOYUAN', 'REQUIREMENT_PLOT_IMPROVEMENT_TYPE_MATCHES');
INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES
	('LYZ_REQ_PLOT_FARM', 'ImprovementType', 'IMPROVEMENT_FARM'),
	('LYZ_REQ_PLOT_PLANTATION', 'ImprovementType', 'IMPROVEMENT_PLANTATION'),
	('LYZ_REQ_PLOT_LUMBER_MILL', 'ImprovementType', 'IMPROVEMENT_LUMBER_MILL'),
	('LYZ_REQ_PLOT_YAOYUAN', 'ImprovementType', 'IMPROVEMENT_LUOYUN_YAOYUAN');
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
	('LYZ_SET_PLOT_FARM', 'REQUIREMENTSET_TEST_ALL'),
	('LYZ_SET_PLOT_LINGZHI', 'REQUIREMENTSET_TEST_ANY');
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
	('LYZ_SET_PLOT_FARM', 'LYZ_REQ_PLOT_FARM'),
	('LYZ_SET_PLOT_LINGZHI', 'LYZ_REQ_PLOT_PLANTATION'),
	('LYZ_SET_PLOT_LINGZHI', 'LYZ_REQ_PLOT_LUMBER_MILL'),
	('LYZ_SET_PLOT_LINGZHI', 'LYZ_REQ_PLOT_YAOYUAN');
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
	('LYZ_ZTP_LINGZHI_SCIENCE', 'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'LYZ_SET_PLOT_LINGZHI'),
	('LYZ_ZTP_LINGZHI_CULTURE', 'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'LYZ_SET_PLOT_LINGZHI'),
	('LYZ_ZTP_FARM_SCIENCE', 'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'LYZ_SET_PLOT_FARM'),
	('LYZ_ZTP_FARM_CULTURE', 'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'LYZ_SET_PLOT_FARM');
-- VERIFY：社区资料把地块产出的 Amount 标成整数，农场的 0.5 可能被抹成 0。
-- 真被抹掉时的替代：草原农场 +1 科、平原农场 +1 文（两条都改成 1，各加一个地形条件），平均下来一样。
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
	('LYZ_ZTP_LINGZHI_SCIENCE', 'YieldType', 'YIELD_SCIENCE'), ('LYZ_ZTP_LINGZHI_SCIENCE', 'Amount', '1'),
	('LYZ_ZTP_LINGZHI_CULTURE', 'YieldType', 'YIELD_CULTURE'), ('LYZ_ZTP_LINGZHI_CULTURE', 'Amount', '1'),
	('LYZ_ZTP_FARM_SCIENCE', 'YieldType', 'YIELD_SCIENCE'), ('LYZ_ZTP_FARM_SCIENCE', 'Amount', '0.5'),
	('LYZ_ZTP_FARM_CULTURE', 'YieldType', 'YIELD_CULTURE'), ('LYZ_ZTP_FARM_CULTURE', 'Amount', '0.5');
INSERT INTO TraitModifiers (TraitType, ModifierId) VALUES
	('TRAIT_LEADER_HANLI_ZHANGTIANPING', 'LYZ_ZTP_LINGZHI_SCIENCE'),
	('TRAIT_LEADER_HANLI_ZHANGTIANPING', 'LYZ_ZTP_LINGZHI_CULTURE'),
	('TRAIT_LEADER_HANLI_ZHANGTIANPING', 'LYZ_ZTP_FARM_SCIENCE'),
	('TRAIT_LEADER_HANLI_ZHANGTIANPING', 'LYZ_ZTP_FARM_CULTURE');
