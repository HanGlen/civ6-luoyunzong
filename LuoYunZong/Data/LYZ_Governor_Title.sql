-- 短头衔。单独一个动作：列名不对也只是显示成红衣主教的短头衔
UPDATE Governors SET ShortTitle = 'LOC_GOVERNOR_LUOYUN_NANGONGWAN_SHORT_NAME' WHERE GovernorType = 'GOVERNOR_LUOYUN_NANGONGWAN';
