# 技术架构与实施路线

## 1. 架构原则

本文件定义完整版实现的目标结构。实施前必须先审计现有工程脚本和场景，保留已验证功能，逐步迁移，不直接假设现有文件结构与本文完全一致。

建议逻辑分层：

- **World**：场景切换、区域边界、时间、季节、天气、环境表现。
- **Actors**：玩家控制、角色动画、碰撞、NPC实体与遮挡排序。
- **Simulation**：NPC日程、关系、经济、生活、技能、物品。
- **Narrative**：任务、对话、事件演出、分支与记忆。
- **Activities**：小游戏、节日活动、钓鱼等可插拔活动。
- **Presentation**：HUD、背包、日历、地图、记忆簿、设置。
- **Persistence**：版本化存档、迁移、自动/手动保存。

## 2. 全局单一数据源

建议使用一个明确的游戏状态入口（例如 GameState Autoload），避免每个系统各自保存互相冲突的时间、任务或关系副本。

核心状态至少包含：
- calendar：年/月/日、季节、星期、时段、分钟。
- weather：当日天气与环境状态。
- player：位置、朝向、技能、体力/状态、金钱、背包。
- world：当前区域、已解锁区域、可互动对象状态。
- npcs：角色位置、日程节点、关系、事件标记。
- quests：任务阶段、目标、分支、完成/错过状态。
- home：住房等级、家具及摆放位置、储物。
- collections：收藏品与图鉴。
- memories：按时间排序的关键生活事件。
- minigames：解锁情况、记录、棋谱/关卡进度。

## 3. 数据驱动格式

人物、日程、任务、物品、对话、配方、小游戏关卡优先采用 JSON/资源文件描述，逻辑由通用系统解释。数据需有稳定 ID、版本和校验；避免在多个脚本硬编码同一人物或任务信息。

### 任务最小字段
- id、title、chapter、summary
- prerequisites、start_conditions
- objectives、steps、branches
- completion_conditions、missable_policy
- rewards、memory_event
- related_npcs、related_locations

### NPC最小字段
- id、display_name、role、home_location
- personality、likes、dislikes
- daily_schedule、seasonal_overrides、weather_overrides
- relationship_profile、story_flags、dialogue_sets

### 物品最小字段
- id、name、category、description
- icon、stack_limit、sell_value、buy_value
- use_effect、quest_tags、historical_notes

## 4. 系统事件接口

系统之间通过明确事件通信，例如：
- day_started / time_advanced
- weather_changed / season_changed
- player_entered_location
- npc_schedule_changed
- relationship_changed
- item_added / item_removed
- quest_started / quest_step_completed / quest_completed
- minigame_started / minigame_finished
- memory_recorded

事件必须避免重复触发；关键事件应可存档恢复。

## 5. 存档规范

- JSON或Godot Resource均可，需有 schema_version。
- 原子写入临时文件后替换正式存档，避免中断损坏。
- 至少保留多个手动档位与自动存档。
- 载入时校验字段、ID和资源引用；未知字段可兼容忽略，旧版本通过迁移函数升级。
- 重要节点自动保存：睡觉跨日、章节节点、重大关系事件、小游戏完成后按需保存。
- 不把资源路径、运行时对象引用或临时节点实例直接序列化。

## 6. 手机端要求

- 横屏、触控摇杆移动、独立交互键。
- 背包、任务、地图、日历、记忆簿可快速打开关闭。
- UI安全边距适配不同屏幕比例，按钮足够大。
- 场景资源按区域分组，控制纹理尺寸和内存。
- 避免高频创建销毁节点；NPC远离玩家时降低更新频率，但日程结果保持正确。

## 7. 开发里程碑（均属于完整版内部开发）

A. 工程审计与稳定基线：列出场景/脚本/资源/输入/存档现状，确认真实入口与依赖。  
B. 核心架构：全局时间、状态、事件、版本化存档、数据加载器。  
C. 世界与角色：玩家移动/碰撞/遮挡、地图切换、NPC日程与行为。  
D. 生活循环：交互、背包、物品、烹饪、工作、住房、经济。  
E. 叙事内容：主线、人物线、对话演出、任务和记忆簿。  
F. 长期系统：技能、收藏、季节天气、节日、经营。  
G. 活动玩法：象棋、消除、机械解谜、寻物、拼图、钓鱼、弹珠等。  
H. 内容整合与质量：性能、兼容、真机测试、平衡和最终发布。

## 8. 每次提交验收

- Godot headless 导入无解析错误。
- 所有引用资源存在，数据文件可解析。
- 关键逻辑有自动测试或可重复的验收步骤。
- Android APK成功导出。
- 真机检查横屏、输入、帧率、内存、UI和存档。
- 对画面/动画/碰撞必须进行实际视觉验收；不得仅凭构建通过宣布完成。

## 9. 首轮实施任务

1. 盘点现有 project.godot、主场景、main.gd、其他脚本、资源与存档方式。
2. 记录现有可复用功能和技术债，不删除现有内容。
3. 确认玩家输入、摄像机、碰撞、NPC创建、场景切换和任务系统的实际实现。
4. 建立数据/架构目录时先做最小可验证改动，并让 CI 自动校验。
5. 再按依赖顺序逐项迁移，不在未核对现有代码前大规模重写。

## 10. 已建立的可复用系统模块（待接入主循环）

目前新增了三个独立 GDScript 模块，先以小范围、可测试的方式建立核心规则，再接入现有主场景，避免一次性改写主脚本：

- `scripts/systems/relationship_model.gd`：熟悉度、信任、亲近、尊重四维关系；礼物不直接增加信任；守诺、共同活动、帮助和道歉分别产生不同影响；支持关系数据序列化。
- `scripts/systems/memory_book.gd`：按日期排序、按人物/章节标签检索、去重和序列化；只接受真实游戏事件写入，不自动伪造回忆。
- `scripts/systems/npc_schedule.gd`：按星期、季节、天气、分钟解析 NPC 当前活动，支持跨午夜时段与优先级。

这三个模块目前是独立逻辑，不应误报为已显示在游戏 UI 或已驱动 NPC。下一步必须从主场景接入唯一游戏状态，并用实际人物数据调用它们。

自动 APK 构建已改为手动触发，避免每次内容提交都浪费时间在导出上。手动验证流程会先运行 Godot 导入检查和 gameplay system tests，再导出 APK；验收重点仍是游戏体验，不是 APK 产出本身。

