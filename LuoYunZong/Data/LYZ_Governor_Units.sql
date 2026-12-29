-- 南宫婉第一级。要在单位都载入之后：名单从已有单位里挑。
---------------------------------------------------------------- 掩月仙子：信仰买平民（8 折）和陆地战斗单位（原价）
INSERT INTO Tags (Tag, Vocabulary) VALUES
	('CLASS_LUOYUN_CIVILIAN', 'ABILITY_CLASS'),
	('CLASS_LUOYUN_LAND_COMBAT', 'ABILITY_CLASS');
-- 名单：本来就能用金币买的。传教士等宗教单位不在内；带特性的只收自己的。
INSERT INTO TypeTags (Type, Tag)
	SELECT UnitType, 'CLASS_LUOYUN_CIVILIAN' FROM Units
	WHERE FormationClass = 'FORMATION_CLASS_CIVILIAN' AND CanTrain = 1 AND PurchaseYield = 'YIELD_GOLD' AND TraitType IS NULL;
INSERT INTO TypeTags (Type, Tag)
	SELECT UnitType, 'CLASS_LUOYUN_LAND_COMBAT' FROM Units
	WHERE FormationClass = 'FORMATION_CLASS_LAND_COMBAT' AND CanTrain = 1 AND PurchaseYield = 'YIELD_GOLD' AND (TraitType IS NULL OR TraitType LIKE 'TRAIT_UNIT_LUOYUN_%');
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
	('LYZ_NGW_FAITH_CIVILIAN', 'MODIFIER_PLAYER_CITIES_ENABLE_UNIT_FAITH_PURCHASE', NULL),
	('LYZ_NGW_FAITH_LAND_COMBAT', 'MODIFIER_PLAYER_CITIES_ENABLE_UNIT_FAITH_PURCHASE', NULL);
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
	('LYZ_NGW_FAITH_CIVILIAN', 'Tag', 'CLASS_LUOYUN_CIVILIAN'),
	('LYZ_NGW_FAITH_LAND_COMBAT', 'Tag', 'CLASS_LUOYUN_LAND_COMBAT');
-- 折扣一个单位一条。原版的折扣不分金币和信仰，所以金币买也会便宜。
INSERT INTO Modifiers (ModifierId, ModifierType)
	SELECT 'LYZ_NGW_DISCOUNT_' || Type, 'MODIFIER_PLAYER_CITIES_ADJUST_UNIT_PURCHASE_COST' FROM TypeTags WHERE Tag = 'CLASS_LUOYUN_CIVILIAN';
INSERT INTO ModifierArguments (ModifierId, Name, Value)
	SELECT 'LYZ_NGW_DISCOUNT_' || Type, 'UnitType', Type FROM TypeTags WHERE Tag = 'CLASS_LUOYUN_CIVILIAN';
INSERT INTO ModifierArguments (ModifierId, Name, Value)
	SELECT 'LYZ_NGW_DISCOUNT_' || Type, 'Amount', '20' FROM TypeTags WHERE Tag = 'CLASS_LUOYUN_CIVILIAN';
INSERT INTO GovernorPromotionModifiers (GovernorPromotionType, ModifierId) VALUES
	('GOVERNOR_PROMOTION_LUOYUN_NGW_YANYUE', 'LYZ_NGW_FAITH_CIVILIAN'),
	('GOVERNOR_PROMOTION_LUOYUN_NGW_YANYUE', 'LYZ_NGW_FAITH_LAND_COMBAT');
INSERT INTO GovernorPromotionModifiers (GovernorPromotionType, ModifierId)
	SELECT 'GOVERNOR_PROMOTION_LUOYUN_NGW_YANYUE', ModifierId FROM Modifiers WHERE ModifierId LIKE 'LYZ_NGW_DISCOUNT_%';
