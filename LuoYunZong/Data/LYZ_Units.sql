-- 六个替代原版的特色单位，加上慕沛灵、辛如音。要在 LYZ_Infrastructure.sql 之后载入（她们要能造药园）。
-- 六个单位的数值从原版单位复制，只改设计里写明的差异。
-- 不写 Units_XP2 的行：千浪修士、噬金虫因此不要马、不要铁（风云变幻里资源数量写在 Units_XP2.ResourceCost）。
-- 由 Lua 负责：第一只叫「啼魂」、第一个叫「吕洛」；神风舟发现新大陆得信仰。
-- VERIFY：Units 的列名；神风舟提前到中世纪，用扶壁（TECH_BUTTRESS）解锁，进深海仍要等制图学。

INSERT INTO Types (Type, Kind) VALUES
	('UNIT_LUOYUN_YUJIAN', 'KIND_UNIT'),
	('UNIT_LUOYUN_TIHUN', 'KIND_UNIT'),
	('UNIT_LUOYUN_QIANLANG', 'KIND_UNIT'),
	('UNIT_LUOYUN_SHIJIN', 'KIND_UNIT'),
	('UNIT_LUOYUN_KUILEI', 'KIND_UNIT'),
	('UNIT_LUOYUN_LINGZHOU', 'KIND_UNIT'),
	('ABILITY_LUOYUN_YUJIAN', 'KIND_ABILITY'),
	('ABILITY_LUOYUN_TIHUN', 'KIND_ABILITY'),
	('ABILITY_LUOYUN_QIANLANG', 'KIND_ABILITY'),
	('ABILITY_LUOYUN_SHIJIN', 'KIND_ABILITY'),
	('ABILITY_LUOYUN_KUILEI', 'KIND_ABILITY'),
	('ABILITY_LUOYUN_LINGZHOU', 'KIND_ABILITY'),
	('ABILITY_LUOYUN_LVLUO', 'KIND_ABILITY');

INSERT INTO Units (UnitType, Name, Description, TraitType, BaseSightRange, BaseMoves, Combat, RangedCombat, Range, Bombard, Domain, FormationClass, Cost, Maintenance, PromotionClass, AdvisorType, PurchaseYield, PseudoYieldType, ZoneOfControl, PrereqTech, PrereqCivic, StrategicResource, MandatoryObsoleteTech)
	SELECT 'UNIT_LUOYUN_YUJIAN', 'LOC_UNIT_LUOYUN_YUJIAN_NAME', 'LOC_UNIT_LUOYUN_YUJIAN_DESCRIPTION', 'TRAIT_UNIT_LUOYUN_YUJIAN', BaseSightRange, BaseMoves, Combat, RangedCombat, Range, Bombard, Domain, FormationClass, Cost, Maintenance, PromotionClass, AdvisorType, PurchaseYield, PseudoYieldType, ZoneOfControl, PrereqTech, PrereqCivic, StrategicResource, MandatoryObsoleteTech
	FROM Units WHERE UnitType = 'UNIT_WARRIOR';

INSERT INTO Units (UnitType, Name, Description, TraitType, BaseSightRange, BaseMoves, Combat, RangedCombat, Range, Bombard, Domain, FormationClass, Cost, Maintenance, PromotionClass, AdvisorType, PurchaseYield, PseudoYieldType, ZoneOfControl, PrereqTech, PrereqCivic, StrategicResource, MandatoryObsoleteTech)
	SELECT 'UNIT_LUOYUN_TIHUN', 'LOC_UNIT_LUOYUN_TIHUN_NAME', 'LOC_UNIT_LUOYUN_TIHUN_DESCRIPTION', 'TRAIT_UNIT_LUOYUN_TIHUN', BaseSightRange, BaseMoves, Combat, RangedCombat, Range, Bombard, Domain, FormationClass, Cost, Maintenance, PromotionClass, AdvisorType, PurchaseYield, PseudoYieldType, ZoneOfControl, PrereqTech, PrereqCivic, StrategicResource, MandatoryObsoleteTech
	FROM Units WHERE UnitType = 'UNIT_SCOUT';

INSERT INTO Units (UnitType, Name, Description, TraitType, BaseSightRange, BaseMoves, Combat, RangedCombat, Range, Bombard, Domain, FormationClass, Cost, Maintenance, PromotionClass, AdvisorType, PurchaseYield, PseudoYieldType, ZoneOfControl, PrereqTech, PrereqCivic, StrategicResource, MandatoryObsoleteTech)
	SELECT 'UNIT_LUOYUN_QIANLANG', 'LOC_UNIT_LUOYUN_QIANLANG_NAME', 'LOC_UNIT_LUOYUN_QIANLANG_DESCRIPTION', 'TRAIT_UNIT_LUOYUN_QIANLANG', BaseSightRange, BaseMoves + 1, Combat, RangedCombat, Range, Bombard, Domain, FormationClass, Cost, Maintenance, PromotionClass, AdvisorType, PurchaseYield, PseudoYieldType, ZoneOfControl, PrereqTech, PrereqCivic, NULL, MandatoryObsoleteTech
	FROM Units WHERE UnitType = 'UNIT_HORSEMAN';

INSERT INTO Units (UnitType, Name, Description, TraitType, BaseSightRange, BaseMoves, Combat, RangedCombat, Range, Bombard, Domain, FormationClass, Cost, Maintenance, PromotionClass, AdvisorType, PurchaseYield, PseudoYieldType, ZoneOfControl, PrereqTech, PrereqCivic, StrategicResource, MandatoryObsoleteTech)
	SELECT 'UNIT_LUOYUN_SHIJIN', 'LOC_UNIT_LUOYUN_SHIJIN_NAME', 'LOC_UNIT_LUOYUN_SHIJIN_DESCRIPTION', 'TRAIT_UNIT_LUOYUN_SHIJIN', BaseSightRange, 5, Combat, RangedCombat, Range, Bombard, Domain, FormationClass, Cost, Maintenance, PromotionClass, AdvisorType, PurchaseYield, PseudoYieldType, ZoneOfControl, PrereqTech, PrereqCivic, NULL, MandatoryObsoleteTech
	FROM Units WHERE UnitType = 'UNIT_KNIGHT';

INSERT INTO Units (UnitType, Name, Description, TraitType, BaseSightRange, BaseMoves, Combat, RangedCombat, Range, Bombard, Domain, FormationClass, Cost, Maintenance, PromotionClass, AdvisorType, PurchaseYield, PseudoYieldType, ZoneOfControl, PrereqTech, PrereqCivic, StrategicResource, MandatoryObsoleteTech)
	SELECT 'UNIT_LUOYUN_KUILEI', 'LOC_UNIT_LUOYUN_KUILEI_NAME', 'LOC_UNIT_LUOYUN_KUILEI_DESCRIPTION', 'TRAIT_UNIT_LUOYUN_KUILEI', BaseSightRange, BaseMoves, Combat, RangedCombat, Range, Bombard, Domain, FormationClass, Cost, 0, PromotionClass, AdvisorType, PurchaseYield, PseudoYieldType, ZoneOfControl, PrereqTech, PrereqCivic, StrategicResource, MandatoryObsoleteTech
	FROM Units WHERE UnitType = 'UNIT_CATAPULT';

INSERT INTO Units (UnitType, Name, Description, TraitType, BaseSightRange, BaseMoves, Combat, RangedCombat, Range, Bombard, Domain, FormationClass, Cost, Maintenance, PromotionClass, AdvisorType, PurchaseYield, PseudoYieldType, ZoneOfControl, PrereqTech, PrereqCivic, StrategicResource, MandatoryObsoleteTech)
	SELECT 'UNIT_LUOYUN_LINGZHOU', 'LOC_UNIT_LUOYUN_LINGZHOU_NAME', 'LOC_UNIT_LUOYUN_LINGZHOU_DESCRIPTION', 'TRAIT_UNIT_LUOYUN_LINGZHOU', BaseSightRange, BaseMoves, Combat, RangedCombat, Range, Bombard, Domain, FormationClass, Cost, Maintenance, PromotionClass, AdvisorType, PurchaseYield, PseudoYieldType, ZoneOfControl, 'TECH_BUTTRESS', PrereqCivic, StrategicResource, MandatoryObsoleteTech
	FROM Units WHERE UnitType = 'UNIT_CARAVEL';

INSERT INTO UnitReplaces (CivUniqueUnitType, ReplacesUnitType) VALUES
	('UNIT_LUOYUN_YUJIAN', 'UNIT_WARRIOR'),
	('UNIT_LUOYUN_TIHUN', 'UNIT_SCOUT'),
	('UNIT_LUOYUN_QIANLANG', 'UNIT_HORSEMAN'),
	('UNIT_LUOYUN_SHIJIN', 'UNIT_KNIGHT'),
	('UNIT_LUOYUN_KUILEI', 'UNIT_CATAPULT'),
	('UNIT_LUOYUN_LINGZHOU', 'UNIT_CARAVEL');

-- 升级去向、AI 用法、标签都沿用被替代的单位
INSERT INTO UnitUpgrades (Unit, UpgradeUnit) SELECT 'UNIT_LUOYUN_YUJIAN', UpgradeUnit FROM UnitUpgrades WHERE Unit = 'UNIT_WARRIOR';
INSERT INTO UnitAiInfos (UnitType, AiType) SELECT 'UNIT_LUOYUN_YUJIAN', AiType FROM UnitAiInfos WHERE UnitType = 'UNIT_WARRIOR';
INSERT INTO TypeTags (Type, Tag) SELECT 'UNIT_LUOYUN_YUJIAN', Tag FROM TypeTags WHERE Type = 'UNIT_WARRIOR';
INSERT INTO UnitUpgrades (Unit, UpgradeUnit) SELECT 'UNIT_LUOYUN_TIHUN', UpgradeUnit FROM UnitUpgrades WHERE Unit = 'UNIT_SCOUT';
INSERT INTO UnitAiInfos (UnitType, AiType) SELECT 'UNIT_LUOYUN_TIHUN', AiType FROM UnitAiInfos WHERE UnitType = 'UNIT_SCOUT';
INSERT INTO TypeTags (Type, Tag) SELECT 'UNIT_LUOYUN_TIHUN', Tag FROM TypeTags WHERE Type = 'UNIT_SCOUT';
INSERT INTO UnitUpgrades (Unit, UpgradeUnit) SELECT 'UNIT_LUOYUN_QIANLANG', UpgradeUnit FROM UnitUpgrades WHERE Unit = 'UNIT_HORSEMAN';
INSERT INTO UnitAiInfos (UnitType, AiType) SELECT 'UNIT_LUOYUN_QIANLANG', AiType FROM UnitAiInfos WHERE UnitType = 'UNIT_HORSEMAN';
INSERT INTO TypeTags (Type, Tag) SELECT 'UNIT_LUOYUN_QIANLANG', Tag FROM TypeTags WHERE Type = 'UNIT_HORSEMAN';
INSERT INTO UnitUpgrades (Unit, UpgradeUnit) SELECT 'UNIT_LUOYUN_SHIJIN', UpgradeUnit FROM UnitUpgrades WHERE Unit = 'UNIT_KNIGHT';
INSERT INTO UnitAiInfos (UnitType, AiType) SELECT 'UNIT_LUOYUN_SHIJIN', AiType FROM UnitAiInfos WHERE UnitType = 'UNIT_KNIGHT';
INSERT INTO TypeTags (Type, Tag) SELECT 'UNIT_LUOYUN_SHIJIN', Tag FROM TypeTags WHERE Type = 'UNIT_KNIGHT';
INSERT INTO UnitUpgrades (Unit, UpgradeUnit) SELECT 'UNIT_LUOYUN_KUILEI', UpgradeUnit FROM UnitUpgrades WHERE Unit = 'UNIT_CATAPULT';
INSERT INTO UnitAiInfos (UnitType, AiType) SELECT 'UNIT_LUOYUN_KUILEI', AiType FROM UnitAiInfos WHERE UnitType = 'UNIT_CATAPULT';
INSERT INTO TypeTags (Type, Tag) SELECT 'UNIT_LUOYUN_KUILEI', Tag FROM TypeTags WHERE Type = 'UNIT_CATAPULT';
INSERT INTO UnitUpgrades (Unit, UpgradeUnit) SELECT 'UNIT_LUOYUN_LINGZHOU', UpgradeUnit FROM UnitUpgrades WHERE Unit = 'UNIT_CARAVEL';
INSERT INTO UnitAiInfos (UnitType, AiType) SELECT 'UNIT_LUOYUN_LINGZHOU', AiType FROM UnitAiInfos WHERE UnitType = 'UNIT_CARAVEL';
INSERT INTO TypeTags (Type, Tag) SELECT 'UNIT_LUOYUN_LINGZHOU', Tag FROM TypeTags WHERE Type = 'UNIT_CARAVEL';

---------------------------------------------------------------- 能力
INSERT INTO Tags (Tag, Vocabulary) VALUES
	('CLASS_LUOYUN_YUJIAN', 'ABILITY_CLASS'),
	('CLASS_LUOYUN_TIHUN', 'ABILITY_CLASS'),
	('CLASS_LUOYUN_QIANLANG', 'ABILITY_CLASS'),
	('CLASS_LUOYUN_SHIJIN', 'ABILITY_CLASS'),
	('CLASS_LUOYUN_KUILEI', 'ABILITY_CLASS'),
	('CLASS_LUOYUN_LINGZHOU', 'ABILITY_CLASS');
INSERT INTO TypeTags (Type, Tag) VALUES
	('UNIT_LUOYUN_YUJIAN', 'CLASS_LUOYUN_YUJIAN'),
	('ABILITY_LUOYUN_YUJIAN', 'CLASS_LUOYUN_YUJIAN'),
	('UNIT_LUOYUN_TIHUN', 'CLASS_LUOYUN_TIHUN'),
	('ABILITY_LUOYUN_TIHUN', 'CLASS_LUOYUN_TIHUN'),
	('UNIT_LUOYUN_QIANLANG', 'CLASS_LUOYUN_QIANLANG'),
	('ABILITY_LUOYUN_QIANLANG', 'CLASS_LUOYUN_QIANLANG'),
	('UNIT_LUOYUN_SHIJIN', 'CLASS_LUOYUN_SHIJIN'),
	('ABILITY_LUOYUN_SHIJIN', 'CLASS_LUOYUN_SHIJIN'),
	('UNIT_LUOYUN_KUILEI', 'CLASS_LUOYUN_KUILEI'),
	('ABILITY_LUOYUN_KUILEI', 'CLASS_LUOYUN_KUILEI'),
	('UNIT_LUOYUN_LINGZHOU', 'CLASS_LUOYUN_LINGZHOU'),
	('ABILITY_LUOYUN_LINGZHOU', 'CLASS_LUOYUN_LINGZHOU'),
	('ABILITY_LUOYUN_LVLUO', 'CLASS_LUOYUN_QIANLANG');
-- 吕洛默认关闭，由 Lua 只给第一个千浪修士打开。神风舟的能力只有说明，效果在 Lua。
INSERT INTO UnitAbilities (UnitAbilityType, Name, Description, Inactive) VALUES
	('ABILITY_LUOYUN_YUJIAN', 'LOC_ABILITY_LUOYUN_YUJIAN_NAME', 'LOC_ABILITY_LUOYUN_YUJIAN_DESCRIPTION', 0),
	('ABILITY_LUOYUN_TIHUN', 'LOC_ABILITY_LUOYUN_TIHUN_NAME', 'LOC_ABILITY_LUOYUN_TIHUN_DESCRIPTION', 0),
	('ABILITY_LUOYUN_QIANLANG', 'LOC_ABILITY_LUOYUN_QIANLANG_NAME', 'LOC_ABILITY_LUOYUN_QIANLANG_DESCRIPTION', 0),
	('ABILITY_LUOYUN_SHIJIN', 'LOC_ABILITY_LUOYUN_SHIJIN_NAME', 'LOC_ABILITY_LUOYUN_SHIJIN_DESCRIPTION', 0),
	('ABILITY_LUOYUN_KUILEI', 'LOC_ABILITY_LUOYUN_KUILEI_NAME', 'LOC_ABILITY_LUOYUN_KUILEI_DESCRIPTION', 0),
	('ABILITY_LUOYUN_LINGZHOU', 'LOC_ABILITY_LUOYUN_LINGZHOU_NAME', 'LOC_ABILITY_LUOYUN_LINGZHOU_DESCRIPTION', 0),
	('ABILITY_LUOYUN_LVLUO', 'LOC_ABILITY_LUOYUN_LVLUO_NAME', 'LOC_ABILITY_LUOYUN_LVLUO_DESCRIPTION', 1);

INSERT INTO Requirements (RequirementId, RequirementType) VALUES ('LYZ_REQ_OPPONENT_BARBARIAN', 'REQUIREMENT_OPPONENT_IS_BARBARIAN');
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES ('LYZ_SET_OPPONENT_BARBARIAN', 'REQUIREMENTSET_TEST_ALL');
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES ('LYZ_SET_OPPONENT_BARBARIAN', 'LYZ_REQ_OPPONENT_BARBARIAN');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
	('LYZ_UNIT_IGNORE_TERRAIN', 'MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_TERRAIN_COST', NULL),
	('LYZ_UNIT_IGNORE_ZOC', 'MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_ZOC', NULL),
	('LYZ_UNIT_IGNORE_RIVERS', 'MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_RIVERS', NULL),
	('LYZ_UNIT_IGNORE_SHORES', 'MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_SHORES', NULL),
	('LYZ_UNIT_IGNORE_CLIFFS', 'MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_CLIFF_WALLS', NULL),
	('LYZ_QIANLANG_ATTACK_AND_MOVE', 'MODIFIER_PLAYER_UNIT_ADJUST_ATTACK_AND_MOVE', NULL),
	('LYZ_KUILEI_MOVE_AND_ATTACK', 'MODIFIER_PLAYER_UNIT_ADJUST_MOVE_AND_ATTACK', NULL),
	('LYZ_TIHUN_BARBARIAN', 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH', 'LYZ_SET_OPPONENT_BARBARIAN'),
	('LYZ_LVLUO_STRENGTH', 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH', NULL);
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
	('LYZ_UNIT_IGNORE_TERRAIN', 'Ignore', '1'),
	('LYZ_UNIT_IGNORE_TERRAIN', 'Type', 'ALL'),
	('LYZ_UNIT_IGNORE_ZOC', 'Ignore', '1'),
	('LYZ_UNIT_IGNORE_RIVERS', 'Ignore', '1'),
	('LYZ_UNIT_IGNORE_SHORES', 'Ignore', '1'),
	('LYZ_UNIT_IGNORE_CLIFFS', 'Ignore', '1'),
	('LYZ_QIANLANG_ATTACK_AND_MOVE', 'CanMove', '1'),
	('LYZ_KUILEI_MOVE_AND_ATTACK', 'CanAttack', '1'),
	('LYZ_TIHUN_BARBARIAN', 'Amount', '12'),
	('LYZ_LVLUO_STRENGTH', 'Amount', '5');
INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId) VALUES
	-- 御剑飞行：丘陵、树林、河流、登陆、悬崖都不拖慢，过河和登陆攻击也不减战斗力。韩立、曲魂、第二元婴共用（见 LYZ_HanLi.sql）
	('ABILITY_LUOYUN_YUJIAN', 'LYZ_UNIT_IGNORE_TERRAIN'),
	('ABILITY_LUOYUN_YUJIAN', 'LYZ_UNIT_IGNORE_RIVERS'),
	('ABILITY_LUOYUN_YUJIAN', 'LYZ_UNIT_IGNORE_SHORES'),
	('ABILITY_LUOYUN_YUJIAN', 'LYZ_UNIT_IGNORE_CLIFFS'),
	('ABILITY_LUOYUN_TIHUN', 'LYZ_TIHUN_BARBARIAN'),
	('ABILITY_LUOYUN_QIANLANG', 'LYZ_UNIT_IGNORE_TERRAIN'),
	('ABILITY_LUOYUN_QIANLANG', 'LYZ_UNIT_IGNORE_RIVERS'),
	('ABILITY_LUOYUN_QIANLANG', 'LYZ_QIANLANG_ATTACK_AND_MOVE'),
	('ABILITY_LUOYUN_SHIJIN', 'LYZ_UNIT_IGNORE_TERRAIN'),
	('ABILITY_LUOYUN_SHIJIN', 'LYZ_UNIT_IGNORE_ZOC'),
	('ABILITY_LUOYUN_KUILEI', 'LYZ_KUILEI_MOVE_AND_ATTACK'),
	('ABILITY_LUOYUN_LVLUO', 'LYZ_LVLUO_STRENGTH');
INSERT INTO ModifierStrings (ModifierId, Context, Text) VALUES
	('LYZ_TIHUN_BARBARIAN', 'Preview', 'LOC_LUOYUN_PREVIEW_TIHUN'),
	('LYZ_LVLUO_STRENGTH', 'Preview', 'LOC_LUOYUN_PREVIEW_LVLUO');

---------------------------------------------------------------- 同门故交：慕沛灵、辛如音
-- 由 Lua 负责：把第一个建造者 / 军事工程师换成她们；次数用完时换成留守版；万一还是没了就在首都补回。
-- 不可造不可买：CanTrain = 0，没有 PurchaseYield。
-- 不被俘：CanRetreatWhenCaptured = 1（伟人也是这个标记），并且不写 UnitCaptures 的行，所以没有「俘虏后变成什么」。
-- 留守版不挂特性：界面按特性列特色单位，挂了会把同一个人列两遍。CanTrain = 0，别的文明也造不了。
-- 留守版：改良设施全部标成只能维修（ValidRepairOnly），也不能修路。
--   2026-12-30 车主实测：0 次的单位修不了，所以给 1 次；维修不花次数。她若拿这 1 次去砍树会消失，由脚本处理。
INSERT INTO Types (Type, Kind) VALUES
	('UNIT_LUOYUN_MUPEILING', 'KIND_UNIT'),
	('UNIT_LUOYUN_MUPEILING_LIUSHOU', 'KIND_UNIT'),
	('UNIT_LUOYUN_XINRUYIN', 'KIND_UNIT'),
	('UNIT_LUOYUN_XINRUYIN_LIUSHOU', 'KIND_UNIT');
INSERT INTO Units (UnitType, Name, Description, TraitType, BuildCharges, CanTrain, Maintenance, CanRetreatWhenCaptured, BaseSightRange, BaseMoves, Combat, Domain, FormationClass, Cost, CanCapture, AdvisorType, PseudoYieldType, ZoneOfControl)
	SELECT 'UNIT_LUOYUN_MUPEILING', 'LOC_UNIT_LUOYUN_MUPEILING_NAME', 'LOC_UNIT_LUOYUN_MUPEILING_DESCRIPTION', 'TRAIT_UNIT_LUOYUN_MUPEILING', 4, 0, 0, 1, BaseSightRange, BaseMoves, Combat, Domain, FormationClass, Cost, CanCapture, AdvisorType, PseudoYieldType, ZoneOfControl
	FROM Units WHERE UnitType = 'UNIT_BUILDER';
INSERT INTO UnitAiInfos (UnitType, AiType) SELECT 'UNIT_LUOYUN_MUPEILING', AiType FROM UnitAiInfos WHERE UnitType = 'UNIT_BUILDER';
INSERT INTO TypeTags (Type, Tag) SELECT 'UNIT_LUOYUN_MUPEILING', Tag FROM TypeTags WHERE Type = 'UNIT_BUILDER';
INSERT INTO Units (UnitType, Name, Description, TraitType, BuildCharges, CanTrain, Maintenance, CanRetreatWhenCaptured, BaseSightRange, BaseMoves, Combat, Domain, FormationClass, Cost, CanCapture, AdvisorType, PseudoYieldType, ZoneOfControl)
	SELECT 'UNIT_LUOYUN_MUPEILING_LIUSHOU', 'LOC_UNIT_LUOYUN_MUPEILING_LIUSHOU_NAME', 'LOC_UNIT_LUOYUN_MUPEILING_LIUSHOU_DESCRIPTION', NULL, 1, 0, 0, 1, BaseSightRange, BaseMoves, Combat, Domain, FormationClass, Cost, CanCapture, AdvisorType, PseudoYieldType, ZoneOfControl
	FROM Units WHERE UnitType = 'UNIT_BUILDER';
INSERT INTO UnitAiInfos (UnitType, AiType) SELECT 'UNIT_LUOYUN_MUPEILING_LIUSHOU', AiType FROM UnitAiInfos WHERE UnitType = 'UNIT_BUILDER';
INSERT INTO TypeTags (Type, Tag) SELECT 'UNIT_LUOYUN_MUPEILING_LIUSHOU', Tag FROM TypeTags WHERE Type = 'UNIT_BUILDER';
INSERT INTO Units (UnitType, Name, Description, TraitType, BuildCharges, CanTrain, Maintenance, CanRetreatWhenCaptured, BaseSightRange, BaseMoves, Combat, Domain, FormationClass, Cost, CanCapture, AdvisorType, PseudoYieldType, ZoneOfControl)
	SELECT 'UNIT_LUOYUN_XINRUYIN', 'LOC_UNIT_LUOYUN_XINRUYIN_NAME', 'LOC_UNIT_LUOYUN_XINRUYIN_DESCRIPTION', 'TRAIT_UNIT_LUOYUN_XINRUYIN', BuildCharges + 1, 0, 0, 1, BaseSightRange, BaseMoves, Combat, Domain, FormationClass, Cost, CanCapture, AdvisorType, PseudoYieldType, ZoneOfControl
	FROM Units WHERE UnitType = 'UNIT_MILITARY_ENGINEER';
INSERT INTO UnitAiInfos (UnitType, AiType) SELECT 'UNIT_LUOYUN_XINRUYIN', AiType FROM UnitAiInfos WHERE UnitType = 'UNIT_MILITARY_ENGINEER';
INSERT INTO TypeTags (Type, Tag) SELECT 'UNIT_LUOYUN_XINRUYIN', Tag FROM TypeTags WHERE Type = 'UNIT_MILITARY_ENGINEER';
INSERT INTO Units (UnitType, Name, Description, TraitType, BuildCharges, CanTrain, Maintenance, CanRetreatWhenCaptured, BaseSightRange, BaseMoves, Combat, Domain, FormationClass, Cost, CanCapture, AdvisorType, PseudoYieldType, ZoneOfControl)
	SELECT 'UNIT_LUOYUN_XINRUYIN_LIUSHOU', 'LOC_UNIT_LUOYUN_XINRUYIN_LIUSHOU_NAME', 'LOC_UNIT_LUOYUN_XINRUYIN_LIUSHOU_DESCRIPTION', NULL, 1, 0, 0, 1, BaseSightRange, BaseMoves, Combat, Domain, FormationClass, Cost, CanCapture, AdvisorType, PseudoYieldType, ZoneOfControl
	FROM Units WHERE UnitType = 'UNIT_MILITARY_ENGINEER';
INSERT INTO UnitAiInfos (UnitType, AiType) SELECT 'UNIT_LUOYUN_XINRUYIN_LIUSHOU', AiType FROM UnitAiInfos WHERE UnitType = 'UNIT_MILITARY_ENGINEER';
INSERT INTO TypeTags (Type, Tag) SELECT 'UNIT_LUOYUN_XINRUYIN_LIUSHOU', Tag FROM TypeTags WHERE Type = 'UNIT_MILITARY_ENGINEER';
-- 能造的改良设施、道路和原单位一样；别家的特色改良有特性限制，抄过来也造不了。VERIFY：两张表的列名
INSERT INTO Improvement_ValidBuildUnits (ImprovementType, UnitType, ConsumesCharge, ValidRepairOnly)
	SELECT ImprovementType, 'UNIT_LUOYUN_MUPEILING', ConsumesCharge, ValidRepairOnly FROM Improvement_ValidBuildUnits WHERE UnitType = 'UNIT_BUILDER';
INSERT INTO Improvement_ValidBuildUnits (ImprovementType, UnitType, ConsumesCharge, ValidRepairOnly)
	SELECT ImprovementType, 'UNIT_LUOYUN_MUPEILING_LIUSHOU', 0, 1 FROM Improvement_ValidBuildUnits WHERE UnitType = 'UNIT_BUILDER';
INSERT INTO Route_ValidBuildUnits (RouteType, UnitType) SELECT RouteType, 'UNIT_LUOYUN_MUPEILING' FROM Route_ValidBuildUnits WHERE UnitType = 'UNIT_BUILDER';
INSERT INTO Improvement_ValidBuildUnits (ImprovementType, UnitType, ConsumesCharge, ValidRepairOnly)
	SELECT ImprovementType, 'UNIT_LUOYUN_XINRUYIN', ConsumesCharge, ValidRepairOnly FROM Improvement_ValidBuildUnits WHERE UnitType = 'UNIT_MILITARY_ENGINEER';
INSERT INTO Improvement_ValidBuildUnits (ImprovementType, UnitType, ConsumesCharge, ValidRepairOnly)
	SELECT ImprovementType, 'UNIT_LUOYUN_XINRUYIN_LIUSHOU', 0, 1 FROM Improvement_ValidBuildUnits WHERE UnitType = 'UNIT_MILITARY_ENGINEER';
INSERT INTO Route_ValidBuildUnits (RouteType, UnitType) SELECT RouteType, 'UNIT_LUOYUN_XINRUYIN' FROM Route_ValidBuildUnits WHERE UnitType = 'UNIT_MILITARY_ENGINEER';
-- 花次数加速水渠、水坝、运河、防洪堤：在 LYZ_XinRuyin_Charges.sql
