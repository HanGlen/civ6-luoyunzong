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

## 同门故交（不会消失、不会被抢）

有依据的只有两条，都来自论坛：次数用完时会触发 `UnitRemovedFromMap`，单位到下回合前仍读得到、处于 `IsDelayedDeath`；被扣押的间谍仍占间谍名额。其余都要试。

| 函数 | 拿不准什么 | 坏了会怎样 / 回退 | 进游戏怎么验证 |
|---|---|---|---|
| `GetBuildCharges`、`ChangeBuildCharges`、`ChangeActionCharges` | 第一个资料标了脚本可用；第二个资料里没有；第三个改的是不是建造次数不清楚 | 改完会读一遍，没变就撤回并记日志「建造次数改不动」。那时她仍有数据给的 4 次，但政策、奇观加的次数可能丢 | 有「农奴制」时得到第一个建造者，应是 4+2 次 |
| `UnitMoveComplete` 时换人 | 新单位出现时只记下，等任意一个单位走完、或下回合开始再换。这时删旧单位、建新单位是否稳妥；买来的单位换完是否仍不能动 | 事件没来，下回合开始会补换 | 造、买各开一局试第一个建造者：动一下别的单位，她应换好；位置不变，移动力不变多 |
| `UnitChargesChanged`、`UnitRemovedFromMap` | 谁先谁后；`UnitChargesChanged` 最后一次是否会触发 | 两种顺序都能处理；都没报 0 次时，会在首都出现有次数的她 | 用光慕沛灵的次数：原地变留守版，只有一个 |
| `UnitCommandStarted` + `UNITCOMMAND_DELETE` | 点「删除单位」时脚本侧是否收得到 | **收不到就会把主动删除当成丢失**，下回合她在首都重新出现 | 删掉慕沛灵，过两回合，不应再出现 |
| `UnitCaptured`、被俘后的 `UnitAddedToMap` | 参数顺序：按资料是新主人、新编号、原主人、俘获者 | 两个都接，只记下，等有单位走完再收回；都没来时下回合开始扫一遍，把别人手里的拿掉 | 关掉数据里的 `CanRetreatWhenCaptured`，让蛮族抓她一次 |
| `UnitManager.Kill(单位, false)`、`GetUnits():Destroy(单位)` | 参数凭经验；是否当场消失 | 两个都试；删不掉会记日志「删不掉单位」，这时可能同时有两个 | 同上，看敌方手里还有没有 |
| `Events.SpyRemoved(间谍主人, 对方玩家)` | **间谍这块全靠它**。资料只有参数名，没说被杀、被扣、出远门时哪些会触发 | 没触发就不补，等于原版。只在对方是别的玩家、且有在册间谍不在地图上时才补 | 让间谍失败几次，被杀、被扣各看一次；再派间谍去远处，途中不应多出一个 |
| 间谍的 `GetName`、`SetVeteranName` | 显示的名字读哪个；重建后能不能沿用 | 名字可能变，等级不受影响 | 看补回来的间谍名字和晋升 |
| 赎回间谍 | 回来时编号变不变 | 按编号或「名字 + 晋升」认，认出就收掉。名字和晋升都读不准时会多一个 | 间谍被扣后去谈判赎回，总数应不变 |

做法是「重建」，不是「阻止」：没查到能在脚本里拦住被杀、被扣押的接口。被扣的那个仍关在对方手里、仍占名额，所以界面上间谍数可能显示超出上限；要等赎回或对方灭亡才会恢复。对方若拿他来谈判，不用理会。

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
| `Events.CapitalCityChanged`、`RemoveBuilding(序号)` | 事件的参数顺序；拆建筑在 `GetBuildings()` 还是 `GetBuildQueue()` 上 | 没有事件，下回合开始会给新首都补灵眼之树；拆不掉就记日志「拆不掉」，旧首都会多留一棵。首都被敌人占走时，那边的树管不到 | 丢掉或迁走首都，看新首都有树、旧首都没有 |
| `WorldBuilder.CityManager():SetPlotOwner(x, y, 玩家, 城市)` | 论坛说在脚本侧可用，曾被某版本弄坏又修好 | 改用 `plot:SetOwner`，但论坛说那样得到的地**城市不能派人工作** | 开山立派后建新城，看第二圈归属，并派市民去干活 |
| `GetGovernors():ChangeGovernorPoints(n)` | 1 点是否就是 1 个头衔 | 无 | 双修道侣后进新时代，看头衔数 |
| `GetEras():GetEra()` | 换时代事件触发时是否已是新值 | 下回合开始会补 | 用高时代开局试境界；正常进古典看通知 |
| `GetPlayerVisibility(玩家):IsRevealed(地块)` | 脚本侧是否有 `IsRevealed` | 没有就按船 2 格内算看见 | 神风舟靠近新大陆，信仰增加一次 |
| `Events.UnitMoveComplete`、`UnitTeleported` | 瞬移后哪个会触发；`UnitMoved` 触发时坐标是否已更新 | 三个都接；全没收到时下回合开始会补 | 曲魂贴着韩立和走开，看韩立防御明细里的 +5 |
| `GameInfo.UnitAbilities[…].Inactive` | 读出来是 true 还是 1 | 两种都认；没设 Inactive 或没建 `ABILITY_LUOYUN_QUHUN_DANGZAI`，脚本就不管「替主挡灾」 | 同上 |

## 战败不死为什么是「重建」

没有查到能在单位死亡前拦截的接口。战斗结算时单位已经判死，再加血能不能救回来没有依据。所以做法是：平时把经验、晋升、试炼层数存在玩家属性里，死后在首都新生成一个韩立，再还原。单位编号会变，编队会散。
