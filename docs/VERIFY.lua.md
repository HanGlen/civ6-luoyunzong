# 脚本待核对

`LuoYunZong/Scripts/LYZ_Gameplay.lua` 没在游戏里跑过。`tools/test_lua/` 用的是假对象，只证明逻辑，**不证明游戏里有这些接口**。

接口名主要查自 [Civ VI Modding Knowledge Base](https://sukritact.github.io/Civilization-VI-Modding-Knowledge-Base/)（社区整理，标了 Script / UI 哪边能用，多数没写参数）。下表的「拿不准」指没有查到原始写法。

看日志：游戏的 `Lua.log`，搜 `[LYZ]`。正常会有一串「已注册」；「注册失败」「缺少接口」「调用…出错」就是出问题的地方，每种只打一次。

## 最要紧，先试

| 函数 | 拿不准什么 | 坏了会怎样 / 回退 | 进游戏怎么验证 |
|---|---|---|---|
| `Events.UnitKilledInCombat` | 参数顺序有论坛和资料两处佐证（死方、死单位、杀方、杀单位）；在脚本里触发时能否立刻生成新单位，没证实 | 韩立最晚下回合开始时补生成；杀敌金币和试炼没有回退 | 用韩立打死一个勇士：金币 +6、试炼 +1；让韩立战死：立刻回首都 |
| `GetAbility():GetAbilityCount / ChangeAbilityCount` | 论坛有人用成功；能力必须在 `TypeTags` 里绑到单位的 Class，否则**不报错也不生效**。叠多层时战斗力是否逐层相加，没证实 | 层数读不到时改用单位属性记账；不能逐层叠加时要改成每层一个能力 | 韩立悬停看战斗力明细：试炼 2 层应是 +2 |
| `UnitManager.InitUnit(玩家, "UNIT_X", x, y)` | 接口在脚本侧有；参数写法和返回值凭经验 | 不返回对象就在原地找；没生成再试 `GetUnits():Create(序号, x, y)` | 开局韩立在开拓者旁，且只有一个 |
| `GovernorAssigned / GovernorEstablished / GovernorPromoted` | 总督查询接口资料标为只有 UI 能用，所以靠事件记账。`GovernorEstablished` 的参数没查到，按 `GovernorAssigned` 的顺序猜 | 收不到就职事件时，按派驻后 `500 / TransitionStrength` 回合估算（100 是 5 回合）。总督被间谍或其他效果临时赶走时，脚本不知道 | 任命并派驻南宫婉，就职前后各建一座城，看是否送建造者 |

## 其他

| 函数 | 拿不准什么 | 坏了会怎样 / 回退 | 进游戏怎么验证 |
|---|---|---|---|
| `LuaEvents.NewGameInitialized`、`Events.LoadScreenClose` | 脚本侧是否收得到 | 第一回合 `PlayerTurnStarted` 会补做 | 开局第一眼就有韩立；读档后没有第二个 |
| `GameEvents.OnCombatOccurred` | 参数没查到原始写法，按攻方、攻方单位、守方、守方单位猜 | 只用来战斗时多备份一次；没有它，经验以回合初末的备份为准 | 韩立打一仗后战死，看经验差多少 |
| `GetExperience():SetPromotion / ChangeExperience` | 给新单位补晋升后，等级和下一级所需经验是否跟着变 | 无。最坏是晋升还在、下一级要的经验变少或变多 | 韩立有 2 个晋升时战死，看晋升、经验条 |
| `SetVeteranName(文字)` | 传的是译好的文字；联机双方语言不同时可能不同步 | 名字不显示，其他不受影响 | 造第一只啼魂兽，看单位名；再升级，看名字在不在 |
| `NotificationManager.SendNotification(玩家, NotificationTypes.USER_DEFINED_1, 标题, 正文, x, y)` | 前三个参数有论坛佐证；正文和坐标的位置凭经验 | 不弹通知，奖励照给 | 进一个部落村庄，看右侧通知 |
| `Events.ImprovementActivated` | 蛮族营地、部落村庄是否都会触发 | 村庄另有 `GoodyHutReward`，两个都来只给一次；营地没有回退 | 清一个营地、进一个村庄，各得一份机缘 |
| `AttachModifierByID("LYZ_JIYUAN_RELIC")` | 同一个 Modifier 挂第二次是否再给一件遗物；没有空位时遗物会不会丢 | 数据里没有这个 Modifier 就改给信仰 | 临时把 `JIYUAN_WEIGHTS` 里 RELIC 调成 100 |
| `GameEvents.OnDistrictConstructed` | 是完工时触发还是放地基时触发 | 会先查 `IsComplete`；另有 `DistrictBuildProgressChanged` 满 100 时备用 | 放学院地基时人口不变，完工 +1；第二个区域不加 |
| `CityBuildQueue:CreateBuilding(序号)` | 参数是否够 | 没建成再试 `CreateIncompleteBuilding(序号, 地块, 100)` | 首都有灵眼之树；洞府建好带神社 |
| `WorldBuilder.CityManager():SetPlotOwner(x, y, 玩家, 城市)` | 论坛说在脚本侧可用，曾被某版本弄坏又修好 | 改用 `plot:SetOwner`，但论坛说那样得到的地**城市不能派人工作** | 开山立派后建新城，看第二圈归属，并派市民去干活 |
| `GetGovernors():ChangeGovernorPoints(n)` | 1 点是否就是 1 个头衔 | 无 | 双修道侣后进新时代，看头衔数 |
| `GetEras():GetEra()` | 换时代事件触发时是否已是新值 | 下回合开始会补 | 用高时代开局试境界；正常进古典看通知 |
| `GetPlayerVisibility(玩家):IsRevealed(地块)` | 脚本侧是否有 `IsRevealed` | 没有就按船 2 格内算看见 | 神风舟靠近新大陆，信仰增加一次 |
| `UnitManager.Kill(单位, false)` | 参数凭经验；会不会当场消失 | 还在就改用 `GetUnits():Destroy(单位)`；认准一个编号，不会删第二个 | 开局有开拓者、曲魂、韩立，没有勇士；之后造一个勇士，过回合、读档都还在 |
| `Events.UnitMoveComplete`、`UnitTeleported` | 瞬移后哪个会触发；`UnitMoved` 触发时坐标是否已更新 | 三个都接；全没收到时下回合开始会补 | 曲魂贴着韩立和走开，看韩立防御明细里的 +5 |
| `GameInfo.UnitAbilities[…].Inactive` | 读出来是 true 还是 1 | 两种都认；没设 Inactive 或没建 `ABILITY_LUOYUN_QUHUN_DANGZAI`，脚本就不管「替主挡灾」 | 同上 |

## 战败不死为什么是「重建」

没有查到能在单位死亡前拦截的接口。战斗结算时单位已经判死，再加血能不能救回来没有依据。所以做法是：平时把经验、晋升、试炼层数存在玩家属性里，死后在首都新生成一个韩立，再还原。单位编号会变，编队会散。
