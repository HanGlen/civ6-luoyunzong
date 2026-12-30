# 试订阅版：把手动装的那份挪到备份，再核对 Steam 下载的那份全不全。不删任何东西，不联网。
param([string]$GameDir, [string]$UserDir, [switch]$NoPause)
$ErrorActionPreference = 'Stop'
$guid = '8f3b6c1e-52a7-4d0b-9e64-7c1d2ab9f035'
function Say($t, $c = 'Gray') { Write-Host $t -ForegroundColor $c }
function Done($n) { if (-not $NoPause) { Say ''; [void](Read-Host '按回车关闭') }; exit $n }
function Read-Files($dir) {
	$x = New-Object Xml.XmlDocument; $x.Load((Join-Path $dir 'LuoYunZong.modinfo'))
	return @($x.SelectNodes('/Mod/Files/File') | ForEach-Object { $_.InnerText.Trim() })
}
try {
	Say '落云宗 · 韩立  试订阅版' 'Cyan'; Say ''
	if (Get-Process -Name 'CivilizationVI*' -ErrorAction SilentlyContinue) { Say '《文明 6》正开着。请先退出游戏，再双击一次。' 'Red'; Done 1 }
	if (-not $UserDir) { $UserDir = Join-Path ([Environment]::GetFolderPath('MyDocuments')) "My Games\Sid Meier's Civilization VI" }
	$mod = Join-Path $UserDir 'Mods\LuoYunZong'
	if (Test-Path -LiteralPath $mod) {
		$info = Join-Path $mod 'LuoYunZong.modinfo'
		if (-not (Test-Path -LiteralPath $info) -or -not [IO.File]::ReadAllText($info).Contains($guid)) { Say "这个文件夹不像是我们的模组，没有动它：$mod" 'Red'; Done 1 }
		$bak = Join-Path $UserDir '落云宗备份'; [void](New-Item -ItemType Directory -Force $bak)
		$to = Join-Path $bak (Get-Date -Format 'yyyyMMdd_HHmmss_fff')
		Move-Item -LiteralPath $mod -Destination $to
		Say '第一步好了：手动装的那份已经挪走，没有删。' 'Green'; Say "备份在：$to"
	} else { Say '第一步好了：没有手动装的那份，不用清。' 'Green' }
	Say ''
	. (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'findgame.ps1')
	if (-not $GameDir) { $GameDir = Find-Game }
	if (-not $GameDir) { Say '没找到游戏装在哪，没法核对订阅的那份。直接订阅、进游戏试就行。' 'Yellow'; Done 0 }
	$apps = Split-Path -Parent (Split-Path -Parent $GameDir)
	$subs = @(Get-ChildItem -LiteralPath (Join-Path $apps 'workshop\content\289070') -Directory -ErrorAction SilentlyContinue | Where-Object {
		$i = Join-Path $_.FullName 'LuoYunZong.modinfo'; (Test-Path -LiteralPath $i) -and [IO.File]::ReadAllText($i).Contains($guid) })
	if (-not $subs.Count) { Say '第二步：去工坊页面点「订阅」，等 Steam 下载完，再双击我一次，我来核对。' 'Yellow'; Done 0 }
	if ($subs.Count -gt 1) { Say "订阅了 $($subs.Count) 份落云宗，编号：$(($subs | ForEach-Object { $_.Name }) -join '、')。请取消旧的，只留新的。" 'Red'; Done 1 }
	$sub = $subs[0].FullName; Say "工坊编号：$($subs[0].Name)"
	$files = Read-Files $sub
	$lost = @($files | Where-Object { -not (Test-Path -LiteralPath (Join-Path $sub $_)) })
	$all = @(Get-ChildItem -LiteralPath $sub -Recurse -File)
	$pic = @($all | Where-Object { $_.Extension -eq '.dds' }).Count
	$mb = [math]::Round(($all | Measure-Object Length -Sum).Sum / 1MB, 1)
	Say "订阅的那份：共 $($all.Count) 个文件，其中图片 $pic 张，$mb MB"
	if ($lost.Count) { Say "少了 $($lost.Count) 个文件，先别公开：" 'Red'; $lost | Select-Object -First 20 | ForEach-Object { Say "  $_" 'Red' }; Done 1 }
	if ($files -notcontains 'ArtDefs/Units.artdef') { Say '缺单位模型的设置，先别公开。多半是上传时选了试玩包里的那份。' 'Red'; Done 1 }
	Say '第二步好了：文件一个不少，图片和单位模型都在。' 'Green'
	Say '接下来：打开游戏 → 额外内容 → 模组，确认已启用，再新开一局。'
	Done 0
} catch { Say "出错了：$($_.Exception.Message)" 'Red'; Done 1 }
