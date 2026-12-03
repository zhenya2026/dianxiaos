# 胡同里的春天：1982

Godot 4.3 · Android ARM64 · 横屏像素生活模拟 RPG

## 项目文档

- [第一版范围与验收标准](docs/FIRST_VERSION_SCOPE.md)
- [游戏设计总纲](docs/GAME_DESIGN_MASTER.md)
- [技术架构与实施路线](docs/TECHNICAL_ARCHITECTURE.md)

## 项目结构

- Godot 基础工程：`Hutong1982_安卓导出准备_v0.3.1.zip`
- 场景与人物迁移素材：`1982场景与人物素材迁移包.zip`
- 运行时代码生成：`.github/scripts/apply_overhaul.py`
- 美术与角色动画接入：`.github/scripts/integrate_migration_art.py`
- 系统数据：`data/`
- 游戏系统：`scripts/systems/`
- 自动化测试：`tests/test_gameplay_systems.gd`

## 自动验证

向 main 分支提交代码后，GitHub Actions 会自动：
1. 恢复 Godot 工程并应用运行时代码；
2. 接入提供的 1982 场景图和角色动画；
3. 使用 Godot 4.3 headless 导入工程并检查脚本；
4. 运行 NPC 日程、寻路、人物关系、对话和数据系统测试。

工作流：Actions → First Version Gameplay Validation。

## Android APK

工作流：Actions → Build Android APK → Run workflow。  
完成后下载名为 `Hutong1982-Android-APK` 的构建产物。

Package：`com.qinghe.hutong1982`

注意：headless 验证通过不等于 Android 真机验收通过。第一版仍需在手机上检查触控、画面、碰撞、场景切换和存档读档。
