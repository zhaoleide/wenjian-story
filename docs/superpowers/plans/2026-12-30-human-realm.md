# 人间全境 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 同一次升级开放所有野外和主城的大地图。

**Architecture:** 区域编号保持稳定。碰撞、寻路、落地、地形和全图使用同一本地米制坐标表。只提交生成所需源代码和可直接加载的数据。

**Tech Stack:** Godot 4.7.2、GDScript、Blender 与 Python、macOS 12+。

**Spec:** [人间全境](../specs/2026-12-30-human-realm.md)

## Global Constraints

- 七处野外与主城各为 500 × 400 米，每处野外十二个猎场。
- 单人离线，保留三份存档和历史路石。松风台与限时秘境的旧战斗保留。
- 以下文件路径基于 native/songfeng/scripts，测试在 tools/songfeng/tests。单项验收命令为 `godot --headless --path native/songfeng --script "$PWD/tools/songfeng/tests/名称.gd" --quit-after 260 -- --probe`，必须退出 0 且没有错误。

## Review Focus

- 飞到地图四角仍能看到地面，能降落并步行返回。
- 从房角、洞口或河边起步不会原地卡住。
- 相同编号的路石在不同区域互不解锁。
- 旧角色在城内仍可打造，不会自动开战，独立试玩不写档。
- 低画质和窄窗口可以操作整张地图，跨图后不残留上一区的标记。

---

### 1. 空域、山水与道路

- [x] 新增 geography.gd 测试 `span.size.distance_to(Vector2(500,400)) < .02`、`Atlas.seek(Atlas.xz(Atlas.world(z,p))) == z` 和连续过桥。旧版失败。
- [x] 在 atlas.gd、country.gd、provinces.gd、footpaths.gd 和 soar.gd 中实现 `edge(zone:int, dir:Vector2)`、`level(zone:int,p:Vector2)`、`bound(zone:int,p:Vector2)` 与 `plan(z:int,start:Vector2,end:Vector2)`。更新行图投影，按实际间距检查飞行。
- [x] 复测 geography、outskirts 和 stormcoast，提交地图数据与通行规则。

### 2. 地表和街区

- [x] 在 landscapes.gd 测试 `root.is_visible_in_tree()`、`regions.clearance(Atlas.xz(at)) >= at.y + .85`，覆盖各图四边和多档画质。确认旧地面范围不足。
- [x] 由 tools/songfeng/province_bake.gd 生成分块场景，regions.gd、land.gd、sunlight.gd、province_view.gd 负责地面、建筑、植被、河桥与距离裁剪。地图水位、路面和碰撞均由任务一的数据驱动。
- [x] 复测 landscapes、budget、clearance 和 sunlight，提交场景与生成工具。

### 3. 野外猎场和新进度

- [x] 在 fieldbook.gd 测试每个野外 `w.guide(g,i)` 后 `w.camp == i and g.auto_hunt`、地图间独立保存与首领刷新。确认第九号地点原先仅在惊雷原有效。
- [x] 在 exploration.gd、trial.gd、stormbook.gd、main.gd 接通每个区域的站点和挑战。由 `snapshot() -> Dictionary` 和 `read(data:Dictionary,g) -> bool` 加载并校验独立记录。
- [x] 复测 fieldbook、stormroad、journey、profiletest 和旧版存档，提交玩法。

### 4. 城市、全图与试玩

- [x] 建立 citylife.gd 和 gazetteer.gd，从标题按键进入，验证 `g.zone == 4 and not g.auto_hunt`，测试路标、商铺、造访、传送、暂停、恢复和返回旧角色。确认旧城无法跨街区移动。
- [x] town.gd 管理城内交互。survey.gd、stormchart.gd、hud.gd、main.gd 与 travel_ui.gd 使用 `open(g)`、`select(g,i:int)`、`receive(app,id:String)`，相同坐标投影标记和输入。保留铁匠附近快捷键。
- [x] 复测 citylife、gazetteer、navigation、travellers、stormchart、survey。逐图查看实际截图，提交最终界面与版本说明。

### 5. Mac 交付

- [x] 在 edition.gd 检查 `application/config/version == "1.7.0"` 和包内资源清单。验证旧版失败，更新 project.godot、说明、导出和发布配置。
- [x] 运行 `python3 tools/songfeng/test.py` 和 `python3 tools/songfeng/package_mac.py output/v17/final/distribution/Wenjian-Songfeng-macOS.zip`。核实全部套件、可执行文件、签名和资源封装。
- [x] 检查变更和 GitHub 发布配置，验证七份由 1.6 公开包创建的存档。

**发布验收**　审查完成后推送 main，从 GitHub 公开链接重新下载，核对发布标签、提交、文件摘要和下载包中的存档兼容，重跑完整测试。
