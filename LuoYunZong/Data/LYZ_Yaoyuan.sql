-- 药园每城限一座（车主 2026-12-29 定）。原版高尔夫球场同一开关。单独一个动作，列名不对只丢这个限制。
UPDATE Improvements SET OnePerCity = 1 WHERE ImprovementType = 'IMPROVEMENT_LUOYUN_YAOYUAN';
