-- 玩家颜色。Colors / PlayerColors 在颜色库，要走 UpdateColors，不能和 UpdateDatabase 的文件写在一起，所以单独成文件。
INSERT INTO Colors (Type, Color) VALUES
	('COLOR_LUOYUN_QING', '22,82,76,255'),
	('COLOR_LUOYUN_YUE',  '232,228,204,255');

INSERT INTO PlayerColors
	(Type, Usage, PrimaryColor, SecondaryColor, Alt1PrimaryColor, Alt1SecondaryColor, Alt2PrimaryColor, Alt2SecondaryColor, Alt3PrimaryColor, Alt3SecondaryColor)
VALUES
	('LEADER_HANLI', 'Unique', 'COLOR_LUOYUN_QING', 'COLOR_LUOYUN_YUE', 'COLOR_LUOYUN_YUE', 'COLOR_LUOYUN_QING',
	 'COLOR_STANDARD_GREEN_DK', 'COLOR_STANDARD_YELLOW_LT', 'COLOR_STANDARD_WHITE_LT', 'COLOR_STANDARD_GREEN_MD');
