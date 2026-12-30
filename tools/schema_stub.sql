-- 检查用的最小表结构，凭对文明 6 数据库的了解重建，不是游戏文件，也没有拿游戏文件核对过。
-- 只给 tools/check_mod.py 用，不随 mod 发布。通过检查只说明写法自洽，不说明游戏里能用。
-- 游戏内数据、选人界面、颜色、图标在游戏里是四个库，这里放在一起检查。

CREATE TABLE Types (
	Type NOT NULL,
	Hash,
	Kind NOT NULL,
	PRIMARY KEY (Type)
);
CREATE TABLE Traits (
	TraitType NOT NULL REFERENCES Types(Type),
	Name NOT NULL,
	Description,
	InternalOnly DEFAULT 0,
	PRIMARY KEY (TraitType)
);
CREATE TABLE Civilizations (
	CivilizationType NOT NULL REFERENCES Types(Type),
	Name NOT NULL,
	Description NOT NULL,
	Adjective NOT NULL,
	StartingCivilizationLevelType NOT NULL,
	RandomCityNameDepth DEFAULT 1,
	Ethnicity,
	PRIMARY KEY (CivilizationType)
);
CREATE TABLE Leaders (
	LeaderType NOT NULL REFERENCES Types(Type),
	Name NOT NULL,
	OperationList,
	IsBarbarianLeader DEFAULT 0,
	InheritFrom,
	SceneLayers DEFAULT 0,
	Sex DEFAULT 'Male',
	SameSexPercentage DEFAULT 0,
	PRIMARY KEY (LeaderType)
);
CREATE TABLE CivilizationLeaders (
	CivilizationType NOT NULL REFERENCES Civilizations(CivilizationType),
	LeaderType NOT NULL REFERENCES Leaders(LeaderType),
	CapitalName NOT NULL,
	PRIMARY KEY (CivilizationType,LeaderType)
);
CREATE TABLE LeaderQuotes (
	LeaderType NOT NULL REFERENCES Leaders(LeaderType),
	Quote NOT NULL,
	QuoteAudio,
	PRIMARY KEY (LeaderType)
);
CREATE TABLE LoadingInfo (
	LeaderType NOT NULL REFERENCES Leaders(LeaderType),
	ForegroundImage,
	BackgroundImage,
	EraText,
	LeaderText,
	PlayDawnOfManAudio DEFAULT 0,
	PRIMARY KEY (LeaderType)
);
CREATE TABLE DiplomacyInfo (
	Type NOT NULL,
	BackgroundImage,
	PRIMARY KEY (Type)
);
CREATE TABLE CivilizationTraits (
	CivilizationType NOT NULL REFERENCES Civilizations(CivilizationType),
	TraitType NOT NULL REFERENCES Traits(TraitType),
	PRIMARY KEY (CivilizationType,TraitType)
);
CREATE TABLE LeaderTraits (
	LeaderType NOT NULL REFERENCES Leaders(LeaderType),
	TraitType NOT NULL REFERENCES Traits(TraitType),
	PRIMARY KEY (LeaderType,TraitType)
);
CREATE TABLE StartBiasTerrains (
	CivilizationType NOT NULL REFERENCES Civilizations(CivilizationType),
	TerrainType NOT NULL,
	Tier NOT NULL,
	PRIMARY KEY (CivilizationType,TerrainType)
);
CREATE TABLE Agendas (
	AgendaType NOT NULL,
	Name NOT NULL,
	Description NOT NULL,
	OperationList,
	PRIMARY KEY (AgendaType)
);
CREATE TABLE AgendaTraits (
	AgendaType NOT NULL REFERENCES Agendas(AgendaType),
	TraitType NOT NULL REFERENCES Traits(TraitType),
	PRIMARY KEY (AgendaType,TraitType)
);
CREATE TABLE HistoricalAgendas (
	LeaderType NOT NULL REFERENCES Leaders(LeaderType),
	AgendaType NOT NULL REFERENCES Agendas(AgendaType),
	PRIMARY KEY (LeaderType,AgendaType)
);
CREATE TABLE CityNames (
	ID,
	CivilizationType NOT NULL REFERENCES Civilizations(CivilizationType),
	LeaderType,
	CityName NOT NULL,
	SortIndex DEFAULT 0,
	PRIMARY KEY (CivilizationType,CityName)
);
CREATE TABLE CivilizationCitizenNames (
	CivilizationType NOT NULL REFERENCES Civilizations(CivilizationType),
	CitizenName NOT NULL,
	Female DEFAULT 0,
	Modern DEFAULT 0,
	PRIMARY KEY (CivilizationType,CitizenName)
);
CREATE TABLE DynamicModifiers (
	ModifierType NOT NULL REFERENCES Types(Type),
	CollectionType NOT NULL,
	EffectType NOT NULL,
	PRIMARY KEY (ModifierType)
);
CREATE TABLE RequirementSets (
	RequirementSetId NOT NULL,
	RequirementSetType NOT NULL,
	PRIMARY KEY (RequirementSetId)
);
CREATE TABLE Requirements (
	RequirementId NOT NULL,
	RequirementType NOT NULL,
	Likeliness DEFAULT 0,
	Impact DEFAULT 0,
	Inverse DEFAULT 0,
	Reverse DEFAULT 0,
	Persistent DEFAULT 0,
	ProgressWeight DEFAULT 1,
	Triggered DEFAULT 0,
	PRIMARY KEY (RequirementId)
);
CREATE TABLE RequirementArguments (
	RequirementId NOT NULL REFERENCES Requirements(RequirementId),
	Name NOT NULL,
	Type DEFAULT 'ARGTYPE_IDENTITY',
	Value NOT NULL,
	Extra,
	SecondExtra,
	PRIMARY KEY (RequirementId,Name)
);
CREATE TABLE RequirementSetRequirements (
	RequirementSetId NOT NULL REFERENCES RequirementSets(RequirementSetId),
	RequirementId NOT NULL REFERENCES Requirements(RequirementId),
	PRIMARY KEY (RequirementSetId,RequirementId)
);
CREATE TABLE Modifiers (
	ModifierId NOT NULL,
	ModifierType NOT NULL REFERENCES DynamicModifiers(ModifierType),
	RunOnce DEFAULT 0,
	NewOnly DEFAULT 0,
	Permanent DEFAULT 0,
	Repeatable DEFAULT 0,
	OwnerRequirementSetId REFERENCES RequirementSets(RequirementSetId),
	SubjectRequirementSetId REFERENCES RequirementSets(RequirementSetId),
	OwnerStackLimit,
	SubjectStackLimit,
	PRIMARY KEY (ModifierId)
);
CREATE TABLE ModifierArguments (
	ModifierId NOT NULL REFERENCES Modifiers(ModifierId),
	Name NOT NULL,
	Type DEFAULT 'ARGTYPE_IDENTITY',
	Value NOT NULL,
	Extra,
	SecondExtra,
	PRIMARY KEY (ModifierId,Name)
);
CREATE TABLE ModifierStrings (
	ModifierId NOT NULL REFERENCES Modifiers(ModifierId),
	Context NOT NULL,
	Text NOT NULL,
	PRIMARY KEY (ModifierId,Context)
);
CREATE TABLE TraitModifiers (
	TraitType NOT NULL REFERENCES Traits(TraitType),
	ModifierId NOT NULL REFERENCES Modifiers(ModifierId),
	PRIMARY KEY (TraitType,ModifierId)
);
CREATE TABLE Districts (
	DistrictType NOT NULL REFERENCES Types(Type),
	Name NOT NULL,
	PrereqTech,
	PrereqCivic,
	Coast DEFAULT 0,
	Description,
	Cost DEFAULT 0,
	RequiresPlacement NOT NULL,
	RequiresPopulation DEFAULT 1,
	NoAdjacentCity NOT NULL,
	CityCenter DEFAULT 0,
	Aqueduct NOT NULL,
	InternalOnly NOT NULL,
	ZOC DEFAULT 0,
	FreeEmbark DEFAULT 0,
	HitPoints DEFAULT 0,
	CaptureRemovesBuildings NOT NULL,
	CaptureRemovesCityDefenses NOT NULL,
	PlunderType NOT NULL,
	PlunderAmount DEFAULT 0,
	TradeEmbark DEFAULT 0,
	MilitaryDomain NOT NULL,
	CostProgressionModel DEFAULT 'NO_COST_PROGRESSION',
	CostProgressionParam1 DEFAULT 0,
	TraitType REFERENCES Traits(TraitType),
	Appeal DEFAULT 0,
	Housing DEFAULT 0,
	Entertainment DEFAULT 0,
	OnePerCity DEFAULT 1,
	AllowsHolyCity DEFAULT 0,
	Maintenance DEFAULT 0,
	AirSlots DEFAULT 0,
	CitizenSlots,
	TravelTime DEFAULT -1,
	CityStrengthModifier DEFAULT 0,
	AdjacentToLand DEFAULT 0,
	CanAttack DEFAULT 0,
	AdvisorType,
	CaptureRemovesDistrict DEFAULT 0,
	MaxPerPlayer DEFAULT -1,
	PRIMARY KEY (DistrictType)
);
CREATE TABLE DistrictReplaces (
	CivUniqueDistrictType NOT NULL REFERENCES Districts(DistrictType),
	ReplacesDistrictType NOT NULL REFERENCES Districts(DistrictType),
	PRIMARY KEY (CivUniqueDistrictType)
);
CREATE TABLE District_GreatPersonPoints (
	DistrictType NOT NULL REFERENCES Districts(DistrictType),
	GreatPersonClassType NOT NULL,
	PointsPerTurn NOT NULL,
	PRIMARY KEY (DistrictType,GreatPersonClassType)
);
CREATE TABLE District_CitizenYieldChanges (
	DistrictType NOT NULL REFERENCES Districts(DistrictType),
	YieldType NOT NULL,
	YieldChange NOT NULL,
	PRIMARY KEY (DistrictType,YieldType)
);
CREATE TABLE District_TradeRouteYields (
	DistrictType NOT NULL REFERENCES Districts(DistrictType),
	YieldType NOT NULL,
	YieldChangeAsOrigin DEFAULT 0,
	YieldChangeAsDomesticDestination DEFAULT 0,
	YieldChangeAsInternationalDestination DEFAULT 0,
	PRIMARY KEY (DistrictType,YieldType)
);
CREATE TABLE BuildingModifiers (
	BuildingType TEXT NOT NULL,
	ModifierId TEXT NOT NULL,
	PRIMARY KEY (BuildingType, ModifierId)
);
CREATE TABLE DistrictModifiers (
	DistrictType NOT NULL REFERENCES Districts(DistrictType),
	ModifierId NOT NULL REFERENCES Modifiers(ModifierId),
	PRIMARY KEY (DistrictType,ModifierId)
);
CREATE TABLE Buildings (
	BuildingType NOT NULL REFERENCES Types(Type),
	Name NOT NULL,
	PrereqTech,
	PrereqCivic,
	Cost NOT NULL,
	MaxPlayerInstances DEFAULT -1,
	MaxWorldInstances DEFAULT -1,
	Capital DEFAULT 0,
	PrereqDistrict REFERENCES Districts(DistrictType),
	AdjacentDistrict,
	Description,
	RequiresPlacement DEFAULT 0,
	PurchaseYield,
	IsWonder DEFAULT 0,
	TraitType REFERENCES Traits(TraitType),
	Maintenance DEFAULT 0,
	InternalOnly DEFAULT 0,
	MustPurchase DEFAULT 0,
	EnabledByReligion DEFAULT 0,
	Housing DEFAULT 0,
	Entertainment DEFAULT 0,
	PRIMARY KEY (BuildingType)
);
CREATE TABLE Building_YieldChanges (
	BuildingType NOT NULL REFERENCES Buildings(BuildingType),
	YieldType NOT NULL,
	YieldChange NOT NULL,
	PRIMARY KEY (BuildingType,YieldType)
);
CREATE TABLE Building_YieldsPerEra (
	BuildingType NOT NULL REFERENCES Buildings(BuildingType),
	YieldType NOT NULL,
	YieldChange NOT NULL,
	PRIMARY KEY (BuildingType,YieldType)
);
CREATE TABLE Improvements (
	ImprovementType NOT NULL REFERENCES Types(Type),
	Name NOT NULL,
	Description,
	BarbarianCamp DEFAULT 0,
	Buildable DEFAULT 0,
	RemoveOnEntry DEFAULT 0,
	PlunderType NOT NULL,
	PlunderAmount DEFAULT 0,
	Icon NOT NULL,
	TraitType REFERENCES Traits(TraitType),
	Housing DEFAULT 0,
	OnePerCity DEFAULT 0,
	Domain DEFAULT 'DOMAIN_LAND',
	PrereqTech,
	PrereqCivic,
	PRIMARY KEY (ImprovementType)
);
CREATE TABLE Improvement_ValidTerrains (
	ImprovementType NOT NULL REFERENCES Improvements(ImprovementType),
	TerrainType NOT NULL,
	PrereqTech,
	PrereqCivic,
	PRIMARY KEY (ImprovementType,TerrainType)
);
CREATE TABLE Improvement_ValidBuildUnits (
	ImprovementType NOT NULL REFERENCES Improvements(ImprovementType),
	UnitType NOT NULL REFERENCES Units(UnitType),
	ConsumesCharge DEFAULT 1,
	ValidRepairOnly DEFAULT 0,
	PRIMARY KEY (ImprovementType,UnitType)
);
CREATE TABLE Improvement_YieldChanges (
	ImprovementType NOT NULL REFERENCES Improvements(ImprovementType),
	YieldType NOT NULL,
	YieldChange NOT NULL,
	PRIMARY KEY (ImprovementType,YieldType)
);
CREATE TABLE Adjacency_YieldChanges (
	ID NOT NULL,
	Description NOT NULL,
	YieldType NOT NULL,
	YieldChange DEFAULT 0,
	TilesRequired DEFAULT 1,
	OtherDistrictAdjacent DEFAULT 0,
	AdjacentSeaResource DEFAULT 0,
	AdjacentTerrain,
	AdjacentFeature,
	AdjacentRiver DEFAULT 0,
	AdjacentWonder DEFAULT 0,
	AdjacentNaturalWonder DEFAULT 0,
	AdjacentImprovement REFERENCES Improvements(ImprovementType),
	AdjacentDistrict REFERENCES Districts(DistrictType),
	PrereqCivic,
	PrereqTech,
	ObsoleteCivic,
	ObsoleteTech,
	AdjacentResource DEFAULT 0,
	AdjacentResourceClass DEFAULT 'NO_RESOURCECLASS',
	Self DEFAULT 0,
	PRIMARY KEY (ID)
);
CREATE TABLE District_Adjacencies (
	DistrictType NOT NULL REFERENCES Districts(DistrictType),
	YieldChangeId NOT NULL REFERENCES Adjacency_YieldChanges(ID),
	PRIMARY KEY (DistrictType,YieldChangeId)
);
CREATE TABLE Improvement_Adjacencies (
	ImprovementType NOT NULL REFERENCES Improvements(ImprovementType),
	YieldChangeId NOT NULL REFERENCES Adjacency_YieldChanges(ID),
	PRIMARY KEY (ImprovementType,YieldChangeId)
);
CREATE TABLE Routes (
	RouteType NOT NULL,
	Name NOT NULL,
	PRIMARY KEY (RouteType)
);
CREATE TABLE Route_ValidBuildUnits (
	RouteType NOT NULL REFERENCES Routes(RouteType),
	UnitType NOT NULL REFERENCES Units(UnitType),
	PRIMARY KEY (RouteType,UnitType)
);
CREATE TABLE UnitPromotionClasses (
	PromotionClassType NOT NULL REFERENCES Types(Type),
	Name NOT NULL,
	PRIMARY KEY (PromotionClassType)
);
CREATE TABLE Units (
	UnitType NOT NULL REFERENCES Types(Type),
	Name NOT NULL,
	BaseSightRange NOT NULL,
	BaseMoves NOT NULL,
	Combat DEFAULT 0,
	RangedCombat DEFAULT 0,
	Range DEFAULT 0,
	Bombard DEFAULT 0,
	Domain NOT NULL,
	FormationClass NOT NULL,
	Cost NOT NULL,
	PopulationCost,
	FoundCity DEFAULT 0,
	BuildCharges DEFAULT 0,
	Description,
	CanCapture DEFAULT 1,
	CanRetreatWhenCaptured DEFAULT 0,
	TraitType REFERENCES Traits(TraitType),
	AllowBarbarians DEFAULT 0,
	PromotionClass REFERENCES UnitPromotionClasses(PromotionClassType),
	CanTrain DEFAULT 1,
	Maintenance DEFAULT 0,
	AdvisorType,
	PurchaseYield,
	PseudoYieldType,
	ZoneOfControl DEFAULT 0,
	PrereqTech,
	PrereqCivic,
	StrategicResource,
	MandatoryObsoleteTech,
	PRIMARY KEY (UnitType)
);
CREATE TABLE Units_XP2 (
	UnitType NOT NULL REFERENCES Units(UnitType),
	ResourceMaintenanceAmount DEFAULT 0,
	ResourceCost DEFAULT 0,
	ResourceMaintenanceType,
	TourismBomb DEFAULT 0,
	CanEarnExperience DEFAULT 1,
	TourismBombPossible DEFAULT 0,
	CanFormMilitaryFormation DEFAULT 1,
	MajorCivOnly DEFAULT 0,
	CanCauseDisasters DEFAULT 0,
	CanSacrificeUnits DEFAULT 0,
	PRIMARY KEY (UnitType)
);
CREATE TABLE UnitReplaces (
	CivUniqueUnitType NOT NULL REFERENCES Units(UnitType),
	ReplacesUnitType NOT NULL REFERENCES Units(UnitType),
	PRIMARY KEY (CivUniqueUnitType)
);
CREATE TABLE UnitUpgrades (
	Unit NOT NULL REFERENCES Units(UnitType),
	UpgradeUnit NOT NULL REFERENCES Units(UnitType),
	PRIMARY KEY (Unit)
);
CREATE TABLE UnitAiInfos (
	UnitType NOT NULL REFERENCES Units(UnitType),
	AiType NOT NULL,
	PRIMARY KEY (UnitType,AiType)
);
CREATE TABLE Tags (
	Tag NOT NULL,
	Vocabulary NOT NULL,
	PRIMARY KEY (Tag)
);
CREATE TABLE TypeTags (
	Type NOT NULL REFERENCES Types(Type),
	Tag NOT NULL REFERENCES Tags(Tag),
	PRIMARY KEY (Type,Tag)
);
CREATE TABLE UnitAbilities (
	UnitAbilityType NOT NULL REFERENCES Types(Type),
	Name,
	Description,
	Inactive DEFAULT 0,
	ShowFloatTextWhenEarned DEFAULT 0,
	Permanent DEFAULT 1,
	PRIMARY KEY (UnitAbilityType)
);
CREATE TABLE UnitAbilityModifiers (
	UnitAbilityType NOT NULL REFERENCES UnitAbilities(UnitAbilityType),
	ModifierId NOT NULL REFERENCES Modifiers(ModifierId),
	PRIMARY KEY (UnitAbilityType,ModifierId)
);
CREATE TABLE UnitPromotions (
	UnitPromotionType NOT NULL REFERENCES Types(Type),
	Name NOT NULL,
	Description NOT NULL,
	Level NOT NULL,
	Specialization,
	"Column" NOT NULL,
	PromotionClass REFERENCES UnitPromotionClasses(PromotionClassType),
	PRIMARY KEY (UnitPromotionType)
);
CREATE TABLE UnitPromotionPrereqs (
	UnitPromotion NOT NULL REFERENCES UnitPromotions(UnitPromotionType),
	PrereqUnitPromotion NOT NULL REFERENCES UnitPromotions(UnitPromotionType),
	PRIMARY KEY (UnitPromotion,PrereqUnitPromotion)
);
CREATE TABLE UnitPromotionModifiers (
	UnitPromotionType NOT NULL REFERENCES UnitPromotions(UnitPromotionType),
	ModifierId NOT NULL REFERENCES Modifiers(ModifierId),
	PRIMARY KEY (UnitPromotionType,ModifierId)
);
CREATE TABLE Governors (
	GovernorType NOT NULL REFERENCES Types(Type),
	Name NOT NULL,
	Description NOT NULL,
	IdentityPressure NOT NULL,
	Title NOT NULL,
	ShortTitle NOT NULL,
	TransitionStrength NOT NULL,
	AssignCityState DEFAULT 0,
	Image NOT NULL,
	PortraitImage NOT NULL,
	PortraitImageSelected NOT NULL,
	TraitType REFERENCES Traits(TraitType),
	PRIMARY KEY (GovernorType)
);
CREATE TABLE GovernorPromotions (
	GovernorPromotionType NOT NULL REFERENCES Types(Type),
	Name NOT NULL,
	Description NOT NULL,
	Level NOT NULL,
	"Column" NOT NULL,
	BaseAbility DEFAULT 0,
	PRIMARY KEY (GovernorPromotionType)
);
CREATE TABLE GovernorPromotionSets (
	GovernorType NOT NULL REFERENCES Governors(GovernorType),
	GovernorPromotion NOT NULL REFERENCES GovernorPromotions(GovernorPromotionType),
	PRIMARY KEY (GovernorType,GovernorPromotion)
);
CREATE TABLE GovernorPromotionPrereqs (
	GovernorPromotionType NOT NULL REFERENCES GovernorPromotions(GovernorPromotionType),
	PrereqGovernorPromotion NOT NULL REFERENCES GovernorPromotions(GovernorPromotionType),
	PRIMARY KEY (GovernorPromotionType,PrereqGovernorPromotion)
);
CREATE TABLE GovernorPromotionModifiers (
	GovernorPromotionType NOT NULL REFERENCES GovernorPromotions(GovernorPromotionType),
	ModifierId NOT NULL REFERENCES Modifiers(ModifierId),
	PRIMARY KEY (GovernorPromotionType,ModifierId)
);
CREATE TABLE Players (
	Domain NOT NULL,
	CivilizationType NOT NULL,
	LeaderType NOT NULL,
	CivilizationName NOT NULL,
	CivilizationIcon NOT NULL,
	LeaderName NOT NULL,
	LeaderIcon NOT NULL,
	CivilizationAbilityName,
	CivilizationAbilityDescription,
	CivilizationAbilityIcon,
	LeaderAbilityName,
	LeaderAbilityDescription,
	LeaderAbilityIcon,
	Portrait,
	PortraitBackground,
	PRIMARY KEY (Domain,CivilizationType,LeaderType)
);
CREATE TABLE PlayerItems (
	Domain NOT NULL,
	CivilizationType NOT NULL,
	LeaderType NOT NULL,
	Type NOT NULL,
	Icon NOT NULL,
	Name NOT NULL,
	Description NOT NULL,
	SortIndex DEFAULT 0,
	PRIMARY KEY (Domain,CivilizationType,LeaderType,Type)
);
CREATE TABLE Colors (
	Type NOT NULL,
	Color NOT NULL,
	PRIMARY KEY (Type)
);
CREATE TABLE PlayerColors (
	Type NOT NULL,
	Usage NOT NULL,
	PrimaryColor NOT NULL,
	SecondaryColor NOT NULL,
	Alt1PrimaryColor,
	Alt1SecondaryColor,
	Alt2PrimaryColor,
	Alt2SecondaryColor,
	Alt3PrimaryColor,
	Alt3SecondaryColor,
	PRIMARY KEY (Type)
);
CREATE TABLE IconTextureAtlases (
	Name NOT NULL,
	Baseline DEFAULT 0,
	IconSize NOT NULL,
	IconsPerRow DEFAULT 1,
	IconsPerColumn DEFAULT 1,
	Filename NOT NULL,
	PRIMARY KEY (Name,IconSize)
);
CREATE TABLE IconDefinitions (
	Name NOT NULL,
	Atlas NOT NULL,
	"Index" DEFAULT 0,
	PRIMARY KEY (Name)
);

-- 原版 ID 白名单：只收 mod 引用到的
-- 这两张表的表名列名没核对过
CREATE TABLE District_BuildChargeProductions (
	DistrictType NOT NULL REFERENCES Districts(DistrictType),
	UnitType NOT NULL REFERENCES Units(UnitType),
	PercentProductionPerCharge NOT NULL,
	PRIMARY KEY (DistrictType,UnitType)
);
CREATE TABLE Building_BuildChargeProductions (
	BuildingType NOT NULL REFERENCES Buildings(BuildingType),
	UnitType NOT NULL REFERENCES Units(UnitType),
	PercentProductionPerCharge NOT NULL,
	PRIMARY KEY (BuildingType,UnitType)
);
CREATE TABLE _Vanilla (Kind TEXT, Id TEXT PRIMARY KEY);
INSERT INTO _Vanilla (Kind, Id) VALUES
	('Collection', 'COLLECTION_OWNER'),
	('Collection', 'COLLECTION_PLAYER_UNITS'),
	('Collection', 'COLLECTION_ALL_UNITS'),
	('Collection', 'COLLECTION_PLAYER_CITIES'),
	('Effect', 'EFFECT_GRANT_HEAL_AFTER_ACTION'),
	('Effect', 'EFFECT_ADJUST_PLAYER_STRENGTH_MODIFIER'),
	('Effect', 'EFFECT_ADJUST_UNIT_MOVEMENT'),
	('Effect', 'EFFECT_ENABLE_BUILDING_FAITH_PURCHASE'),
	('Effect', 'EFFECT_ADJUST_ALL_BUILDINGS_PURCHASE_COST'),
	('Requirement', 'REQUIREMENT_OPPONENT_IS_BARBARIAN'),
	('Requirement', 'REQUIREMENT_PLOT_DISTRICT_TYPE_MATCHES'), -- 2026-12-29 在玩家导出的真实数据库里查到
	('Requirement', 'REQUIREMENT_GAME_ERA_ATLEAST_EXPANSION'),
	('Requirement', 'REQUIREMENT_PLOT_ADJACENT_TO_OWNER'),
	('Requirement', 'REQUIREMENT_PLOT_ADJACENT_TO_OWNER_AT_WAR'),
	('Requirement', 'REQUIREMENT_PLAYER_IS_ATTACKING'),
	('Requirement', 'REQUIREMENT_PLOT_ADJACENT_FRIENDLY_UNIT_TYPE_MATCHES'),
	('Requirement', 'REQUIREMENT_PLOT_IMPROVEMENT_TYPE_MATCHES'),
	('Tech', 'TECH_BUTTRESS'),
	('Color', 'COLOR_STANDARD_GREEN_DK'),
	('Color', 'COLOR_STANDARD_YELLOW_LT'),
	('Color', 'COLOR_STANDARD_WHITE_LT'),
	('Color', 'COLOR_STANDARD_GREEN_MD');

-- 原版数据样本：只够让 INSERT ... SELECT 有行可抄；数值除百科查到的以外是占位
INSERT INTO Types (Type, Kind) VALUES
	('MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH', 'KIND_MODIFIER'),
	('MODIFIER_UNIT_ADJUST_BASE_COMBAT_STRENGTH', 'KIND_MODIFIER'),
	('MODIFIER_UNIT_ADJUST_NUM_ATTACKS', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_GRANT_RELIC', 'KIND_MODIFIER'),
	('MODIFIER_CITY_PLOT_YIELDS_ADJUST_PLOT_YIELD', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_CITIES_ENABLE_UNIT_FAITH_PURCHASE', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_CITIES_ADJUST_UNIT_PURCHASE_COST', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_UNIT_ADJUST_PARADROP_ABILITY', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_ZOC', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_UNIT_ADJUST_MOVEMENT', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_CLIFF_WALLS', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_SHORES', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_RIVERS', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_TERRAIN_COST', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_UNIT_ADJUST_ATTACK_AND_MOVE', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_UNIT_ADJUST_MOVE_AND_ATTACK', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_UNIT_ADJUST_HIDDEN_VISIBILITY', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_UNIT_ADJUST_SIGHT', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_UNIT_ADJUST_NO_REDUCTION_DAMAGE', 'KIND_MODIFIER'),
	('MODIFIER_PLAYER_UNIT_ADJUST_HEAL_FROM_COMBAT', 'KIND_MODIFIER'),
	('UNIT_SCOUT', 'KIND_UNIT'),
	('UNIT_WARRIOR', 'KIND_UNIT'),
	('UNIT_SWORDSMAN', 'KIND_UNIT'),
	('UNIT_HORSEMAN', 'KIND_UNIT'),
	('UNIT_KNIGHT', 'KIND_UNIT'),
	('UNIT_CATAPULT', 'KIND_UNIT'),
	('UNIT_CARAVEL', 'KIND_UNIT'),
	('UNIT_BUILDER', 'KIND_UNIT'),
	('UNIT_MILITARY_ENGINEER', 'KIND_UNIT'),
	('UNIT_SETTLER', 'KIND_UNIT'),
	('UNIT_RANGER', 'KIND_UNIT'),
	('UNIT_COURSER', 'KIND_UNIT'),
	('UNIT_CUIRASSIER', 'KIND_UNIT'),
	('UNIT_BOMBARD', 'KIND_UNIT'),
	('UNIT_IRONCLAD', 'KIND_UNIT'),
	('DISTRICT_HOLY_SITE', 'KIND_DISTRICT'),
	('DISTRICT_CITY_CENTER', 'KIND_DISTRICT'),
	('DISTRICT_CAMPUS', 'KIND_DISTRICT'),
	('IMPROVEMENT_FARM', 'KIND_IMPROVEMENT'),
	('IMPROVEMENT_PLANTATION', 'KIND_IMPROVEMENT'),
	('IMPROVEMENT_LUMBER_MILL', 'KIND_IMPROVEMENT'),
	('IMPROVEMENT_FORT', 'KIND_IMPROVEMENT'),
	('PROMOTION_CLASS_RECON', 'KIND_PROMOTION_CLASS'),
	('PROMOTION_CLASS_MELEE', 'KIND_PROMOTION_CLASS'),
	('PROMOTION_CLASS_LIGHT_CAVALRY', 'KIND_PROMOTION_CLASS'),
	('PROMOTION_CLASS_HEAVY_CAVALRY', 'KIND_PROMOTION_CLASS'),
	('PROMOTION_CLASS_SIEGE', 'KIND_PROMOTION_CLASS'),
	('PROMOTION_CLASS_NAVAL_MELEE', 'KIND_PROMOTION_CLASS'),
	('BUILDING_SHRINE', 'KIND_BUILDING'),
	('BUILDING_LIBRARY', 'KIND_BUILDING'),
	('GOVERNOR_THE_CARDINAL', 'KIND_GOVERNOR'),
	('LEADER_DEFAULT', 'KIND_LEADER');
INSERT INTO DynamicModifiers (ModifierType, CollectionType, EffectType) VALUES
	('MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH', 'VANILLA', 'VANILLA'),
	('MODIFIER_UNIT_ADJUST_BASE_COMBAT_STRENGTH', 'VANILLA', 'VANILLA'),
	('MODIFIER_UNIT_ADJUST_NUM_ATTACKS', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_GRANT_RELIC', 'VANILLA', 'VANILLA'),
	('MODIFIER_CITY_PLOT_YIELDS_ADJUST_PLOT_YIELD', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_CITIES_ENABLE_UNIT_FAITH_PURCHASE', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_CITIES_ADJUST_UNIT_PURCHASE_COST', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_UNIT_ADJUST_PARADROP_ABILITY', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_ZOC', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_UNIT_ADJUST_MOVEMENT', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_CLIFF_WALLS', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_SHORES', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_RIVERS', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_TERRAIN_COST', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_UNIT_ADJUST_ATTACK_AND_MOVE', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_UNIT_ADJUST_MOVE_AND_ATTACK', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_UNIT_ADJUST_HIDDEN_VISIBILITY', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_UNIT_ADJUST_SIGHT', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_UNIT_ADJUST_NO_REDUCTION_DAMAGE', 'VANILLA', 'VANILLA'),
	('MODIFIER_PLAYER_UNIT_ADJUST_HEAL_FROM_COMBAT', 'VANILLA', 'VANILLA');
INSERT INTO UnitPromotionClasses (PromotionClassType, Name) VALUES
	('PROMOTION_CLASS_RECON', 'x'),
	('PROMOTION_CLASS_MELEE', 'x'),
	('PROMOTION_CLASS_LIGHT_CAVALRY', 'x'),
	('PROMOTION_CLASS_HEAVY_CAVALRY', 'x'),
	('PROMOTION_CLASS_SIEGE', 'x'),
	('PROMOTION_CLASS_NAVAL_MELEE', 'x');
INSERT INTO Units (UnitType, Name, BaseSightRange, BaseMoves, Combat, Bombard, Domain, FormationClass, PromotionClass, StrategicResource, Cost, PurchaseYield, BuildCharges, CanCapture) VALUES
	('UNIT_SCOUT', 'x', 2, 3, 10, 0, 'DOMAIN_LAND', 'FORMATION_CLASS_LAND_COMBAT', 'PROMOTION_CLASS_RECON', NULL, 50, 'YIELD_GOLD', 0, 1),
	('UNIT_WARRIOR', 'x', 2, 2, 20, 0, 'DOMAIN_LAND', 'FORMATION_CLASS_LAND_COMBAT', 'PROMOTION_CLASS_MELEE', NULL, 50, 'YIELD_GOLD', 0, 1),
	('UNIT_SWORDSMAN', 'x', 2, 2, 35, 0, 'DOMAIN_LAND', 'FORMATION_CLASS_LAND_COMBAT', 'PROMOTION_CLASS_MELEE', 'RESOURCE_IRON', 50, 'YIELD_GOLD', 0, 1),
	('UNIT_HORSEMAN', 'x', 2, 4, 36, 0, 'DOMAIN_LAND', 'FORMATION_CLASS_LAND_COMBAT', 'PROMOTION_CLASS_LIGHT_CAVALRY', 'RESOURCE_HORSES', 50, 'YIELD_GOLD', 0, 1),
	('UNIT_KNIGHT', 'x', 2, 4, 50, 0, 'DOMAIN_LAND', 'FORMATION_CLASS_LAND_COMBAT', 'PROMOTION_CLASS_HEAVY_CAVALRY', 'RESOURCE_IRON', 50, 'YIELD_GOLD', 0, 1),
	('UNIT_CATAPULT', 'x', 2, 2, 25, 35, 'DOMAIN_LAND', 'FORMATION_CLASS_LAND_COMBAT', 'PROMOTION_CLASS_SIEGE', NULL, 50, 'YIELD_GOLD', 0, 1),
	('UNIT_CARAVEL', 'x', 2, 4, 55, 0, 'DOMAIN_SEA', 'FORMATION_CLASS_NAVAL', 'PROMOTION_CLASS_NAVAL_MELEE', NULL, 50, 'YIELD_GOLD', 0, 1),
	('UNIT_BUILDER', 'x', 2, 2, 0, 0, 'DOMAIN_LAND', 'FORMATION_CLASS_CIVILIAN', NULL, NULL, 50, 'YIELD_GOLD', 3, 0),
	('UNIT_MILITARY_ENGINEER', 'x', 2, 2, 0, 0, 'DOMAIN_LAND', 'FORMATION_CLASS_SUPPORT', NULL, NULL, 50, 'YIELD_GOLD', 2, 0),
	('UNIT_SETTLER', 'x', 2, 2, 0, 0, 'DOMAIN_LAND', 'FORMATION_CLASS_CIVILIAN', NULL, NULL, 50, 'YIELD_GOLD', 0, 0),
	('UNIT_RANGER', 'x', 2, 4, 60, 0, 'DOMAIN_LAND', 'FORMATION_CLASS_LAND_COMBAT', NULL, NULL, 50, 'YIELD_GOLD', 0, 1),
	('UNIT_COURSER', 'x', 2, 4, 60, 0, 'DOMAIN_LAND', 'FORMATION_CLASS_LAND_COMBAT', NULL, NULL, 50, 'YIELD_GOLD', 0, 1),
	('UNIT_CUIRASSIER', 'x', 2, 4, 60, 0, 'DOMAIN_LAND', 'FORMATION_CLASS_LAND_COMBAT', NULL, NULL, 50, 'YIELD_GOLD', 0, 1),
	('UNIT_BOMBARD', 'x', 2, 4, 60, 0, 'DOMAIN_LAND', 'FORMATION_CLASS_LAND_COMBAT', NULL, NULL, 50, 'YIELD_GOLD', 0, 1),
	('UNIT_IRONCLAD', 'x', 2, 4, 60, 0, 'DOMAIN_SEA', 'FORMATION_CLASS_NAVAL', NULL, NULL, 50, 'YIELD_GOLD', 0, 1);
INSERT INTO UnitUpgrades (Unit, UpgradeUnit) VALUES
	('UNIT_SCOUT', 'UNIT_RANGER'),
	('UNIT_WARRIOR', 'UNIT_SWORDSMAN'),
	('UNIT_HORSEMAN', 'UNIT_COURSER'),
	('UNIT_KNIGHT', 'UNIT_CUIRASSIER'),
	('UNIT_CATAPULT', 'UNIT_BOMBARD'),
	('UNIT_CARAVEL', 'UNIT_IRONCLAD');
INSERT INTO UnitAiInfos (UnitType, AiType) VALUES
	('UNIT_SCOUT', 'UNITTYPE_X'),
	('UNIT_WARRIOR', 'UNITTYPE_X'),
	('UNIT_SWORDSMAN', 'UNITTYPE_X'),
	('UNIT_HORSEMAN', 'UNITTYPE_X'),
	('UNIT_KNIGHT', 'UNITTYPE_X'),
	('UNIT_CATAPULT', 'UNITTYPE_X'),
	('UNIT_CARAVEL', 'UNITTYPE_X'),
	('UNIT_BUILDER', 'UNITTYPE_X'),
	('UNIT_MILITARY_ENGINEER', 'UNITTYPE_X');
INSERT INTO Tags (Tag, Vocabulary) VALUES
	('CLASS_VANILLA', 'ABILITY_CLASS');
INSERT INTO TypeTags (Type, Tag) VALUES
	('UNIT_SCOUT', 'CLASS_VANILLA'),
	('UNIT_WARRIOR', 'CLASS_VANILLA'),
	('UNIT_SWORDSMAN', 'CLASS_VANILLA'),
	('UNIT_HORSEMAN', 'CLASS_VANILLA'),
	('UNIT_KNIGHT', 'CLASS_VANILLA'),
	('UNIT_CATAPULT', 'CLASS_VANILLA'),
	('UNIT_CARAVEL', 'CLASS_VANILLA'),
	('UNIT_BUILDER', 'CLASS_VANILLA'),
	('UNIT_MILITARY_ENGINEER', 'CLASS_VANILLA');
INSERT INTO Districts (DistrictType, Name, Cost, RequiresPlacement, NoAdjacentCity, Aqueduct, InternalOnly, CaptureRemovesBuildings, CaptureRemovesCityDefenses, PlunderType, MilitaryDomain) VALUES
	('DISTRICT_HOLY_SITE', 'x', 54, 1, 0, 0, 0, 0, 0, 'NO_PLUNDER', 'NO_DOMAIN'),
	('DISTRICT_CITY_CENTER', 'x', 54, 1, 0, 0, 0, 0, 0, 'NO_PLUNDER', 'NO_DOMAIN'),
	('DISTRICT_CAMPUS', 'x', 54, 1, 0, 0, 0, 0, 0, 'NO_PLUNDER', 'NO_DOMAIN');
INSERT INTO Buildings (BuildingType, Name, Cost, PrereqDistrict, PurchaseYield) VALUES
	('BUILDING_SHRINE', 'x', 70, 'DISTRICT_HOLY_SITE', 'YIELD_GOLD'),
	('BUILDING_LIBRARY', 'x', 90, 'DISTRICT_CAMPUS', 'YIELD_GOLD');
INSERT INTO Improvements (ImprovementType, Name, PlunderType, Icon) VALUES
	('IMPROVEMENT_FARM', 'x', 'PLUNDER_HEAL', 'x'),
	('IMPROVEMENT_PLANTATION', 'x', 'PLUNDER_HEAL', 'x'),
	('IMPROVEMENT_LUMBER_MILL', 'x', 'PLUNDER_HEAL', 'x'),
	('IMPROVEMENT_FORT', 'x', 'PLUNDER_HEAL', 'x');
INSERT INTO Improvement_ValidBuildUnits (ImprovementType, UnitType) VALUES
	('IMPROVEMENT_FARM', 'UNIT_BUILDER'),
	('IMPROVEMENT_PLANTATION', 'UNIT_BUILDER'),
	('IMPROVEMENT_LUMBER_MILL', 'UNIT_BUILDER'),
	('IMPROVEMENT_FORT', 'UNIT_MILITARY_ENGINEER');
INSERT INTO Routes (RouteType, Name) VALUES
	('ROUTE_RAILROAD', 'x');
INSERT INTO District_BuildChargeProductions (DistrictType, UnitType, PercentProductionPerCharge) VALUES -- 样例行，只为走通照抄
	('DISTRICT_CAMPUS', 'UNIT_MILITARY_ENGINEER', 20);
INSERT INTO Building_BuildChargeProductions (BuildingType, UnitType, PercentProductionPerCharge) VALUES
	('BUILDING_LIBRARY', 'UNIT_MILITARY_ENGINEER', 20);
INSERT INTO Route_ValidBuildUnits (RouteType, UnitType) VALUES
	('ROUTE_RAILROAD', 'UNIT_MILITARY_ENGINEER');
INSERT INTO Adjacency_YieldChanges (ID, Description, YieldType, YieldChange, TilesRequired, AdjacentTerrain) VALUES
	('Sample_Mountain', 'x', 'YIELD_FAITH', 1, 1, 'TERRAIN_GRASS_MOUNTAIN'),
	('Sample_Other', 'x', 'YIELD_FAITH', 2, 1, NULL);
INSERT INTO District_Adjacencies (DistrictType, YieldChangeId) VALUES
	('DISTRICT_HOLY_SITE', 'Sample_Mountain'),
	('DISTRICT_HOLY_SITE', 'Sample_Other');
INSERT INTO Governors (GovernorType, Name, Description, IdentityPressure, Title, ShortTitle, TransitionStrength, Image, PortraitImage, PortraitImageSelected) VALUES
	('GOVERNOR_THE_CARDINAL', 'x', 'x', 8, 'x', 'x', 100, 'x', 'x', 'x');
INSERT INTO IconDefinitions (Name, Atlas) VALUES
	('ICON_UNIT_BUILDER', 'x'),
	('ICON_UNIT_BUILDER_PORTRAIT', 'x'),
	('ICON_UNIT_MILITARY_ENGINEER', 'x'),
	('ICON_UNIT_MILITARY_ENGINEER_PORTRAIT', 'x');

CREATE TABLE MomentIllustrations (
	MomentIllustrationType NOT NULL, MomentDataType NOT NULL, GameDataType NOT NULL, Texture NOT NULL,
	PRIMARY KEY (MomentIllustrationType, MomentDataType, GameDataType)
);
INSERT INTO MomentIllustrations VALUES
	('a', 'a', 'BUILDING_X', 'x'), ('b', 'b', 'DISTRICT_X', 'x'), ('c', 'c', 'IMPROVEMENT_X', 'x'), ('d', 'd', 'GOVERNOR_X', 'x');
CREATE TABLE GlobalParameters (Name NOT NULL PRIMARY KEY, Value NOT NULL);
CREATE TABLE Moments (MomentType NOT NULL PRIMARY KEY, EraScore);
INSERT INTO Moments VALUES ('MOMENT_UNIT_CREATED_FIRST_UNIQUE', 4);

CREATE TABLE Eras (EraType TEXT PRIMARY KEY, ChronologyIndex INTEGER NOT NULL);
INSERT INTO Eras (EraType, ChronologyIndex) VALUES
	('ERA_ANCIENT', 1),
	('ERA_CLASSICAL', 2),
	('ERA_MEDIEVAL', 3),
	('ERA_RENAISSANCE', 4),
	('ERA_INDUSTRIAL', 5),
	('ERA_MODERN', 6),
	('ERA_ATOMIC', 7),
	('ERA_INFORMATION', 8),
	('ERA_FUTURE', 9);
