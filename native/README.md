# 问剑山海 · 松风台

**0.3.1 · Godot 4.7.2 · macOS 原生试玩**

**[下载最新 Mac 试玩包](https://github.com/zhaoleide/wenjian-story/releases/latest/download/Wenjian-Songfeng-macOS.zip)** · [最新版本说明](https://github.com/zhaoleide/wenjian-story/releases/latest) · [全部版本](https://github.com/zhaoleide/wenjian-story/releases)

云行舟从松风台出发，御剑前往照水镇，穿过翠竹谷和流霞泽，最终登上凌霄阙。这是单人离线的战斗与探索试玩版，进度保存在本机。[网页版《归灯》](https://zhaoleide.github.io/wenjian-story/)独立运行，二者不共用存档。

![御剑接近照水镇，在问道碑前参悟](screens/bazaar.png)

## 从这里开始

在 GitHub Releases 的附件里选 `Wenjian-Songfeng-macOS.zip`。更新时先退出旧版，再用新应用替换旧应用。存档保存在应用外，建议跨版本更新前先备份。想核对文件完整性，可将同一版的 `.zip` 和 `.zip.sha256` 放在同一目录，打开终端进入该目录，执行 `shasum -a 256 -c Wenjian-Songfeng-macOS.zip.sha256`。

1. Mac 上解压试玩包，将应用拖入「应用程序」，双击运行。支持 Apple 芯片和 Intel，最低系统版本设为 macOS 12，无需安装引擎或登录。试玩包为本地临时签名，未经过 Apple 公证。系统提示无法验证开发者时，请先确认来源，再到「系统设置 → 隐私与安全性」选择「仍要打开」。如提示损坏或恶意软件，请停止打开。
2. 想先看造型，按 **K** 选择任一境界，或按 **I** 试穿单件、整套装备。拖动旋转，滚轮或触控板捏合缩放。按 **Esc** 结束试穿。
3. 从标题按 **U** 直接自动修行。云行舟会追击、施法、避开预警、拾取和换装。妖灵持续刷新，击败首领后开启下一层或下一轮。再次按 **U** 或移动即可接手。
4. 左上方显示下一项历练。完成任务后按 **K**，点「突破」或按回车，获得新衣装、剑诀和灵玉。按 **M** 打开地图，默认选中历练目的地，按回车御剑前往。照水镇为休战区，离开后可按 **U** 继续修行。

## 五境与剑诀

![五境同览，保持初始装备与相机相同，对比四次突破后的外观](screens/lineup.png)

等级上限 99。满级后继续获得装备与灵玉，击杀提示改为实际获得的灵玉。等级和境界分别记录。完成当前境界的任务后需要手动确认突破，下一段斩妖历练从突破时开始。问道碑和两枚潮印可提前收集。

| 境界 | 最低等级 | 历练 | 造型 | 新招式 |
| --- | ---: | --- | --- | --- |
| 炼气 | 1 | 初入松风台 | 青玉行舟，青玉簪与白绫长裙 | 初始五式 |
| 筑基 | 3 | 击败松风台的五尾灵君 | 碧羽凌霄，孔雀翎冠与碧羽披风 | Z 莲华护体，回复与护盾 |
| 金丹 | 8 | 拜访照水镇问道碑，在翠竹谷斩妖 6 只并击败鹿君 | 丹凤照夜，丹凤金冠与朱羽长翎 | X 丹凤燎原，双翼连斩与灼烧 |
| 元婴 | 16 | 在流霞泽收齐汐月印与朝露印，斩妖 8 只并击败鸾主 | 月下霓裳，霜紫长发与月轮霞帔 | V 霜月凝，冻结目标周围的妖灵 |
| 化神 | 28 | 通过凌霄阙限时挑战 | 金乌临世，银发日冕与金乌羽翼 | G 万剑归宗，剑阵合围与残血追击 |

每次突破会自动换上新造型。按 **K** 选已解锁的境界，点「换上」可将旧衣装带入战斗和御剑。换衣不扣灵玉，保留当前境界、装备、属性和剑诀。未达成的境界只能试穿。穿上筑基及以上的衣装后，点「重温突破」可回看演出，不会再次领取奖励。

![化神时举剑，日轮与剑阵在身后展开](screens/ascend.png)

## 战利品与铸造

按 **B** 查看属性、同品共鸣和淬炼费用。剑、戒、衣、佩各五款，实际换装会改变剑身、臂甲、外裳、腰佩、流苏和剑光。等级色依次为凡品绿、青品蓝、玄品紫、绝品橙、仙品红。两件同品增加 5.4% 攻击，四件再增加 7.2 个百分点的会心率。

- 每款保留最高评分，重复的低分装备转化为灵玉。淬炼跟随部位，每次增加 1 分，最多 50 次。
- 默认按评分自动换装。偏爱某件时，在 **I** 图鉴中点「穿戴并锁定」，该部位仍会自动穿上同款更高分的装备。点「恢复自动穿戴」取消。
- 在 **M** 地图选「铸剑坊」。落地后按 **Y**，选中装备即可花费灵玉定制。能铸造的最高品质由境界决定。

## 战斗与探索

| 操作 | 按键 |
| --- | --- |
| 手动入场、移动 | 回车、W A S D |
| 追击、切换目标 | 左键点选妖灵、Tab |
| 流云三段连击 | J 或鼠标左键，长按连击 |
| 穿林、回雪、剑落天门 | Q、E、R，剑意满时可用 R |
| 踏风闪避 | 空格或 Shift，可中断出招 |
| 自由御剑、降落 | F 起降，WASD 飞行，空格上升，Shift 下降，C 重置镜头 |
| 地图引路 | M 打开，↑ ↓ 选择，回车出发。WASD 接手，Esc 回到起点 |
| 御剑巡游 | P 进入或退出，空格悬停或继续，C 重置镜头 |
| 角色赏鉴 | T，1 近景，2 全身，方向键切换动作 |
| 日夜和界面 | L 清晨或月夜，H 隐藏或恢复界面 |
| 暂停、偏好设置 | Esc，默认「均衡」，另有「流畅」和「精细」 |
| 显示帧率、切换全屏 | F3、F11，Mac 上可能要同时按 Fn |

凌霄阙 16 级开放。90 秒内击退两拨剑卫与守阙人，必得一件仙品和额外 136 灵玉。倒地扣 4 秒。留意脚下预警，守阙人半血后会从前后补剑，可以斜向闪开。按 **Y** 再战，自动修行时会在 5 秒后重试。按 **U** 可以停止重试。

![守阙人第二阶段的十字剑阵](screens/warden.png)

## 进度

关闭游戏、休眠和合盖期间不结算。切换到其他应用时，手动战斗暂停，自动修行可继续。地图、设置、赏鉴、装备和飞行期间暂停遭遇。按 Esc 取消飞行会恢复出发时的战斗，跨区落地后开始当地遭遇。下次启动从标题进入松风台当前层。

macOS 存档位于 `~/Library/Application Support/Godot/app_userdata/问剑山海 · 松风台/`。主存档是 terrace.json，备份是 terrace-previous.json。0.3.1 可继续使用 0.3.0 的存档，首次穿戴已达成的最高境界衣装。旧版 0.2.0 的等级、灵玉、装备和爬塔进度一并保留，已通关的第一层首领可抵扣筑基任务。升级后请继续使用新版，避免旧客户端覆盖新进度。

## 开发与打包

从仓库根目录执行以下命令。已提交模型、贴图和字体子集，普通运行、测试和打包无需 Blender 或下载外部模型。用 Godot 导入 [songfeng/project.godot](songfeng/project.godot)，按 F6 运行打开的 [Songfeng.tscn](songfeng/scene/Songfeng.tscn)，或按 F5 启动工程。场景在运行时读取 [Terrace.json](songfeng/art/Terrace.json) 并通过 [regions.gd](songfeng/scripts/regions.gd) 生成周边区域。

```bash
godot --headless --editor --path native/songfeng --import
godot --path native/songfeng
python3 tools/songfeng/check_models.py
python3 tools/songfeng/test.py
```

打包使用 Godot 4.7.2 对应的官方 macOS 导出模板、Python 3 和 [apple-codesign](https://github.com/indygreg/apple-platform-rs) 提供的 `rcodesign`。本次使用 0.29.0。构建脚本会生成 arm64 和 x86_64 通用应用，添加本地临时签名，核对签名中的代码页、资源摘要与可执行权限，直接加载包内 PCK 运行 14 组测试，再写入发行 ZIP。这些检查不涵盖 macOS 的 Gatekeeper 和实机 Metal 性能。

```bash
python3 tools/songfeng/package_mac.py
python3 tools/songfeng/check_macos.py output/songfeng/问剑山海-松风台-Mac.zip
```

### 在 GitHub 发布 Mac 试玩包

[主分支发布流程](../.github/workflows/deploy.yml)会将 `main` 和上一个已发布的松风台版本比较。客户端、打包工具或试玩说明更新时，独立构建 Mac 版。只改网页或普通文档会跳过 Mac 打包。网页部署和 Mac 构建各自运行。开始新版本时，同步更新 `project.godot`、`export_presets.cfg` 和 `tools/songfeng/play-mac.txt` 的版本号。

构建机运行 `bash tools/songfeng/ci_macos.sh`，核对 Godot、模板及签名工具的 SHA-256 后，导出通用包并检查应用签名和游戏数据。只有发布步骤有仓库写权限。它将 ZIP 和校验文件上传到 GitHub Releases 草稿，下载比对一致后再公开。发布标签含版本号与提交短编号。构建或校验失败时，固定链接继续提供上一次成功发布的包。可在 Actions 中查看构建日志，修复后推送到 `main` 或手动重新运行该流程。

### 测试与录制

[战斗模拟](songfeng/scripts/trial.gd)、[本机存档](songfeng/scripts/save.gd)、[角色和场景](songfeng/scripts/main.gd)、[巡游航线](songfeng/scripts/flight.gd)分别维护。[测试](../tools/songfeng/tests)覆盖手动和自动技能、衣装与境界、全历练流程、首领预警、坏档恢复、菜单和鼠标操作、巡游与航线避障、退场时尚未拾取的掉落，以及半小时模拟。测试使用独立临时存档。

可选的三小时加速模拟会检查满级后是否仍有掉落，每分钟用一份新建角色数据读取存档并逐项比对。也可指定窗口尺寸，验证突破、换装和回放操作，并逐帧检查突破时剑尖是否始终可见。

```bash
godot --headless --path native/songfeng --script "$PWD/tools/songfeng/tests/endurance.gd" -- --probe --long
godot --headless --path native/songfeng --script "$PWD/tools/songfeng/tests/advancement.gd" -- --probe --size=1512x982
```

[录制脚本](../tools/songfeng/capture/showcase.gd)使用独立演示角色，以固定步长逐帧输出。展示不同境界时会预设等级和装备，并安排首领站位。生成的视频适合检查画面与动作，实际帧率请在设备上查看。还可把四段突破演出放进[离线衣录](../tools/songfeng/README.md#离线衣录与工程包)，与五境换装图一起浏览。

```bash
mkdir -p output/songfeng
godot --path native/songfeng --resolution 1280x800 --fixed-fps 24 \
  --write-movie "$PWD/output/songfeng/scene.avi" \
  --script "$PWD/tools/songfeng/capture/showcase.gd" -- --probe
```

## 美术与资源

女剑仙沿用[云行舟的骨骼模型、表情和动作](../art/jianxian/README.md)。松风台的建筑、灯笼、红枫、飞剑、丹顶鹤、赤尾狐、青灯灵和五尾灵君使用 Blender 制作。固定场景按米制摆放，工具和模型可独立迭代。详见[模型重建与素材来源](../tools/songfeng/README.md)。

[Poly Haven 的 14 组环境素材](songfeng/art/Nature/CREDITS.txt)采用 CC0 1.0。字体为 Noto Sans CJK SC、Noto Serif CJK SC 的子集，随附 [SIL OFL 1.1](songfeng/fonts/OFL.txt)。音乐沿用项目中由 Sound 生成的[探索与战斗曲](../art/README.md)，风声、脚步及技能音效由 [foley.py](../tools/songfeng/foley.py) 合成。
