# APK 一手拆解记录（Stardew Valley Android 1.6.15.1）

> 分析对象：用户上传的 `xx.apk`。本文件记录从该 APK 二进制直接读取的事实，以及从资源类型/文件布局得出的有限推断。它不包含原游戏对白、人物路线、完整资源、地图或代码的复制品。所有数量均来自本次本地 ZIP/XNB 盘点。

## 1. APK 身份与运行时

| 项目 | APK 实测结果 |
|---|---|
| 文件大小 | 428,734,744 bytes（约 408.87 MiB） |
| ZIP 条目 | 3,707 |
| 解压后条目总大小 | 432,380,269 bytes |
| 包名 | `com.chucklefish.stardewvalley` |
| versionName / versionCode | `1.6.15.1` / `243` |
| minSdk / targetSdk | 21 / 35 |
| classes.dex | 4,624,084 bytes |
| `.xnb` 文件 | 3,550 |
| native `.so` 文件 | 93 |

### 技术栈证据

APK 中存在以下原生 AOT 运行库：

- `libaot-StardewValley.dll.so`（约 21.6 MB）
- `libaot-StardewValley.GameData.dll.so`
- `libaot-MonoGame.Framework.dll.so`（约 2.0 MB）
- `libaot-xTile.dll.so`
- 同时存在 Mono / Xamarin Android 运行时库。

**结论：**这是以 C# 游戏程序集经 Native AOT 编译、运行在 MonoGame 和 xTile 资源体系上的 Android 版本，不是 Godot 项目。APK 中的游戏主程序集以原生 AOT 形式存在；本轮已完成 Manifest、二进制目录、XNB 资源与数据容器分析，但没有声称还原出完整 C# 源代码或原生机器码的全部逻辑。

## 2. 资源目录实测

| 资源目录 | 文件数 |
|---|---:|
| `assets/Content/Characters` | 872 |
| `assets/Content/Data`（含子目录） | 851 |
| `assets/Content/Strings` | 732 |
| `assets/Content/Maps` | 563 |
| `assets/Content/LooseSprites` | 156 |
| `assets/Content/Portraits` | 101 |
| `assets/Content/Minigames` | 53 |
| `assets/Content/Fonts` | 50 |
| `assets/Content/Buildings` | 47 |
| `assets/Content/Animals` | 43 |
| `assets/Content/TileSheets` | 41 |

整个 APK 中共盘点到 3,550 个 XNB 文件。XNB 文件头实测为 Android 平台标记 `a`、格式版本 5、压缩标记 `0x40`；该标记对应 LZ4。已使用 LZ4 block 解压并解析了多个数据文件，解压结果与头部声明的长度一致。

## 3. 69 张逻辑数据表：APK 直接核验

在 `assets/Content/Data/` 根目录，按语言后缀归并后得到 **69 个逻辑数据表名称**。根目录共有 190 个 XNB 文件，额外文件主要来自多语言版本。

```text
Achievements
AdditionalFarms
AdditionalLanguages
AdditionalWallpaperFlooring
AquariumFish
AudioChanges
BigCraftables
Boots
Buffs
Buildings
Bundles
ChairTiles
Characters
ConcessionTastes
Concessions
CookingRecipes
CraftingRecipes
Crops
EngagementDialogue
ExtraDialogue
FarmAnimals
Fences
Fish
FishPondData
FloorsAndPaths
FruitTrees
Furniture
GarbageCans
GiantCrops
HairData
HomeRenovations
IncomingPhoneCalls
JukeboxTracks
LocationContexts
Locations
LostItemsShop
Machines
MakeoverOutfits
Mannequins
Minecarts
MonsterSlayerQuests
Monsters
Movies
MoviesReactions
MuseumRewards
NPCGiftTastes
Objects
PaintData
Pants
PassiveFestivals
Pets
Powers
Quests
RandomBundles
SecretNotes
Shirts
Shops
SpecialOrders
TailoringRecipes
Tools
TriggerActions
Trinkets
Weapons
Weddings
WildTrees
WorldMap
animationDescriptions
hats
mail
```

### 从 XNB 类型读取器中直接核验到的强类型结构

以下是文件头中的根类型/嵌套读取器名称，不等同于完整字段清单：

| 数据文件 | 根记录类型或容器 | 读取器中可见的嵌套结构 |
|---|---|---|
| `Characters` | Dictionary<string, CharacterData> | NpcLanguage、Gender、NpcAge、NpcManner、NpcSocialAnxiety、NpcOptimism、CharacterHomeData、CharacterAppearanceData、CharacterShadowData、配偶房间/庭院数据 |
| `Crops` | Dictionary<string, CropData> | Season 列表、PlantableRule、PlantableRuleContext、PlantableResult、HarvestMethod、数值/布尔/可空字段 |
| `Objects` | Dictionary<string, ObjectData> | ObjectBuffData、ObjectGeodeDropData、条件生成物品与数量修正 |
| `Shops` | Dictionary<string, ShopData> | ShopOwnerData、ShopDialogueData、ShopThemeData、StackSizeVisibility、数量修正 |
| `Buildings` | Dictionary<string, BuildingData> | BuildingSkin、BuildingMaterial、BuildingPlacementTile、IndoorItemMove、IndoorItemAdd、BuildingChest |
| `Machines` | Dictionary<string, MachineData> | MachineOutputRule、MachineOutputTriggerRule、MachineItemOutput、MachineEffects、MachineSoundData、MachineLight |
| `Fish` | Dictionary<string, string> | 该样本仍使用字符串行记录，而非 CropData/CharacterData 同类强类型对象 |
| `NPCGiftTastes` | Dictionary<string, string> | 字符串分组记录；样本含 Universal_Love、Universal_Like、Universal_Neutral、Universal_Dislike 等 key |
| `Locations` | Dictionary<string, LocationData> | CreateLocationData、ArtifactSpotDropData、FishAreaData、SpawnFishData、SpawnForageData、LocationMusicData |
| `FarmAnimals` | Dictionary / FarmAnimalData | 性别、替代购买动物、收获类型、产物、皮肤、阴影数据 |
| `WildTrees` | Dictionary / WildTreeData | 贴图、种子掉落、砍伐掉落、生长阶段等类型 |
| `SpecialOrders` | Dictionary / SpecialOrderData | QuestDuration、RandomizedElement、ObjectiveData、RewardData |

**重要区别：**XNB 读取器列表可以证实类型系统、枚举和嵌套对象存在，但并不会单独给出每个属性的名称、默认值、主外键和业务优先级。因此本报告不把类型读取器冒充成完整 schema。完整字段还需要结合对象序列化顺序、类型元数据和逐项数据解析继续核验。

## 4. NPC 日程：33 份文件、421 个条件变体

直接解压 `assets/Content/Characters/schedules/` 后：

- 33 份文件：32 个居民文件 + 1 个 template。
- 合计 421 个字典 key / 日程变体。
- 统计到 71 处 `GOTO` 跳转。
- 文件类型为 `Dictionary<string,string>`。
- 时间表值由多个以 `/` 分隔的行程段构成。

从样本观察到的行程段结构可抽象为：

```text
时间 地图ID 瓦片X 瓦片Y 朝向 [动作标记] [对白/文本资源引用]
```

已观察到的条件 key 类型包括：季节、星期、特定日期、天气、节日、婚后状态，以及日期/季节组合；也存在雨天分支、备用日程和 GOTO 跳转。日程行程段会引用地图名和瓦片坐标，部分段附带动作姿态或文本资源 key。

**尚未完全确认：**条件变体的全局优先级、所有条件表达式的完整语法、每个朝向数字与方向的映射、GOTO 循环保护规则。这些不应凭少量样本推断。

## 5. 事件数据：按地点组织，命令流可解析

`assets/Content/Data/Events/` 中共有 529 个 XNB 文件，归并语言后缀后得到 45 个地点事件文件名。

- `Town.xnb` 实测为 `Dictionary<string,string>`，含 28 个事件/片段条目。
- `SeedShop.xnb` 实测为同类字典，含 8 个条目。
- 字典 key 中可见条件标记；value 是以斜杠分隔的事件命令流。
- 在 Town 样本中统计到的命令类型包括：pause、faceDirection、speak、move、positionOffset、emote、playSound、showFrame、warp、viewport、animate、jump、textAboveHead、stopAnimation、advancedMove、skippable、speed、specificTemporarySprite、shake、globalFade、question、fork 等。

这证明事件不仅是纯对白，而是由角色定位、移动、表情、动画、镜头、声音、分支和结束控制组成的演出脚本。命令清单是从样本事件中提取的，不代表所有命令均已穷尽，也不把原对白写入项目。

## 6. 节日数据

`assets/Content/Data/Festivals/` 共 108 个 XNB，归并语言后缀后有 9 个逻辑文件：

- FestivalDates
- spring13、spring24
- summer11、summer28
- fall16、fall27
- winter8、winter25

`FestivalDates.xnb` 实测为 `Dictionary<string,string>`，样本中含 8 个日期到节日名称的映射。节日场景文件也以字典组织；`spring13.xnb` 样本含 82 个键值项，可见 name、conditions、set-up 等结构性 key。节日数据不仅负责日期，还承载场景初始化、参与者布置和阶段演出。

## 7. 钓鱼与礼物数据样本

- `Fish.xnb` 解压后为 `Dictionary<string,string>`，实测 74 条记录。样本字符串行可见鱼名、难度、运动类型、尺寸/时段/季节/天气及后续数值参数；字段分隔符为斜杠。
- `NPCGiftTastes.xnb` 解压后为 `Dictionary<string,string>`，实测 39 个分组 key；包含通用喜爱、喜欢、中立、讨厌等分组，以及个人覆盖分组。
- 这与“通用规则 + 个人差异覆盖”的数据组织思路一致，但本项目只吸收这种组织方式，不导入原物品 ID、角色偏好或对白。

## 8. 地图：xTile 二进制地图、图层、出口和瓦片属性

`assets/Content/Maps/` 共 563 个 XNB，归并语言后缀后得到 375 个逻辑地图/图集名称。样本地图根读取器为 `xTile.Pipeline.TideReader`，解压后包含 `tBIN10` 标记。

在 SeedShop、Town、Farm、Beach、Forest 样本中观察到：

- 图层名：DayTiles、NightTiles、Back、Back2、Buildings、Front、AlwaysFront、Paths、Light 等。
- 季节对象层：Spring_Objects、Summer_Objects、Fall_Objects、Winter_Objects。
- 地图出口属性：Warp，包含当前瓦片坐标、目标地图名和目标瓦片坐标。
- 瓦片自定义属性：Type、Passable、Water、Spawnable、Diggable、Buildable、CanPlantTrees、NoSpawn、PathType 等。
- 地图内可见 Action 属性，例如 Message、Door、Warp 等交互类型。

这进一步证实地图是多层瓦片与对象属性组合，而不是一张不可交互的背景图。具体图层的渲染顺序和所有属性语义仍需按地图与引擎代码逐项核验。

## 9. 对《胡同里的春天：1982》的直接迁移决策

我们只迁移设计模式和数据组织，不迁移受保护的原始角色、路线、剧情、对白、地图、图像、音乐或可执行代码。

1. **NPC 主表 + 一人一份日程**：已新增 `game/data/npc/characters.json`，将七名清河居民的 ID、姓名、身份、移动类型、出生点、素材和尺寸从主场景脚本分离；日程仍由独立文件提供。
2. **独立加载与验证**：已新增 `game/scripts/npc_catalog.gd`，校验角色 ID、姓名、素材路径、坐标、尺寸和日程索引引用。
3. **场景按数据生成居民**：`main.gd` 已改为读取 NPC 主表创建动态/静态居民，不再在场景初始化处硬编码七次角色创建调用。
4. **兼容旧接口**：现有 `NPC_SCHEDULE.state_for(display_name, minute)` 保留，先迁移数据来源，不在这一轮同时重写行为逻辑。
5. **自动测试**：新增 `game/tests/test_npc_catalog.gd`，并把该测试加入 Godot CI。
6. **下一轮**：继续将物品/商店/配方/礼物喜好迁出 `main.gd`，再迁移任务与事件；之后建立 TileMap 场景、出口和自定义瓦片属性。

## 10. 证据边界与待办

| 项目 | 状态 |
|---|---|
| APK Manifest、包名、版本、SDK | 已直接解析 |
| ZIP 文件数、目录和扩展名盘点 | 已直接解析 |
| XNB 压缩头与 LZ4 解压 | 已直接解析并校验解压长度 |
| 69 个逻辑数据表名称 | 已直接盘点 |
| 主要数据表根读取器和嵌套类型 | 已直接读取 XNB reader metadata |
| 33 份 NPC 日程字典、421 个变体 | 已直接解码 |
| 529 个地点事件文件、样本命令类型 | 已直接盘点/抽样解析 |
| 节日索引与样本节日文件 | 已直接解码 |
| 563 张地图文件及 xTile/tBIN 样本 | 已直接盘点/抽样解压 |
| 所有 69 张表完整字段名、默认值、引用约束 | 未完成；读取器列表不能独立证明完整字段名 |
| 所有事件触发条件优先级与完整命令语法 | 未完成 |
| 完整原生 AOT 逻辑反汇编 | 未完成；本轮未声称已反编译出原始 C# 源码 |
| Godot 运行时测试和 APK 构建 | 等待 CI runner 真正执行 |

**工程原则：**把 APK 当作架构研究样本；将抽象出的系统以本项目原创 JSON、GDScript、场景和美术实现。不要把原始 XNB、人物/地图/对白/音乐素材或反编译代码提交到我们的游戏仓库。


## 11. 清河项目第二轮数据迁移（2026-12-04）

在第一轮 NPC 主表落地后，又将七名居民的礼物偏好与个人礼物反馈迁入同一居民 JSON：

- 每名居民现在有独立的 `gift_profile.favorite_item`、`gift_profile.memory`、`gift_profile.response`。
- `npc_catalog.gd` 校验礼物档案字段，并通过 `gift_profile_for_id()` 提供读取接口。
- `main.gd` 的送礼逻辑不再依赖硬编码的 `NPC_GIFT_PREFERENCES` 与 `NPC_FAVORITE_GIFT_STORIES` 两张常量表。
- `test_npc_catalog.gd` 已增加礼物字段验证；CI 的静态检查也已切换到新数据接口。

**静态一致性检查结果：**7 名居民、7 个唯一 ID；7 个 schedule_id 均与日程索引中的 ID/姓名匹配；出生点和初始目标均为有限二维坐标；素材文件名均属于当前迁移包已有素材；主场景已经使用 NPC_CATALOG 创建居民，旧的七次硬编码创建调用已移除。

**运行测试状态：**最新 GitHub Actions run `47175842219` 仍在 runner 分配阶段失败（`steps=[]`、`runner_id=0`），并未启动 Godot。因此上述静态检查通过不等于 Godot 运行时测试通过；不能据此宣称 APK 已构建或游戏已运行验收。


## 12. 生活模拟经济数据第三轮迁移（2026-12-04）

依据 APK 中 Objects、Shops、CookingRecipes、NPCGiftTastes 等数据表所体现的数据驱动分层方式，清河项目开始迁移自己的生活模拟数据：

- 新增 `game/data/economy/catalog.json`：食品恢复效果、供销社商品售价、集市出售价格、三种家常菜配方。
- 新增 `game/scripts/game_catalog.gd`：统一加载并校验价格、食物效果、配方原料/产出/消耗和反馈文本。
- `main.gd` 不再硬编码 FOOD_EFFECTS、DEPARTMENT_GOODS、MARKET_SELL_PRICES、COOKING_RECIPES 四张常量表；启动时从 JSON 目录加载。
- NPC 最喜欢的礼物与个人反馈也已从主脚本常量迁入居民主表的 gift_profile。
- 新增 `game/tests/test_game_catalog.gd` 并加入 CI。

**静态一致性检查：**四个经济数据分区均存在；所有售价为正数；所有配方均有原料和正数产出；七名居民均具备完整礼物档案；主场景已移除四张经济硬编码表及两张礼物硬编码表。Godot 运行时结果仍等待 runner 正常启动。
