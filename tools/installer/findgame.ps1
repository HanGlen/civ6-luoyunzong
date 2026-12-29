# 从 Steam 的记录里找《文明 6》装在哪
function Find-Game {
	$roots = @()
	foreach ($k in 'HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'HKLM:\SOFTWARE\Valve\Steam') {
		try { $p = Get-ItemProperty $k; foreach ($n in 'SteamPath', 'InstallPath') { if ($p.$n) { $roots += $p.$n } } } catch {}
	}
	$libs = @($roots)
	foreach ($r in $roots) {
		$vdf = Join-Path $r 'steamapps\libraryfolders.vdf'
		if (Test-Path -LiteralPath $vdf) { foreach ($m in [regex]::Matches([IO.File]::ReadAllText($vdf), '"path"\s+"([^"]+)"')) { $libs += $m.Groups[1].Value.Replace('\\', '\') } }
	}
	foreach ($l in ($libs | Select-Object -Unique)) {
		$g = Join-Path $l "steamapps\common\Sid Meier's Civilization VI"
		if (Test-Path -LiteralPath $g) { return $g }
	}
	return $null
}
