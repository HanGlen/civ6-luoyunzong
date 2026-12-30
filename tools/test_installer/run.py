"""用一份自己编的迷你游戏目录跑安装程序。要有 pwsh：python tools/test_installer/run.py [pwsh 路径]
只证明安装逻辑通，不证明游戏认；结构照公开资料写，里面没有游戏原文件。"""
import re, shutil, subprocess, sys, tempfile, zipfile
from pathlib import Path
import xml.etree.ElementTree as ET
ROOT = Path(__file__).resolve().parents[2]
PW = sys.argv[1] if len(sys.argv) > 1 else "pwsh"

def entry(name, kids=""):
    return (f'<Element><m_Fields><m_Values><Element class="AssetObjects::BoolValue"><m_bValue>false</m_bValue>'
            f'<m_ParamName text="IsX"/></Element></m_Values></m_Fields><m_ChildCollections>{kids}</m_ChildCollections>'
            f'<m_Name text="{name}"/><m_AppendMergedParameterCollections>false</m_AppendMergedParameterCollections></Element>')
def artdef(tpl, cols):
    c = "".join(f'<Element><m_CollectionName text="{n}"/><m_ReplaceMergedCollectionElements>false</m_ReplaceMergedCollectionElements>{"".join(e)}</Element>' for n, e in cols.items())
    return (f'<?xml version="1.0" encoding="UTF-8" ?>\n<AssetObjects::ArtDefSet><m_Version><major>1</major></m_Version>'
            f'<m_TemplateName text="{tpl}"/><m_RootCollections>{c}</m_RootCollections></AssetObjects::ArtDefSet>')
def dep(name, arts):
    s = "".join(f'<Element><ConsumerName text="C{i}"/><ArtDefDependencyPaths><Element text="{a}"/></ArtDefDependencyPaths>'
                f'<LibraryDependencies><Element><LibraryName text="L"/><PackageDependencies><Element text="pkg"/></PackageDependencies></Element></LibraryDependencies>'
                f'<LoadsLibraries>true</LoadsLibraries></Element>' for i, a in enumerate(arts))
    return (f'<?xml version="1.0" encoding="UTF-8" ?>\n<AssetObjects::GameDependencyData><ID><name text="{name}"/><id text="{name}-id"/></ID>'
            f'<RequiredGameArtIDs><Element><name text="Civ6"/><id text="civ6-id"/></Element></RequiredGameArtIDs>'
            f'<SystemDependencies>{s}</SystemDependencies></AssetObjects::GameDependencyData>')
def put(p, t): p.parent.mkdir(parents=True, exist_ok=True); p.write_text(t, "utf-8-sig")
bad = 0
def ok(name, v):
    global bad
    bad += not v; print(("通过  " if v else "失败  ") + name)
def run(top, *a):
    r = subprocess.run([PW, "-NoProfile", "-File", str(top / "files/install.ps1"), "-NoPause", *a], capture_output=True, text=True)
    print("\n".join("    " + x for x in (r.stdout + r.stderr).strip().splitlines())); return r.returncode

with tempfile.TemporaryDirectory() as t:
    t = Path(t); game = t / "Sid Meier's [Civ] VI"; user = t / "My Games/Sid Meier's Civilization VI"; user.mkdir(parents=True)
    zipfile.ZipFile(ROOT / "输出/落云宗试玩包.zip").extractall(t); top = t / "落云宗"
    E = "DLC/Expansion1/ArtDefs/"; B = "Base/ArtDefs/"; X = "DLC/Expansion2/"
    members = '<Element><m_CollectionName text="Members"/><Element><m_Name text="UNIT_KNIGHT"/></Element></Element>'
    put(game / B / "Units.artdef", artdef("Units", {"Units": [entry("UNIT_" + u, members if u == "WARRIOR" else "") for u in
        ("WARRIOR", "SCOUT", "HORSEMAN", "KNIGHT", "CATAPULT", "CARAVEL", "SWORDSMAN", "BUILDER", "MILITARY_ENGINEER")], "UnitMemberTypes": [entry("Warrior")]}))
    put(game / B / "Districts.artdef", artdef("Districts", {"District": [entry("DISTRICT_HOLY_SITE")]}))
    put(game / B / "Improvements.artdef", artdef("Improvements", {"Improvement": [entry("IMPROVEMENT_PLANTATION")]}))
    put(game / B / "Buildings.artdef", artdef("Buildings", {"Building": [entry("BUILDING_MONUMENT")]}))
    put(game / X / "ArtDefs/Units.artdef", artdef("Units", {"Units": [entry("UNIT_X")]}))
    arts = ["Units.artdef", "Districts.artdef", "Improvements.artdef", "Buildings.artdef", "Leaders.artdef"]
    put(game / "Base/Civ6.dep", dep("Civ6", arts)); put(game / X / "Expansion2.dep", dep("Expansion2", arts))
    code = run(top, "-GameDir", str(game), "-UserDir", str(user)); mod = user / "Mods/LuoYunZong"
    ok("安装返回 0", code == 0)
    u = (mod / "ArtDefs/Units.artdef").read_text("utf-8")
    ok("标签名还原成 ::", "<AssetObjects::ArtDefSet" in u and "__CC__" not in u)
    r = ET.fromstring(u.replace("AssetObjects::ArtDefSet", "R")); col = r.findall("m_RootCollections/Element")
    ents = {e.find("m_Name").get("text"): e for e in col[0].findall("Element")}
    ok("13 个单位都有，且没有原版条目", len(ents) == 13 and all(k.startswith("UNIT_LUOYUN_") for k in ents))
    ok("成员类型集合清空", not col[1].findall("Element"))
    ok("子条目里的名字没被改", ents["UNIT_LUOYUN_YUJIAN"].find("m_ChildCollections/Element/Element/m_Name").get("text") == "UNIT_KNIGHT")
    ch = lambda n: any(v.find("m_ParamName").get("text") == "DoNotDisplayCharges" and v.find("m_bValue").text == "true" for v in ents[n].findall("m_Fields/m_Values/Element"))
    ok("只有留守版不看次数", ch("UNIT_LUOYUN_MUPEILING_LIUSHOU") and not ch("UNIT_LUOYUN_MUPEILING"))
    names = set(re.findall(r"'(UNIT_LUOYUN_\w+)', 'KIND_UNIT'", "".join(p.read_text("utf-8") for p in (ROOT / "LuoYunZong/Data").glob("*.sql"))))
    ok("数据库里每个单位都有外观", names == set(ents))
    d = (mod / "LuoYunZong.dep").read_text("utf-8")
    ok("清单只留 4 份 artdef、不带贴图包", d.count(".artdef") == 4 and "pkg" not in d and "Leaders" not in d)
    ok("清单依赖本体和资料片", 'text="Expansion2-id"' in d and 'text="civ6-id"' in d and "8f3b6c1e" in d)
    m = ET.parse(mod / "LuoYunZong.modinfo").getroot(); fs = [f.text for f in m.find("Files")]
    ok("modinfo 有 UpdateArt", m.find("InGameActions/UpdateArt/File").text == "LuoYunZong.dep")
    ok("清单里的文件都在", all((mod / f).exists() for f in fs) and "ArtDefs/Units.artdef" in fs)
    pub = top / "发布用"; same = lambda a, b: {p.relative_to(a): p.read_bytes() for p in a.rglob("*") if p.is_file()} == {p.relative_to(b): p.read_bytes() for p in b.rglob("*") if p.is_file()}
    ok("发布用里有一份和装好的一样", same(mod, pub / "LuoYunZong"))
    ok("发布用里有标题、介绍、封面", all((pub / n).stat().st_size > 5 for n in ("中文标题.txt", "中文介绍.txt", "英文标题.txt", "英文介绍.txt", "工坊封面.jpg")))
    ok("重装不报错", run(top, "-GameDir", str(game), "-UserDir", str(user)) == 0 and (mod / "LuoYunZong.modinfo").exists() and not (mod / "LuoYunZong").exists())
    few = [a for a in arts if a != "Buildings.artdef"]
    put(game / "Base/Civ6.dep", dep("Civ6", few)); put(game / X / "Expansion2.dep", dep("Expansion2", few))
    ok("清单样板没有建筑时，单位照样借到", run(top, "-GameDir", str(game), "-UserDir", str(user)) == 0 and (mod / "ArtDefs/Units.artdef").exists() and not (mod / "ArtDefs/Buildings.artdef").exists() and "UpdateArt" in (mod / "LuoYunZong.modinfo").read_text("utf-8"))
    put(game / "Base/Assets/UI/LoadScreen.lua", "-- x")
    (user / "Logs").mkdir(); (user / "Logs/Database.log").write_text("x"); (user / "Logs/Lua.log").write_text("y")
    subprocess.run([PW, "-NoProfile", "-File", str(top / "files/collect.ps1"), "-NoPause", "-GameDir", str(game), "-UserDir", str(user)], check=True)
    ok("日志包", all(any(w in n for n in zipfile.ZipFile(top / "落云宗日志.zip").namelist()) for w in ("Database.log", "LoadScreen.lua")))
    shutil.rmtree(game / "Base"); shutil.rmtree(game / "DLC")
    ok("没有模型文件也能装上", run(top, "-GameDir", str(game), "-UserDir", str(user)) == 0 and not (mod / "ArtDefs").exists() and "UpdateArt" not in (mod / "LuoYunZong.modinfo").read_text("utf-8") and not (pub / "LuoYunZong").exists())
    (mod / "LuoYunZong.modinfo").unlink(); (mod / "x.txt").write_text("别人的")
    ok("同名但不是我们的文件夹不动", run(top, "-UserDir", str(user), "-GameDir", str(game)) == 1 and (mod / "x.txt").exists())
sys.exit(1 if bad else 0)
