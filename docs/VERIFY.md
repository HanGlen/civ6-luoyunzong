# 待核对

写代码时没有游戏文件可对照。每一项都要拿游戏自带数据核对后再划掉。「已查到」指网上资料里有，不是在游戏里试过。脚本的待核对项在 [VERIFY.lua.md](VERIFY.lua.md)。

核对时先看 `Database.log`：表名列名写错会直接报出来。

| 文件 | 用到的表 / 类型 / 函数 | 拿不准什么 | 核对结果 |
|---|---|---|---|
| LuoYunZong.modinfo | 风云变幻的 Mod Id `4873eb62-8ccc-4574-b784-dda455e74e68` | 凭记忆写。错了会提示缺依赖、开不了 | 未核对 |
| LuoYunZong.modinfo | `ActionCriteria` / `RuleSetInUse` / `RULESET_EXPANSION_2`；`UpdateColors`、`UpdateIcons` 里放 .sql | 写法凭记忆；图标用 SQL 载入是否两个界面都行 | 未核对 |
| LYZ_Config.sql | `Players.PortraitBackground`、`PlayerItems` 列名；选人界面能不能显示不可造的单位 | 列名 | 其余列见[教程：领袖基础数据](https://haojun0823.gitbook.io/randerion-civ-mod-guide/si-chuang-jian-mod-ling-xiu-de-ji-chu-shu-ju)，`PortraitBackground` 没查到 |
| LYZ_Colors.sql | `COLOR_STANDARD_*` 四个颜色名 | 名字是否都存在，错了备用配色变白或变黑 | 写法见[教程：颜色](https://haojun0823.gitbook.io/randerion-civ-mod-guide/qi-xin-de-yan-se-xi-tong)，四个名字待核对 |
| LYZ_Civilization.sql | `CivilizationCitizenNames`、`StartBiasTerrains` 列名，`Tier` 的大小含义（按 1 最强写） | 列名和含义 | 未核对 |
| LYZ_Civilization.sql | `MODIFIER_PLAYER_GRANT_RELIC` 由脚本挂到玩家身上 | `RunOnce` 会不会让第二次不生效 | 参数已查到：[EffectType](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/EffectType.EFFECT_GRANT_RELIC)；重复使用待试 |
| LYZ_Infrastructure.sql | `Building_YieldsPerEra` | 表名列名；按世界时代还是玩家时代；是不是建成后才开始算 | 未核对 |
| LYZ_Infrastructure.sql | `Buildings.InternalOnly = 1` | 灵眼之树在城市面板里显不显示；脚本能不能放 | 未核对 |
| LYZ_Infrastructure.sql | `Districts` 全部列名；圣地的山脉加成挂在 `AdjacentTerrain` 且 ID 能查到 | 列名错一个，整份文件不生效 | 未核对 |
| LYZ_Infrastructure.sql | `MODIFIER_PLAYER_ADJUST_PLOT_YIELD`，农场 `Amount = 0.5` | 会不会被取整成 0。是的话用草原农场 +1 科、平原农场 +1 文代替 | 资料标的是整数，风险较大：[EffectType](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/EffectType.EFFECT_ADJUST_PLOT_YIELD) |
| LYZ_Units.sql | `Units` 全部列名；`Units_XP2` 不写行就不要资源 | 列名；不写行时界面会不会报错 | 未核对 |
| LYZ_Units.sql | 神风舟用 `TECH_BUTTRESS` 解锁 | 制图学之前进不了深海，中世纪只能走近海；是否合意 | 扶壁在中世纪：[文明百科](https://www.civilopedia.net/zh-CN/gathering-storm) |
| LYZ_Units.sql | `MODIFIER_PLAYER_UNIT_ADJUST_MOVE_AND_ATTACK`（傀儡） | 攻城单位的「移动后不能攻击」能不能这样解除 | 参数已查到：[EffectType](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/EffectType.EFFECT_ADJUST_UNIT_MOVE_AND_ATTACK) |
| LYZ_Units.sql | `REQUIREMENT_OPPONENT_IS_BARBARIAN`（啼魂兽） | 能力上的加成是否只在打蛮族时算 | 类型已查到：[RequirementType](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/RequirementType.REQUIREMENT_OPPONENT_IS_BARBARIAN) |
| LYZ_Units.sql | `Units.CanRetreatWhenCaptured = 1`（慕沛灵、辛如音和留守版） | 非伟人单位用了是否照样退回城市。另外没写 `UnitCaptures`，按理也没有可俘虏的结果。脚本仍要兜底 | 伟人有这个标记，但去掉后仍抓不走，真正决定能不能俘虏的是 `UnitCaptures`：[论坛讨论](https://forums.civfanatics.com/threads/enabling-capturing-of-great-people.629562)（只看到搜索摘要，没打开原页） |
| LYZ_Units.sql | 留守版：`BuildCharges = 0` + `Improvement_ValidBuildUnits.ValidRepairOnly = 1`、`ConsumesCharge = 0` | ① 两个列名；② 0 次的单位有没有「维修」按钮；③ 是否真的不能新建；④ 会不会因为 0 次被自动移除。② 不行时把次数改成 1，但那样能砍树、收资源，砍完会消失，要脚本补回。维修区域、建筑本来就走城市生产，和她们无关 | 未核对 |
| LYZ_Units.sql | `Route_ValidBuildUnits` | 表名列名；中世纪道路不在这张表里也不影响载入 | 未核对 |
| LYZ_XinRuyin_Charges.sql | `District_BuildChargeProductions`、`Building_BuildChargeProductions` 和列名 `PercentProductionPerCharge`（辛如音花次数加速水渠、水坝、运河、防洪堤） | 表名列名都凭记忆，网上没查到。单独一个文件、单独一个 modinfo 动作：写错时按理只丢这一项，要看 `Database.log` 确认没连累别的。第一条就错的话，第二条也不会执行 | 未核对 |
| LYZ_HanLi.sql | `MODIFIER_PLAYER_UNIT_ADJUST_PARADROP_ABILITY`（风雷翅） | 近战单位有没有空降按钮；距离是否沿用特种部队；中世纪有没有科技限制。不行就改成移动力 +2，瞬移由脚本做 | 参数已查到：[EffectType](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/EffectType.EFFECT_ADJUST_UNIT_PARADROP_ABILITY)；近战单位待试 |
| LYZ_HanLi.sql | `MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH` 的 `Key`（境界、试炼） | 按单位属性加战斗力。属性名是 `LYZ_ABILITY_LUOYUN_JINGJIE` 和 `LYZ_ABILITY_LUOYUN_SHILIAN`，由脚本写；只写 `Key` 不写 `Amount` 行不行；预览文字里的数字显不显示 | 吸血鬼用这个写法：[EffectType](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/EffectType.EFFECT_ADJUST_PLAYER_STRENGTH_MODIFIER) |
| LYZ_HanLi.sql | `ABILITY_LUOYUN_QUHUN_DANGZAI`（替主挡灾） | 选了**纯数据**：常开，条件是韩立在防守且相邻有曲魂。`Inactive = 0`，脚本看到就不管它。不生效时改成 `Inactive = 1` 交给脚本 | [RequirementType](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/RequirementType.REQUIREMENT_PLOT_ADJACENT_FRIENDLY_UNIT_TYPE_MATCHES)，原版大将军相邻加成在用；用在这里待试 |
| LYZ_HanLi.sql | `REQUIREMENT_PLAYER_IS_ATTACKING` + `Inverse = 1` 当作「正在防守」 | 明王诀、替主挡灾是否只在防守时算 | 类型已查到：[RequirementType](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/RequirementType.REQUIREMENT_PLAYER_IS_ATTACKING) |
| LYZ_HanLi.sql | 神识、威压、大衍诀的光环：自建 `MODIFIER_LUOYUN_*`，集合是全部单位 | 韩立移动后是否马上更新；移动力光环是当回合还是下回合生效；`…_AT_WAR` 对蛮族算不算 | 距离参数已查到：[RequirementType](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/RequirementType.REQUIREMENT_PLOT_ADJACENT_TO_OWNER) |
| LYZ_HanLi.sql | 没有名称的能力（`HANLI_BASE_<N>`、`XIUWEI`） | 单位面板会不会出现空行 | 未核对 |
| LYZ_HanLi.sql | `MODIFIER_UNIT_ADJUST_NUM_ATTACKS` + `MODIFIER_PLAYER_UNIT_ADJUST_ATTACK_AND_MOVE`（青竹蜂云剑） | 两条合起来能不能正好打两次；第一击之后还剩移动力时能不能走 | 参数已查到：[攻击次数](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/EffectType.EFFECT_ADJUST_UNIT_NUM_ATTACKS)、[攻击后移动](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/EffectType.EFFECT_ADJUST_UNIT_ATTACK_AND_MOVE) |
| LYZ_HanLi.sql | `EFFECT_GRANT_HEAL_AFTER_ACTION`（长春功）、`…NO_REDUCTION_DAMAGE`（曲魂、梵圣真魔功）、`…HIDDEN_VISIBILITY`（敛气术） | 自建的长春功类型是否生效；敛气术是否正好是「相邻才看得见」 | 参数已查到：[EffectType](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/EffectType.EFFECT_GRANT_HEAL_AFTER_ACTION) |
| LYZ_HanLi.sql | `Units_XP2.CanEarnExperience`、`CanFormMilitaryFormation`；`PromotionClass` 为空的近战单位 | 列名；没有晋升类会不会让界面报错 | 未核对 |
| LYZ_Governor.sql | `Governors`、`GovernorPromotion*` 全部表名列名，`TraitType` 限定专属，`GOVERNOR_THE_CARDINAL` | 凭记忆写。错了整份文件不生效，没有南宫婉 | 未核对 |
| LYZ_Governor.sql | 晋升上的 Modifier 用 `COLLECTION_PLAYER_CITIES` | 能否从总督推到全部城市；撤走总督后是否失效 | 未核对 |
| LYZ_Governor.sql | 单位、建筑购买折扣 | 资料里的折扣参数没有区分金币和信仰，所以金币价多半也打 8 折；和主题政策叠加方式 | [EffectType](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/EffectType.EFFECT_ADJUST_UNIT_PURCHASE_COST)、[EffectType](https://sukritact.github.io/civilization-modding-wiki/civ-6/database/EffectType.EFFECT_ADJUST_ALL_BUILDINGS_PURCHASE_COST) |
| LYZ_Icons.xml | `_FOW`、`_WHITE`、`_BLACK`、`_FILL`、`_SLOT` 后缀和各处尺寸 | 缺哪个会显示问号 | 未核对 |
| LYZ_Icons.sql | 从图标库抄 `ICON_UNIT_BUILDER`、`ICON_UNIT_MILITARY_ENGINEER` | 载入 mod 时原版图标是否已经在库里（选人界面尤其要看） | 未核对 |

## 模型（还没做）

mod 里没有 ArtDef，所以新单位、洞府、药园、灵眼之树在地图上没有模型。数据库没有「借用原版模型」的列，要用官方 ModBuddy 的 Asset Editor 生成 `Mod.Art.xml`、`.dep` 和下面这些 artdef，再在 modinfo 里加 `UpdateArt`。

| artdef | 要加的条目 | 建议借用 |
|---|---|---|
| Units.artdef | YUJIAN、QUHUN、HANLI、DIERYUANYING | 勇士（或剑客） |
| Units.artdef | TIHUN / QIANLANG / SHIJIN / KUILEI / LINGZHOU | 侦察兵 / 骑手 / 骑士 / 投石车 / 轻快帆船 |
| Units.artdef | MUPEILING、XINRUYIN 和两个留守版 | 建造者 / 军事工程师 |
| Districts.artdef | DISTRICT_LUOYUN_DONGFU | 圣地 |
| Improvements.artdef | IMPROVEMENT_LUOYUN_YAOYUAN | 种植园 |
| Buildings.artdef | BUILDING_LUOYUN_LINGYAN | 可以不做（市中心里的小建筑） |
| Civilizations / Leaders / Cultures.artdef | CIVILIZATION_LUOYUN、LEADER_HANLI | 中国；领袖用静态立绘 |

两件要注意的事（都没试过）：

- **留守版会没有模型。** `BuildCharges = 0` 时，建造者的模型会消失。补 artdef 时，两个留守版都要设 `DoNotDisplayCharges = true`。
- **做法：** 复制原版 artdef 里的条目，改成我们的名字；手写 `.dep`；在 modinfo 里加 `UpdateArt`。先只做御剑弟子一个，地图上看得到了，再照样做其余的。
