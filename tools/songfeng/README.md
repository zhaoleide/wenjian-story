# 松风台美术工具

[Godot 工程与操作](../../native/README.md)里的模型已可直接运行。这里的工具供编辑模型、构建关卡和发行测试使用。命令从仓库根目录执行。

## 还原场景

建模使用 Blender 4.3.2 和 Python 3。门匾从 `/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc` 生成轮廓，Linux 可安装 `fonts-noto-cjk`。模型工具会调用 [weave.py](../jianxian/weave.py) 和 [pack.py](../jianxian/pack.py)。仅重建山石和植被原型时需要取得外部几何数据，游戏运行和导出都无需下载。

```bash
python3 tools/songfeng/polyhaven.py
python3 tools/songfeng/layout.py
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/build.py
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/assemble.py
python3 tools/songfeng/check_models.py output/songfeng/models/*.glb
```

输出写在 `output/songfeng/`。其中 `Songfeng.blend` 将 305 个静态摆件按关卡坐标放在同一场景，重复物件共用网格。材质预览或渲染视图可查看贴图。Blender 文件使用辅助灯光和材质。游戏中的日夜、薄雾、水面反射、动画和技能由 Godot 实时计算。若要在重建后额外渲染总览，可给 `assemble.py` 的命令加上 `-- --proof`。

只改一个模型时，可以在 `build.py` 的命令末尾加上 `-- Tower`。确认效果后，把需要的 GLB 从 `output/songfeng/models/` 复制到 `native/songfeng/art/Stage/`。修改布局后还需把 `output/songfeng/Terrace.json` 复制到 `native/songfeng/art/`。已有的同名 `.import` 文件包含关节、网格和细节层级设置，请一并保留。完成后运行 `python3 tools/songfeng/test.py`。

| 源文件 | 用途 |
| --- | --- |
| [terrace.py](terrace.py)、[timbers.py](timbers.py) | 鹤纹石台、栏杆、牌楼、廊桥、灯与塔楼 |
| [garden.py](garden.py)、[natural.py](natural.py) | 枫树、山松、花草、湖岸与远山 |
| [spirits.py](spirits.py)、[crane.py](crane.py)、[sword.py](sword.py) | 妖灵、丹顶鹤与御剑 |
| [forge.py](forge.py)、[layout.py](layout.py) | 几何工具、可复用场景坐标 |
| [check_models.py](check_models.py) | 检查 23 个模型的网格、UV、法线、顶点色与关键部件名称 |
| [test.py](test.py)、[package_mac.py](package_mac.py) | 验证游戏行为、导出 Mac 本地临时签名试玩包 |

## 资源约定

- 空间以米计，使用 glTF 的 Y 轴向上、角色面向 +Z 的局部坐标。Blender 源文件中对应 `(x, -z, y)`。每件摆件的角度以度为单位，围绕竖轴旋转，`vertical` 指定额外的高度缩放。
- 场景网格的 `COLOR_0` 保存顶点颜色，第一套 UV 对应贴图。导出 GLB 后用 `round(UV2.x * 16)` 选择表面类型，用 `1 - UV2.y` 还原顶点遮蔽。材质由 [land.gd](../../native/songfeng/scripts/land.gd) 按部件名分配。
- 云行舟的骨骼、表情与动作制作见[女剑仙说明](../../art/jianxian/README.md)。角色 GLB 与网页端共用同一份导出结果。替换后需保留所用的骨骼、眨眼形态键和动作名。
- 山石、蕨草和酢浆草来自 Poly Haven 的六组 CC0 模型。另使用 Pine Tree 01 的松针颜色及遮罩贴图。完整署名、用途和授权链接见 [CREDITS.txt](../../native/songfeng/art/Nature/CREDITS.txt)。[下载清单](polyhaven.json)记录了资源地址和 SHA-256。下载程序只获取指定几何与贴图，`--offline` 可校验本地副本。
- 修改中文字后，在装有 `fonttools`、`fonts-noto-cjk` 的 Linux 上执行 `python3 tools/songfeng/typefaces.py`。重建环境及战斗音效需要 NumPy 和 SciPy，执行 `python3 tools/songfeng/foley.py`，再从 `output/songfeng/audio` 选取 WAV 更新到 `native/songfeng/sound`。
