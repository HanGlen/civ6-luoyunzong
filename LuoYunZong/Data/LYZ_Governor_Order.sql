-- 南宫婉排到总督面板最前（车主 2026-12-29 定）。面板按表里的行序列总督；行号重排后仍是 1 到 N 连着的。
-- 单独一个动作：不成也只是排在最后。
UPDATE Governors SET rowid = rowid + 1000;
UPDATE Governors SET rowid = (SELECT COUNT(*) FROM Governors AS G WHERE G.rowid <= Governors.rowid AND G.GovernorType <> 'GOVERNOR_LUOYUN_NANGONGWAN') + 1
	WHERE GovernorType <> 'GOVERNOR_LUOYUN_NANGONGWAN';
UPDATE Governors SET rowid = 1 WHERE GovernorType = 'GOVERNOR_LUOYUN_NANGONGWAN';
