# 胡同里的春天：1982

## 当前版本：参考图重制版（独立工程）

旧版初版已停止作为视觉基准。重制工作在独立分支 `reference-art-rebuild` 进行，不覆盖 `main` 旧工程。

- [参考图重制规范](docs/REFERENCE_ART_REBUILD.md)
- [完整版游戏设计总纲](docs/GAME_DESIGN_MASTER.md)
- [技术架构](docs/TECHNICAL_ARCHITECTURE.md)

## 第一轮工程包

独立 Godot 4.3 工程已整理为 `Hutong1982-reference-rebuild-source.zip`，内含 `rebuild/` 项目目录、场景底图、主角素材、触控 UI、交互、碰撞和存档框架。

**首次导入：** 将工程 ZIP 上传到本仓库 `reference-art-rebuild` 分支根目录，文件名必须是 `Hutong1982-reference-rebuild-source.zip`。提交后会触发 `Rebuild Android First Slice` 工作流；也可以在 Actions 页面手动运行。

构建产物名称：`Hutong1982-Reference-Rebuild-Android`。

## 诚实的开发状态

当前只是重制工程第一轮垂直切片，不是第一版成品：
- 已有高细节老街底图、单帧主角素材、角色移动与基础碰撞、手机方向键、交互面板、背包、时间/体力/金钱 HUD、自动存档。
- 尚未完成四方向角色动画、独立前后景遮挡层、六名以上独立 NPC 与日程、完整商店交易、任务链、动态环境、真机测试。
- 背景当前仍是一张底图；尚不能把它当作完成了分层遮挡的可自由穿行场景。
- 自动导出成功不代表美术验收或手机验收通过。

第一阶段只做清河县老街，先把画风、人物、移动、遮挡和交互做好，再扩展其他地图。
