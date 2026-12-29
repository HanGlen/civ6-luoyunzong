# 把《文明 6》的日志和游戏生成的数据库打成一个 zip 放在「收集日志.bat」旁边，方便查问题。不联网。
param([string]$GameDir, [string]$UserDir, [string]$OutDir, [switch]$NoPause)
$ErrorActionPreference = 'Stop'
$name = "Sid Meier's Civilization VI"
$from = if ($UserDir) { @($UserDir) } else { @((Join-Path ([Environment]::GetFolderPath('MyDocuments')) "My Games\$name"), (Join-Path $env:LOCALAPPDATA "Firaxis Games\$name")) }
if (-not $OutDir) { $OutDir = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path) }
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('lyzlog_' + [guid]::NewGuid().ToString('N')); [void](New-Item -ItemType Directory $tmp)
$i = 0; $n = 0
foreach ($f in $from) {
	$i++
	foreach ($s in @(@('Logs', '*.log'), @('Logs', '*.csv'), @('Cache', 'Debug*.sqlite'), @('Mods\LuoYunZong', '*.modinfo'), @('Mods\LuoYunZong', '*.dep'), @('Mods\LuoYunZong\ArtDefs', '*.artdef'))) {
		$d = Join-Path $f $s[0]; if (-not (Test-Path -LiteralPath $d)) { continue }
		foreach ($x in Get-ChildItem -LiteralPath $d -Filter $s[1]) {
			if ($x.Extension -eq '.csv' -and $x.Length -gt 2MB) { continue }
			$to = Join-Path $tmp (Join-Path "$i" ($s[0] -replace '[\\/]', '_')); [void](New-Item -ItemType Directory -Force $to)
			try { Copy-Item -LiteralPath $x.FullName $to; $n++ } catch {}
		}
	}
}
# 顺带抄几份游戏界面脚本和领袖、建筑的外观表，对照着改显示问题用
. (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'findgame.ps1')
if (-not $GameDir) { $GameDir = Find-Game }
if ($GameDir -and (Test-Path -LiteralPath $GameDir)) {
	$want = '^(LoadScreen|DiplomacyActionView.*|LeaderScene|GovernorPanel.*|LeaderFallback.*|PlayerSetupLogic|CivilizationIcon|HistoricMoments)\.(lua|xml)$|^(Leaders|FallbackLeaders|Buildings|Improvements|Districts|Cities)\.artdef$|\.dep$'
	foreach ($x in Get-ChildItem -LiteralPath $GameDir -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $want -and $_.Length -lt 8MB }) {
		$rel = $x.DirectoryName.Substring($GameDir.Length).Trim('\', '/') -replace '[\\/]', '_'
		$to = Join-Path $tmp (Join-Path 'game' $rel); [void](New-Item -ItemType Directory -Force $to)
		try { Copy-Item -LiteralPath $x.FullName $to } catch {}
	}
}
$rec = Join-Path (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)) '安装记录.txt'; if (Test-Path -LiteralPath $rec) { Copy-Item -LiteralPath $rec $tmp }
if ($n) {
	$zip = Join-Path $OutDir '落云宗日志.zip'; if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip }
	Compress-Archive -Path (Join-Path $tmp '*') -DestinationPath $zip
	Write-Host "收集了 $n 个文件，就在这个文件夹里：落云宗日志.zip。" -ForegroundColor Green
} else { Write-Host '没找到日志。请先进一次游戏、开一局，退出后再收集。' -ForegroundColor Yellow }
Remove-Item -LiteralPath $tmp -Recurse -Force
if (-not $NoPause) { Read-Host '按回车关闭' | Out-Null }
