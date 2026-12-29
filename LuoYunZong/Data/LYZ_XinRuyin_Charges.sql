-- 辛如音花次数加速水渠、水坝、运河、防洪堤：照抄军事工程师
-- VERIFY：两张表的表名列名都没核对过，所以单独放一个文件、单独一个 modinfo 动作。写错时只有这一项不生效。
INSERT INTO District_BuildChargeProductions (DistrictType, UnitType, PercentProductionPerCharge)
	SELECT DistrictType, 'UNIT_LUOYUN_XINRUYIN', PercentProductionPerCharge FROM District_BuildChargeProductions WHERE UnitType = 'UNIT_MILITARY_ENGINEER';
INSERT INTO Building_BuildChargeProductions (BuildingType, UnitType, PercentProductionPerCharge)
	SELECT BuildingType, 'UNIT_LUOYUN_XINRUYIN', PercentProductionPerCharge FROM Building_BuildChargeProductions WHERE UnitType = 'UNIT_MILITARY_ENGINEER';
