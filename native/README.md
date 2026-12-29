# 问剑山海 · 松风台

**Godot 4.7.2 · macOS 原生试玩 · 0.2.0**

云行舟在枫林与湖畔之间试剑。绕塔御剑，看群鹤飞过照水长桥，或回到松风台迎战五尾灵君。这里是一处可反复挑战的单人离线场景。战斗范围在松风台内，御剑按既定航线巡游。剧情版《归灯》仍在[网页端](https://zhaoleide.github.io/wenjian-story/)独立运行，两者各有自己的存档。

![云行舟御剑掠过松风台的塔楼](screens/flight.png)

## 从这里开始

1. 在 Mac 上解压试玩包，把应用拖入「应用程序」后打开。无需安装引擎或登录。开发试玩包只有本地临时签名，未经过 Apple 公证。如果系统只提示无法验证开发者，请确认文件来源，再到「系统设置 → 隐私与安全性」选择「仍要打开」。如果系统提示损坏或恶意软件，请停止打开。
2. 在标题按 **T** 赏鉴，按 **1** 看近景、**2** 看全身。方向键切动作，拖动转镜头，滚轮或双指捏合缩放。按 **L** 切换清晨和月夜，**H** 隐藏界面。
3. 按 **Esc** 返回标题，按 **F** 御剑。空格悬停或继续，**C** 重置视角。战斗中也能进入巡游，返回时恢复原地的战斗状态。
4. 按 **U** 自动修行。云行舟会追击、施法、闪避、拾取和自动换装。妖灵陆续刷新，每层击败足够的妖灵后，五尾灵君现身。击败它便进入下一层。移动或再次按 **U** 可以接管战斗。
5. 按 **B** 查装备。评分高的装备自动穿上，其余化为灵玉。点击「淬炼」花费灵玉提升评分。打开装备、设置、赏鉴和御剑界面期间，战斗会暂停。

| 操作 | 按键 |
| --- | --- |
| 手动入场、移动 | 回车、W A S D |
| 锁定、切换目标 | 左键点选妖灵、Tab |
| 普攻、三段连击 | J 或鼠标左键，长按连击 |
| 穿林、回雪、剑落天门 | Q、E、R，最终招式需要攒满剑意 |
| 踏风闪避 | 空格或 Shift |
| 暂停、偏好设置 | Esc |
| 显示帧率、切换全屏 | F3、F11，Mac 上可能要同时按 Fn |

游戏默认使用「均衡」。可在设置中切换「流畅」或「精细」，也可以直接点「帧率」。流畅档降低渲染分辨率并减少远景、粒子和水面反射开销。

![月夜回雪](screens/fight.png)

## 进度

自动修行需要客户端持续运行。切到别的应用时，手动战斗暂停，自动修行可继续。休眠、合盖和关闭游戏期间不结算。等级、已到达的层数、装备、灵玉和偏好保存在本机。下次进入从当前层的第一批妖灵开始。

macOS 存档位于 `~/Library/Application Support/Godot/app_userdata/问剑山海 · 松风台/`。主存档是 `terrace.json`，备份是 `terrace-previous.json`。读取时会检查存档结构，必要时尝试备份。0.2.0 沿用初版的存档路径和进度格式。

## 开发与打包

从仓库根目录执行以下命令。已提交模型、贴图和字体子集，普通运行、测试和打包无需 Blender 或下载外部模型。用 Godot 导入 [songfeng/project.godot](songfeng/project.godot)，按 F6 运行打开的 [Songfeng.tscn](songfeng/scene/Songfeng.tscn)，或按 F5 启动工程。场景在运行时从 [Terrace.json](songfeng/art/Terrace.json) 加载。

```bash
godot --headless --editor --path native/songfeng --import
godot --path native/songfeng
python3 tools/songfeng/check_models.py
python3 tools/songfeng/test.py
```

打包使用 Godot 4.7.2 对应的官方 macOS 导出模板、Python 3 和 [apple-codesign](https://github.com/indygreg/apple-platform-rs) 提供的 `rcodesign`。本次使用 0.29.0。构建脚本会生成 arm64 和 x86_64 通用应用，添加本地临时签名，核对签名中的代码页、资源摘要与可执行权限，直接加载包内 PCK 运行八组测试，再写入发行 ZIP。这些检查不涵盖 macOS 的 Gatekeeper 和实机 Metal 性能。

```bash
python3 tools/songfeng/package_mac.py
python3 tools/songfeng/check_macos.py output/songfeng/问剑山海-松风台-Mac.zip
```

[战斗模拟](songfeng/scripts/trial.gd)、[本机存档](songfeng/scripts/save.gd)、[角色和场景](songfeng/scripts/main.gd)、[巡游航线](songfeng/scripts/flight.gd)分别维护。[测试](../tools/songfeng/tests)覆盖手动和自动技能、装备、坏档恢复、菜单和鼠标操作、巡游与航线避障、退场时尚未拾取的掉落，以及半小时模拟。测试使用独立临时存档。

[录制脚本](../tools/songfeng/capture/reel.gd)驱动真实战斗和镜头，以固定步长逐帧输出。生成的视频适合检查画面与动作，实际帧率请在设备上查看。

```bash
mkdir -p output/songfeng
godot --path native/songfeng --resolution 1280x800 --fixed-fps 24 \
  --write-movie "$PWD/output/songfeng/scene.avi" \
  --script "$PWD/tools/songfeng/capture/reel.gd" -- --probe
```

## 美术与资源

女剑仙沿用[云行舟的骨骼模型、表情和动作](../art/jianxian/README.md)。松风台的建筑、灯笼、红枫、飞剑、丹顶鹤、赤尾狐、青灯灵和五尾灵君使用 Blender 制作。固定场景按米制摆放，工具和模型可独立迭代。详见[模型重建与素材来源](../tools/songfeng/README.md)。

[Poly Haven 的 7 组环境素材](songfeng/art/Nature/CREDITS.txt)采用 CC0 1.0。字体为 Noto Sans CJK SC、Noto Serif CJK SC 的子集，随附 [SIL OFL 1.1](songfeng/fonts/OFL.txt)。音乐沿用项目中由 Sound 生成的[探索与战斗曲](../art/README.md)，风声、脚步及技能音效由 [foley.py](../tools/songfeng/foley.py) 合成。
