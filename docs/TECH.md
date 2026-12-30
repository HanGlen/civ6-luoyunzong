# 技术约定

目标：Gathering Storm 规则集（Expansion2）。编号全部照 [DESIGN.md](DESIGN.md)。

## 文件分工

| 文件 | 内容 |
|---|---|
| `LuoYunZong/LuoYunZong.modinfo` | 组件、加载顺序、依赖 |
| `Data/LYZ_Config.sql` | 前端 Players / PlayerItems |
| `Data/LYZ_Civilization.sql` | 文明、领袖、特性、城市名、颜色、出生偏好、议程 |
| `Data/LYZ_Infrastructure.sql` | 灵眼之树、洞府、药园、掌天瓶产出 |
| `Data/LYZ_Units.sql` | 6 个特色单位和能力 |
| `Data/LYZ_HanLi.sql` | 韩立单位、晋升树、境界能力 |
| `Data/LYZ_Governor.sql` | 南宫婉 |
| `Data/LYZ_XinRuyin_Charges.sql` | 辛如音花次数加速区域和建筑。表名没核对，所以单独放 |
| `Data/LYZ_Icons.xml` | 图标 |
| `Text/*.xml` | 文案 |
| `Scripts/LYZ_Gameplay.lua` | 全部玩法脚本 |
| `tools/sync_art.py` | 按磁盘上的图重写 modinfo 里的 dds 清单。图有增减就跑一次 |
| `tools/check_mod.py` | 查写法。modinfo 引用的文件不存在会报错 |

## 数据和脚本怎么接

- 能用 Modifier 做的不写脚本。
- 会变的单位能力：SQL 里建 `UnitAbilities`，`Inactive = 1`，脚本用 `unit:GetAbility():ChangeAbilityCount(能力, 1)` 打开。
- 脚本负责打开的能力：
  - 韩立按时代：`ABILITY_LUOYUN_LUOYANBU`（开局）、`_YUQI`、`_FENGLEICHI`（含瞬移）、`_SHENSHI` 和 `_WEIYA`（都在元婴打开）；化神由脚本生成 `UNIT_LUOYUN_DIERYUANYING`，基础战斗力同样用 `ABILITY_LUOYUN_HANLI_BASE_<N>` 切换；境界加成 `ABILITY_LUOYUN_JINGJIE_<1~4>`、历练 `ABILITY_LUOYUN_SHILIAN_<1~6>`，同一组只开一级。
  - 吕洛本人：`ABILITY_LUOYUN_LVLUO`（+5 战斗力）。
- 韩立的基础战斗力跟随我方有过的最强陆地单位：SQL 建 `ABILITY_LUOYUN_HANLI_BASE_<1~110>`（N = 相对 20 的差值），直接抬基础值，脚本切换。
- 脚本状态存在 `player:SetProperty` / `unit:SetProperty`，键名以 `LYZ_` 开头，保证读档后还在。
- 脚本里：遍历单位或城市时不增删，先收进普通表（`EachUnit`、`EachCity` 已经这样做）；`UnitAddedToMap` 里不删单位，只用 `Defer` 记下，等有单位走完或回合开始再处理。
- **目前只按单人设计，联机可能不同步。** 没做过联机测试，出现不同步先不修。
- 脚本只对 `LEADER_HANLI` / `CIVILIZATION_LUOYUN` 的玩家生效。随机数用 `Game.GetRandNum`，不用 `math.random`。
