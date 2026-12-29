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
| `Data/LYZ_Icons.xml` | 图标 |
| `Text/*.xml` | 文案 |
| `Scripts/LYZ_Gameplay.lua` | 全部玩法脚本 |

## 数据和脚本怎么接

- 能用 Modifier 做的不写脚本。
- 会变的单位能力：SQL 里建 `UnitAbilities`，`Inactive = 1`，脚本用 `unit:GetAbility():ChangeAbilityCount(能力, 1)` 打开。
- 脚本负责打开的能力：
  - 韩立按时代：`ABILITY_LUOYUN_LUOYANBU`（开局）、`_YUQI`、`_FENGLEICHI`（含瞬移）、`_SHENSHI` 和 `_WEIYA`（都在元婴打开）；化神由脚本生成 `UNIT_LUOYUN_DIERYUANYING`，基础战斗力同样用 `ABILITY_LUOYUN_HANLI_BASE_<N>` 切换；境界加成 `ABILITY_LUOYUN_JINGJIE`，每境界 +1 层，每层 +1 战斗力；`ABILITY_LUOYUN_SHILIAN` 每次 +1 层，最多 6 层。
  - 吕洛本人：`ABILITY_LUOYUN_LVLUO`（+5 战斗力）。
- 韩立的基础战斗力跟随最强近战单位：SQL 按档建 `ABILITY_LUOYUN_HANLI_BASE_<N>`（N = 相对 20 的差值），脚本切换。
- 脚本状态存在 `player:SetProperty` / `unit:SetProperty`，键名以 `LYZ_` 开头，保证读档后还在。
- 脚本只对 `LEADER_HANLI` / `CIVILIZATION_LUOYUN` 的玩家生效。联机用 `Game.GetRandNum`，不用 `math.random`。
