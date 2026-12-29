# 云行舟 · 女剑仙

云行舟把长发束成高马尾，红缎、玉簪和肩头的金鹤从上元灯市一路跟到结局。剑格也沿用飞鹤的轮廓。人物登场、头像和故事画卷使用同一套造型。

| 画稿 | 用途 | 提示词 |
| --- | --- | --- |
| [造型设定](design.png) | 正侧背面、发饰、腰封、袖口与剑 | [设定](design.txt) |
| [正面肖像](portrait.png) | 标题选择、头像、对话、三维脸部的 UV 贴图 | [肖像](portrait.txt) |
| [灯市](cover.png) | 标题画面 | [封面](cover.txt) |
| [冰湖与天门](chapters.png) | 第三章和第八章 | [章节](chapters.txt) |
| [三幅尾声](epilogues.png) | 三种结局 | [结局](epilogues.txt) |

原画由 ImageGen 生成。章节与结局沿用原有场景和人物关系，分幅排版和压缩见 [art.mjs](../../tools/jianxian/art.mjs)。披肩的金鹤来自[矢量图案](../../tools/jianxian/crane.svg)。

## 在 Blender 中打开

直接运行游戏只需仓库中的 [jianxian.glb](../../assets/jianxian.glb)。它内嵌人脸与鹤纹贴图，可以导入 Blender 或其他支持 glTF 2.0 的工具。要获得带分组、权重和可编辑动作的原始场景，安装项目依赖和 Blender 4.3.2，确保命令行可以调用 `blender`，在仓库根目录运行以下命令。

```sh
npm ci
npm run model:build
```

运行后打开 `output/jianxian/yun-xingzhou.blend`。场景采用每秒 60 帧，在动作编辑器选择骨架 `YunXingzhou` 即可切换动作。选中 `Face` 可以在形态键中预览 `Blink`。工程在材质预览中打开。按数字键盘 0 切入全身相机，按 F12 可渲染。想看近景，在场景属性里把相机改成 `Portrait`。编辑骨架时可在视图右上角打开「视图叠加层」。构建时会覆盖同名场景、模型和游戏图片，在 Blender 内另行修改的版本请另存。

## 制作与接入

| 文件 | 内容 |
| --- | --- |
| [build.py](../../tools/jianxian/build.py) | 从空场景建立角色，打包贴图，保存 Blender 工程并导出 GLB |
| [weave.py](../../tools/jianxian/weave.py) | 曲面、顶点色、材质、UV、形态键及蒙皮权重 |
| [figure.py](../../tools/jianxian/figure.py) | 头面、眼睑、发髻、流苏和金玉冠饰 |
| [attire.py](../../tools/jianxian/attire.py) | 交领、袖口、手指、金鹤披肩、裙片、鞋靴和佩剑 |
| [rig.py](../../tools/jianxian/rig.py) | 51 根骨骼。左右按人物自身区分 |
| [motion.py](../../tools/jianxian/motion.py) | 双关节逆向运动学、支撑脚、分层衣摆和发带的跟随动作 |
| [studio.py](../../tools/jianxian/studio.py) | Blender 预览灯光、地面和全身与近景相机，均在 GLB 导出后加入 |
| [swordImmortal.ts](../../src/swordImmortal.ts) | 动作混合、命中停顿、眨眼、换装和武器方向修正 |
| [appearance.ts](../../src/appearance.ts) | 本机偏好、模型加载缓存、场景与预览的独立实例 |

模型包含 10 个网格，共 45,904 个三角面。动作包括驻足 `Idle`、疾跑 `Run`、三段普攻 `Cut / Return / Cleave`、四种施法姿势 `Raise / Thrust / Sweep / Ward`、闪避 `Dodge`、御剑 `Fly` 和骑乘 `Ride`。衣摆和头发的运动由骨骼动画驱动。游戏按战斗时钟采样动作，在握剑骨骼上安装当前武器，在胸、腕、腰处挂接装备。场景与试衣镜共享网格和贴图，骨骼、眼睑、装备、染色分别更新。

普通构建 `npm run build` 使用已导出的文件。离线版把模型内嵌在 HTML 里。修改模型后可运行 `node --test tools/jianxian.test.mjs`，再运行 `npm run build` 和 `npm run test:heroine` 检查离线客户端。
