"""检查 LuoYunZong/ 的写法。用法：python -I tools/check_mod.py [--keys]

查：XML 和 modinfo 能不能解析、引用的文件在不在、SQL 能不能逐条执行、内部引用闭不闭合、文案键缺不缺。
表结构是凭了解重建的（tools/schema_stub.sql），通过不等于游戏里能用。--keys 列出数据用到的全部 LOC_ 键。
"""
import re
import sqlite3
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MOD = ROOT / "LuoYunZong"
if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")
errors, warnings = [], []


def parse(path):
    try:
        return ET.parse(path).getroot()
    except (ET.ParseError, OSError) as e:
        errors.append(f"{path.name} 解析失败：{e}")


def statements(sql):
    buf = ""
    for line in sql.splitlines(keepends=True):
        buf += line
        if sqlite3.complete_statement(buf):
            yield buf
            buf = ""
    if re.sub(r"--.*", "", buf).strip():
        errors.append("SQL 结尾有没写完的语句：" + buf.strip()[:80])


def run_sql(db, path):
    n = 0
    for st in statements(path.read_text(encoding="utf-8")):
        n += 1
        try:
            cur = db.execute(st)
            if cur.rowcount == 0 and "INSERT" in st:
                body = re.sub(r"--.*\n", "", st).strip()
                warnings.append(f"{path.name}：没有插入任何行：{body.splitlines()[0][:110]}")
        except sqlite3.Error as e:
            errors.append(f"{path.name} 第 {n} 条：{e}：{re.sub(r'--.*', '', st).strip()[:140]}")
    return n


def run_xml(db, path):
    root = parse(path)
    for table in root if root is not None else ():
        for row in table:
            cols = ", ".join(f'"{c}"' for c in row.attrib)
            try:
                db.execute(f"INSERT INTO {table.tag} ({cols}) VALUES ({', '.join('?' * len(row.attrib))})", list(row.attrib.values()))
            except sqlite3.Error as e:
                errors.append(f"{path.name} {table.tag} {row.attrib}：{e}")


# ---- modinfo
modinfo = MOD / "LuoYunZong.modinfo"
info = parse(modinfo)
if info is None:
    sys.exit("\n".join(errors))
listed = [f.text.strip() for f in info.find("Files")]
used = [f.text.strip() for sec in ("FrontEndActions", "InGameActions") for act in info.find(sec) for f in act.iter("File")]
for f in sorted(set(listed + used)):
    if not (MOD / f).is_file():
        errors.append(f"modinfo 引用的文件不存在：{f}" + ("（跑 python tools/sync_art.py）" if f.endswith(".dds") else ""))
errors += [f"用到了但没列进 <Files>：{f}" for f in sorted(set(used) - set(listed))]
errors += [f"<Files> 里重复：{f}" for f in sorted({f for f in listed if listed.count(f) > 1})]
ingame = [f.text.strip() for act in info.find("InGameActions").iter("UpdateDatabase") for f in act.iter("File")]
errors += [f"游戏内重复载入：{f}" for f in sorted({f for f in ingame if ingame.count(f) > 1})]
ondisk = [p.relative_to(MOD).as_posix() for p in MOD.rglob("*") if p.suffix in (".sql", ".xml", ".lua", ".dds")]
warnings += [f"磁盘上有、modinfo 没列：{f}" for f in sorted(set(ondisk) - set(listed))]

# ---- 按 modinfo 的顺序执行
db = sqlite3.connect(":memory:", isolation_level=None)
db.executescript((ROOT / "tools/schema_stub.sql").read_text(encoding="utf-8"))
db.execute("PRAGMA foreign_keys = ON")  # 逐条查外键，顺序写反也会报
total, done = 0, set()
for sec in ("FrontEndActions", "InGameActions"):
    for act in info.find(sec):
        if act.tag not in ("UpdateDatabase", "UpdateColors", "UpdateIcons"):
            continue
        for f in sorted(act.iter("File"), key=lambda x: -int(x.get("priority", 0))):
            name = f.text.strip()
            if name in done or not (MOD / name).is_file():
                continue
            done.add(name)
            if name.endswith(".sql"):
                total += run_sql(db, MOD / name)
            else:
                run_xml(db, MOD / name)


# ---- 外键管不到的引用
def q(sql):
    return [r[0] for r in db.execute(sql)]


def want(label, sql):
    errors.extend(f"{label}：{x}" for x in q(sql))


van = "(SELECT Id FROM _Vanilla)"
want("集合不在白名单", f"SELECT CollectionType FROM DynamicModifiers WHERE CollectionType <> 'VANILLA' AND CollectionType NOT IN {van}")
want("效果不在白名单", f"SELECT EffectType FROM DynamicModifiers WHERE EffectType <> 'VANILLA' AND EffectType NOT IN {van}")
want("条件类型不在白名单", f"SELECT DISTINCT RequirementType FROM Requirements WHERE RequirementType NOT IN {van}")
want("空的条件组", "SELECT RequirementSetId FROM RequirementSets WHERE RequirementSetId NOT IN (SELECT RequirementSetId FROM RequirementSetRequirements)")
want("没有参数的 Modifier", "SELECT ModifierId FROM Modifiers WHERE ModifierId NOT IN (SELECT ModifierId FROM ModifierArguments) AND ModifierId <> 'LYZ_CHANGCHUN_HEAL'")
links = " UNION ".join(f"SELECT ModifierId FROM {t}" for t in ("TraitModifiers", "UnitAbilityModifiers", "UnitPromotionModifiers", "GovernorPromotionModifiers", "DistrictModifiers", "BuildingModifiers"))
want("没人用的 Modifier（LYZ_JIYUAN_RELIC 由脚本用）", f"SELECT ModifierId FROM Modifiers WHERE ModifierId <> 'LYZ_JIYUAN_RELIC' AND ModifierId NOT IN ({links})")
want("能力没绑任何单位", """SELECT UnitAbilityType FROM UnitAbilities WHERE NOT EXISTS (SELECT 1 FROM TypeTags a JOIN TypeTags u ON a.Tag = u.Tag
     WHERE a.Type = UnitAbilityType AND u.Type LIKE 'UNIT_%')""")
KIND_TABLE = {"KIND_UNIT": "Units.UnitType", "KIND_ABILITY": "UnitAbilities.UnitAbilityType", "KIND_PROMOTION": "UnitPromotions.UnitPromotionType",
              "KIND_TRAIT": "Traits.TraitType", "KIND_GOVERNOR_PROMOTION": "GovernorPromotions.GovernorPromotionType", "KIND_MODIFIER": "DynamicModifiers.ModifierType"}
for kind, tc in KIND_TABLE.items():
    t, c = tc.split(".")
    want(f"Types 登记了但 {t} 没有", f"SELECT Type FROM Types WHERE Kind = '{kind}' AND Type NOT IN (SELECT {c} FROM {t})")
want("特性没挂到文明或领袖", """SELECT TraitType FROM Traits WHERE TraitType NOT IN (SELECT TraitType FROM CivilizationTraits
     UNION SELECT TraitType FROM LeaderTraits UNION SELECT TraitType FROM AgendaTraits)""")
want("颜色没定义", "SELECT Alt2PrimaryColor FROM PlayerColors WHERE Alt2PrimaryColor NOT IN (SELECT Type FROM Colors UNION SELECT Id FROM _Vanilla)")
for name in q("SELECT Atlas FROM IconDefinitions WHERE Atlas <> 'x' AND Atlas NOT IN (SELECT Name FROM IconTextureAtlases)"):
    errors.append(f"图集没定义：{name}")
icons = set(q("SELECT Name FROM IconDefinitions"))
need = {f"ICON_{x}" for x in q("SELECT Type FROM Types WHERE Type LIKE '%LUOYUN%' AND Kind IN ('KIND_UNIT','KIND_BUILDING','KIND_DISTRICT','KIND_IMPROVEMENT','KIND_GOVERNOR','KIND_CIVILIZATION')")}
warnings += [f"没有图标：{x}" for x in sorted(need - icons)]
# 脚本里写死的 ID 要在数据里
lua = MOD / "Scripts/LYZ_Gameplay.lua"
if lua.is_file():
    ids = set(re.findall(r'"((?:UNIT|BUILDING|DISTRICT|IMPROVEMENT|GOVERNOR|TRAIT|CIVILIZATION|LEADER)_(?:\w*LUOYUN\w*|HANLI))"', lua.read_text(encoding="utf-8")))
    known = set(q("SELECT Type FROM Types"))
    warnings += [f"脚本用到、数据没有：{x}" for x in sorted(ids - known) if not x.endswith("_")]

# ---- 文案键
keys = set()
for f in done:
    code = re.sub(r"--.*|<!--.*?-->", "", (MOD / f).read_text(encoding="utf-8"))
    keys |= set(re.findall(r"LOC_\w+", code))
for lang in ("zh_Hans", "en_US"):
    p = MOD / f"Text/LuoYunZong_Text_{lang}.xml"
    if p.is_file() and (root := parse(p)) is not None:
        have = {r.get("Tag") for r in root.iter() if r.get("Tag")}
        warnings += [f"{lang} 缺文案：{k}" for k in sorted(keys - have)]
if "--keys" in sys.argv:
    print("\n".join(sorted(keys)))

for w in warnings:
    print("提醒", w)
for e in errors:
    print("错误", e)
print(f"SQL {total} 条，文件 {len(done)} 个，文案键 {len(keys)} 个；错误 {len(errors)}，提醒 {len(warnings)}")
sys.exit(1 if errors else 0)
