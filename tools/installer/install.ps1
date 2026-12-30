# 落云宗安装程序：把 mod 复制到游戏的 Mods 文件夹，并从本机游戏文件里抄老单位的外观给新单位用。
# 不联网，不改游戏本体。-GameDir、-UserDir 只给测试用。
param([string]$GameDir, [string]$UserDir, [switch]$NoPause)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$src = Join-Path $here 'LuoYunZong'
$log = New-Object System.Collections.ArrayList
function Say($t, $c = 'Gray') { Write-Host $t -ForegroundColor $c; [void]$log.Add($t) }
function Done($code) {
	try { [IO.File]::WriteAllLines((Join-Path (Split-Path -Parent $here) '安装记录.txt'), [string[]]$log, (New-Object Text.UTF8Encoding $true)) } catch {}
	if (-not $NoPause) { Write-Host ''; Read-Host '按回车关闭' | Out-Null }
	exit $code
}

# 新单位 -> 依次尝试借用的老单位
$looks = @(
	@{ File = 'Units.artdef'; Map = [ordered]@{
		UNIT_LUOYUN_YUJIAN = 'UNIT_WARRIOR'; UNIT_LUOYUN_TIHUN = 'UNIT_SCOUT'; UNIT_LUOYUN_QIANLANG = 'UNIT_HORSEMAN'
		UNIT_LUOYUN_SHIJIN = 'UNIT_KNIGHT'; UNIT_LUOYUN_KUILEI = 'UNIT_CATAPULT'; UNIT_LUOYUN_LINGZHOU = 'UNIT_CARAVEL'
		UNIT_LUOYUN_HANLI = 'UNIT_JAPANESE_SAMURAI', 'UNIT_SWORDSMAN', 'UNIT_WARRIOR'
		UNIT_LUOYUN_DIERYUANYING = 'UNIT_JAPANESE_SAMURAI', 'UNIT_SWORDSMAN', 'UNIT_WARRIOR'
		UNIT_LUOYUN_QUHUN = 'UNIT_SWORDSMAN', 'UNIT_WARRIOR'
		UNIT_LUOYUN_MUPEILING = 'UNIT_BUILDER'; UNIT_LUOYUN_MUPEILING_LIUSHOU = 'UNIT_BUILDER'
		UNIT_LUOYUN_XINRUYIN = 'UNIT_MILITARY_ENGINEER', 'UNIT_BUILDER'; UNIT_LUOYUN_XINRUYIN_LIUSHOU = 'UNIT_MILITARY_ENGINEER', 'UNIT_BUILDER' } },
	@{ File = 'Districts.artdef'; Map = [ordered]@{ DISTRICT_LUOYUN_DONGFU = 'DISTRICT_HOLY_SITE' } },
	@{ File = 'Buildings.artdef'; Map = [ordered]@{ BUILDING_LUOYUN_LINGYAN = 'BUILDING_MONUMENT' } },
	@{ File = 'Improvements.artdef'; Map = [ordered]@{ IMPROVEMENT_LUOYUN_YAOYUAN = 'IMPROVEMENT_PLANTATION' } }
)

# 游戏的 xml 标签名带「::」，标准解析器不认，读进来先换掉，写出去再换回。
function Read-Art($path) {
	$t = [IO.File]::ReadAllText($path)
	$x = New-Object Xml.XmlDocument; $x.PreserveWhitespace = $false
	$x.LoadXml(($t -replace '(</?[A-Za-z_]\w*)::', '$1__CC__').TrimStart([char]0xFEFF))
	return $x
}
function Write-Art($x, $path) {
	$sb = New-Object Text.StringBuilder
	$set = New-Object Xml.XmlWriterSettings; $set.Indent = $true; $set.IndentChars = "`t"; $set.OmitXmlDeclaration = $true
	$w = [Xml.XmlWriter]::Create($sb, $set); $x.DocumentElement.WriteTo($w); $w.Close()
	$t = '<?xml version="1.0" encoding="UTF-8" ?>' + "`r`n" + $sb.ToString().Replace('__CC__', '::')
	[IO.File]::WriteAllText($path, $t, (New-Object Text.UTF8Encoding $false))
}
# 只在「直接」属于某集合的条目里找，不碰更深的子条目
function Get-Collections($x) { $x.DocumentElement.SelectNodes('m_RootCollections/Element') }
function Find-Entry($x, $name) {
	foreach ($c in (Get-Collections $x)) { foreach ($e in $c.SelectNodes('Element')) {
		$n = $e.SelectSingleNode('m_Name'); if ($n -and $n.GetAttribute('text') -eq $name) { return $e } } }
	return $null
}
function Hide-Charges($entry, $doc) {  # 留守版次数是 0，不设这个会没有模型
	$vals = $entry.SelectSingleNode('m_Fields/m_Values'); if (-not $vals) { return }
	foreach ($v in $vals.SelectNodes('Element')) {
		$p = $v.SelectSingleNode('m_ParamName')
		if ($p -and $p.GetAttribute('text') -eq 'DoNotDisplayCharges') { $b = $v.SelectSingleNode('m_bValue'); if ($b) { $b.InnerText = 'true' }; return }
	}
	$tpl = $vals.SelectSingleNode("Element[contains(@class,'BoolValue')]"); if (-not $tpl) { return }
	$n = $tpl.CloneNode($true); $n.SelectSingleNode('m_ParamName').SetAttribute('text', 'DoNotDisplayCharges')
	$n.SelectSingleNode('m_bValue').InnerText = 'true'; [void]$vals.AppendChild($n)
}

. (Join-Path $here 'findgame.ps1')

function Build-Looks($game, $mod) {
	$all = @(Get-ChildItem -LiteralPath $game -Recurse -Filter '*.artdef' -ErrorAction SilentlyContinue)
	$made = @(); $miss = @()
	foreach ($k in $looks) {
		# 本体优先，然后资料片
		$files = @($all | Where-Object { $_.Name -eq $k.File } | Sort-Object { if ($_.FullName -match '[\\/]Base[\\/]') { 0 } elseif ($_.FullName -match 'Expansion') { 1 } else { 2 } }, FullName)
		if (-not $files) { $miss += $k.Map.Keys; continue }
		$docs = @{}; $out = $null; $count = 0
		foreach ($new in $k.Map.Keys) {
			$hit = $null
			foreach ($old in @($k.Map[$new])) {
				foreach ($f in $files) {
					if (-not $docs.ContainsKey($f.FullName)) { try { $docs[$f.FullName] = Read-Art $f.FullName } catch { $docs[$f.FullName] = $null } }
					if ($docs[$f.FullName]) { $hit = Find-Entry $docs[$f.FullName] $old }
					if ($hit) { break }
				}
				if ($hit) { break }
			}
			if (-not $hit) { $miss += $new; continue }
			if (-not $out) {  # 用同一份文件当壳：留集合名，清掉原有条目
				$out = New-Object Xml.XmlDocument; $out.LoadXml($hit.OwnerDocument.OuterXml)
				foreach ($c in @(Get-Collections $out)) { foreach ($e in @($c.SelectNodes('Element'))) { [void]$c.RemoveChild($e) } }
			}
			$colName = $hit.ParentNode.SelectSingleNode('m_CollectionName').GetAttribute('text')
			$col = $null; foreach ($c in (Get-Collections $out)) { if ($c.SelectSingleNode('m_CollectionName').GetAttribute('text') -eq $colName) { $col = $c } }
			if (-not $col) { $miss += $new; continue }
			$copy = $out.ImportNode($hit, $true); $copy.SelectSingleNode('m_Name').SetAttribute('text', $new)
			if ($new -like '*_LIUSHOU') { Hide-Charges $copy $out }
			[void]$col.AppendChild($copy); $count++
		}
		if ($count) {
			$dir = Join-Path $mod 'ArtDefs'; [void](New-Item -ItemType Directory -Force -Path $dir)
			Write-Art $out (Join-Path $dir $k.File); $made += $k.File
			Say ("  {0}：{1} 个" -f $k.File, $count)
		}
	}
	return @{ Made = $made; Miss = $miss }
}

# 清单文件 .dep：拿游戏自带的一份当样板，只留下我们用到的 artdef
function Build-Dep($game, $mod, $made, $modId) {
	$deps = @(Get-ChildItem -LiteralPath $game -Recurse -Filter '*.dep' -ErrorAction SilentlyContinue |
		Sort-Object { if ($_.Name -match 'Expansion2') { 0 } elseif ($_.Name -match 'Expansion1') { 1 } else { 2 } }, FullName)
	foreach ($d in $deps) {
		try { $x = Read-Art $d.FullName } catch { continue }
		$r = $x.DocumentElement; $id = $r.SelectSingleNode('ID'); if (-not $id) { continue }
		$left = @{}
		foreach ($e in @($r.SelectNodes('//Element[@text]'))) {
			$t = $e.GetAttribute('text'); $leaf = ($t -split '[\\/]')[-1]
			if ($made -contains $leaf) { $left[$leaf] = 1 } elseif ($t -match '\.artdef$') { [void]$e.ParentNode.RemoveChild($e) }
		}
		if ($left.Count -lt $made.Count) { continue }   # 这份没覆盖全，换下一份
		foreach ($s in @($r.SelectNodes('SystemDependencies/Element'))) {
			$paths = $s.SelectSingleNode('ArtDefDependencyPaths')
			if (-not $paths -or -not $paths.SelectSingleNode('Element')) { [void]$s.ParentNode.RemoveChild($s); continue }
			$lib = $s.SelectSingleNode('LibraryDependencies'); if ($lib) { foreach ($c in @($lib.ChildNodes)) { [void]$lib.RemoveChild($c) } }
		}
		foreach ($a in @($r.SelectNodes('ArtDefDependencies/Element'))) {
			$p = $a.SelectSingleNode('ArtDefPath')
			if ($p -and ($made -notcontains (($p.GetAttribute('text') -split '[\\/]')[-1]))) { [void]$a.ParentNode.RemoveChild($a) }
		}
		$old = @{ name = $id.SelectSingleNode('name').GetAttribute('text'); id = $id.SelectSingleNode('id').GetAttribute('text') }
		$id.SelectSingleNode('name').SetAttribute('text', 'LuoYunZong'); $id.SelectSingleNode('id').SetAttribute('text', $modId)
		$req = $r.SelectSingleNode('RequiredGameArtIDs')
		if (-not $req) { $req = $x.CreateElement('RequiredGameArtIDs'); [void]$r.InsertAfter($req, $id) }
		$el = $x.CreateElement('Element')
		foreach ($n in 'name', 'id') { $c = $x.CreateElement($n); $c.SetAttribute('text', $old[$n]); [void]$el.AppendChild($c) }
		[void]$req.AppendChild($el)
		Write-Art $x (Join-Path $mod 'LuoYunZong.dep')
		Say ("  清单样板：{0}" -f $d.Name)
		return $true
	}
	return $false
}

function Add-Art($mod, $made) {
	$p = Join-Path $mod 'LuoYunZong.modinfo'; $t = [IO.File]::ReadAllText($p)
	$t = $t.Replace('</InGameActions>', "`t<UpdateArt id=`"LYZ_IG_ArtDef`">`n`t`t`t<File>LuoYunZong.dep</File>`n`t`t</UpdateArt>`n`t</InGameActions>")
	$f = "`t<File>LuoYunZong.dep</File>`n" + (($made | ForEach-Object { "`t`t<File>ArtDefs/$_</File>`n" }) -join '') + "`t</Files>"
	$t = $t.Replace('</Files>', $f); [IO.File]::WriteAllText($p, $t, (New-Object Text.UTF8Encoding $false))
}

try {
	Say '落云宗 · 韩立  安装程序' 'Cyan'; Say ''
	if (-not (Test-Path -LiteralPath (Join-Path $src 'LuoYunZong.modinfo'))) { Say '找不到 mod 文件。请先把压缩包全部解压出来，再双击安装。' 'Red'; Done 1 }
	if (Get-Process -Name 'CivilizationVI*' -ErrorAction SilentlyContinue) {
		Say '《文明 6》正开着，现在装不了。请退出游戏，这个窗口别关，退出后会自动接着装。' 'Red'
		while (Get-Process -Name 'CivilizationVI*' -ErrorAction SilentlyContinue) { Start-Sleep -Seconds 2 }
		Say '游戏已退出，开始安装。' 'Green'; Start-Sleep -Seconds 2
	}
	if (-not $UserDir) { $UserDir = Join-Path ([Environment]::GetFolderPath('MyDocuments')) "My Games\Sid Meier's Civilization VI" }
	if (-not (Test-Path -LiteralPath $UserDir)) { Say '没找到游戏的存档文件夹。这台电脑可能没装过、或没打开过《文明 6》。' 'Yellow'; Say '请在装了游戏的电脑上打开一次游戏，退出后再来安装。' 'Yellow'; Done 1 }
	if (-not $GameDir) { $GameDir = Find-Game }
	if (-not $GameDir -and -not $NoPause) {
		Say '没自动找到游戏。在 Steam 里右键《文明 6》→ 管理 → 浏览本地文件，把打开的文件夹拖进这个窗口，再按回车。' 'Yellow'
		$GameDir = (Read-Host '游戏文件夹').Trim().Trim('"')
	}
	$work = Join-Path ([IO.Path]::GetTempPath()) ('lyz_' + [guid]::NewGuid().ToString('N')); Copy-Item -LiteralPath $src -Destination $work -Recurse
	$art = $false
	if ($GameDir -and (Test-Path -LiteralPath $GameDir)) {
		Say "游戏位置：$GameDir"; Say '正在借用老单位的模型，大概要一两分钟……'
		try {
			$modId = [regex]::Match([IO.File]::ReadAllText((Join-Path $work 'LuoYunZong.modinfo')), '<Mod id="([^"]+)"').Groups[1].Value
			$r = Build-Looks $GameDir $work
			$made = @($r.Made); $okDep = $made.Count -and (Build-Dep $GameDir $work $made $modId)
			if (-not $okDep -and $made -contains 'Buildings.artdef') {  # 清单样板里没有建筑外观：只放弃灵眼之树的外观，别的照借
				$made = @($made | Where-Object { $_ -ne 'Buildings.artdef' }); Remove-Item -LiteralPath (Join-Path $work 'ArtDefs/Buildings.artdef') -Force
				Say '  灵眼之树的外观没借到，地图上看不到它，效果照常。' 'Yellow'
				$okDep = $made.Count -and (Build-Dep $GameDir $work $made $modId)
			}
			if ($okDep) { Add-Art $work $made; $art = $true }
			if ($r.Miss.Count) { Say ('  没借到模型：' + ($r.Miss -join '、')) 'Yellow' }
		} catch { Say ('  借模型出错：' + $_.Exception.Message + ' @' + $_.InvocationInfo.ScriptLineNumber) 'Yellow' }
		if (-not $art) { foreach ($x in 'ArtDefs', 'LuoYunZong.dep') { $q = Join-Path $work $x; if (Test-Path -LiteralPath $q) { Remove-Item -LiteralPath $q -Recurse -Force } } }
	}
	$mods = Join-Path $UserDir 'Mods'; [void](New-Item -ItemType Directory -Force -Path $mods); $dst = Join-Path $mods 'LuoYunZong'
	if (Test-Path -LiteralPath $dst) {
		if (-not (Test-Path -LiteralPath (Join-Path $dst 'LuoYunZong.modinfo'))) { Say "Mods 里已有一个别的 LuoYunZong 文件夹，没有动它：$dst" 'Red'; Done 1 }
		Remove-Item -LiteralPath $dst -Recurse -Force
	}
	Copy-Item -LiteralPath $work -Destination $dst -Recurse
	# 再留一份完整的在「发布用」里，上传工坊时直接选它的 modinfo。模型没借到就不留，免得传上去缺模型
	$pub = Join-Path (Split-Path -Parent $PSScriptRoot) '发布用\LuoYunZong'; $pubOk = $false
	try {
		if (Test-Path -LiteralPath $pub) { Remove-Item -LiteralPath $pub -Recurse -Force }
		if ($art) { [void](New-Item -ItemType Directory -Force -Path (Split-Path -Parent $pub)); Copy-Item -LiteralPath $work -Destination $pub -Recurse; $pubOk = $true }
	} catch { Say ('发布用的那份没放好：' + $_.Exception.Message) 'Yellow' }
	Remove-Item -LiteralPath $work -Recurse -Force
	Say ''; Say "装好了：$dst" 'Green'
	if ($art) { Say '老单位的模型也借好了。' 'Green' } else { Say '但是没借到老单位的模型，新单位在地图上可能看不见。请把「安装记录.txt」发给 Claude。' 'Yellow' }
	if ($pubOk) { Say "发布工坊时选这个：$(Join-Path $pub 'LuoYunZong.modinfo')" }
	Say '接下来：打开游戏 → 额外内容 → 模组，确认「落云宗 · 韩立」已启用。'
	Done 0
} catch { Say ('安装失败：' + $_.Exception.Message + ' @' + $_.InvocationInfo.ScriptLineNumber) 'Red'; Done 1 }
