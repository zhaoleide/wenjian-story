# 云行舟 · 女剑仙

云行舟把长发束成高马尾，红缎、玉簪和肩头的金鹤从上元灯市一路跟到结局。剑格也沿用飞鹤的轮廓。人物登场、头像和故事画卷使用同一套造型。

| 画稿 | 用途 | 提示词 |
| --- | --- | --- |
| [正面肖像](lumen.png) | 标题选择、头像、对话、脸部与发际线的 UV 贴图 | [肖像](lumen.txt) |
| [织物小样](brocade.png) | 暗纹白绸、青金织锦、金鹤和束带 | [衣料](brocade.txt) |
| [山水长卷](ranges.png) | 第三人称镜头中的远山 | [山水](ranges.txt) |
| [灯市](cover.png) | 标题画面 | [封面](cover.txt) |
| [冰湖与天门](chapters.png) | 第三章和第八章 | [章节](chapters.txt) |
| [三幅尾声](epilogues.png) | 三种结局 | [结局](epilogues.txt) |

原画由 ImageGen 生成。章节与结局沿用原有场景和人物关系。[art.mjs](../../tools/jianxian/art.mjs) 负责分幅排版、压缩和生成发丝贴图。早期的[三视图](design.png)、[面部设定](portrait.png)和[金鹤图案](../../tools/jianxian/crane.svg)保留供造型迭代参考。

进入灯市后按两次 **E** 读完纸笺，按 **T** 看正脸。点「全身」观察肩线、腰封和靴子，拖动镜头可看侧面与后背。按 **T** 返回，按 **B → 试衣镜 → 身上** 对比驻足、疾行和挥剑。

## 查看三维动作

[互动赏鉴页](https://zhaoleide.github.io/wenjian-story/heroine/)与游戏使用同一个 GLB、同一套材质。拖动可转身，滚轮或双指捏合缩放。左右方向键切换动作，空格暂停，拖动进度条查看姿势，按 **R** 复位。这里可单独看每个动作，游戏内会结合位移、命中、装备和坐骑进行混合。

[赏鉴页源码](../../tools/jianxian/viewer)在构建时采样每个动作，从不同方向计算剑尖、发带与衣摆的范围。运行 `npm run build:viewer` 得到独立的 `dist/heroine/index.html`，可离线打开。运行 `npm run test:viewer` 复测键鼠与模拟触屏。

## 在 Blender 中打开

直接运行游戏只需仓库中的 [jianxian.glb](../../assets/jianxian.glb)。它内嵌正脸、织物、发束与发丝四张贴图，可以导入 Blender 或其他支持 glTF 2.0 的工具。要获得带分组、权重和可编辑动作的原始场景，安装项目依赖和 Blender 4.3.2，确保命令行可以调用 `blender`，在仓库根目录运行以下命令。

```sh
npm ci
npm run model:build
```

运行后打开 `output/jianxian/yun-xingzhou.blend`。场景采用每秒 60 帧，在动作编辑器选择骨架 `YunXingzhou` 即可切换动作。选中 `Face` 可以在形态键中预览 `Blink` 和 `Soft`。闭眼时，将 `Lashes` 上的 `Blink` 一起调到相同值。工程在材质预览中打开。按数字键盘 0 切入全身相机，按 F12 可渲染。想看近景，在场景属性里把相机改成 `Portrait`。编辑骨架时可在视图右上角打开「视图叠加层」。构建时会覆盖同名场景、模型和游戏图片，在 Blender 内另行修改的版本请另存。

## 制作与接入

| 文件 | 内容 |
| --- | --- |
| [build.py](../../tools/jianxian/build.py) | 从空场景建立角色，打包贴图，保存 Blender 工程并导出 GLB |
| [weave.py](../../tools/jianxian/weave.py) | 曲面、顶点色、材质、UV、形态键及蒙皮权重 |
| [face.py](../../tools/jianxian/face.py) | 脸型、鼻唇侧面轮廓、眼睑与睫毛、眨眼和微笑 |
| [coiffure.py](../../tools/jianxian/coiffure.py) | 发际线、梳发、玉冠与耳坠 |
| [figure.py](../../tools/jianxian/figure.py) | 分层马尾、发丝与红缎 |
| [attire.py](../../tools/jianxian/attire.py) | 交领、袖口、手指、金鹤披肩、裙片、鞋靴和佩剑 |
| [rig.py](../../tools/jianxian/rig.py) | 57 根骨骼。左右按人物自身区分 |
| [motion.py](../../tools/jianxian/motion.py) | 双关节逆向运动学、支撑脚、分层衣摆和发带的跟随动作 |
| [pack.py](../../tools/jianxian/pack.py) | 量化蒙皮权重及单位区间内的 UV，保留平铺纹样 |
| [ink.ts](../../src/ink.ts) | 游戏内按面部、眼睛、发丝、丝绸和金饰分别调节色阶和轮廓光 |
| [studio.py](../../tools/jianxian/studio.py) | Blender 预览灯光、地面和全身与近景相机，均在 GLB 导出后加入 |
| [swordImmortal.ts](../../src/swordImmortal.ts) | 动作混合、命中停顿、眨眼、换装和武器方向修正 |
| [appearance.ts](../../src/appearance.ts) | 本机偏好、模型加载缓存、场景与预览的独立实例 |

游戏模型包含 20 个网格，共 97,110 个三角面，约 3.92 MiB。动作包括驻足 `Idle`、疾跑 `Run`、三段普攻 `Cut / Return / Cleave`、四种施法姿势 `Raise / Thrust / Sweep / Ward`、闪避 `Dodge`、御剑 `Fly` 和骑乘 `Ride`。肩披贴合上臂，左右衣摆、长穗与发带分别随动作摆动。跑动时根据实际位移推进步态，支撑脚随步幅向后移动。游戏按战斗时钟采样动作，在握剑骨骼上安装当前武器，在胸、腕、腰处挂接装备。场景与试衣镜共享网格和贴图，骨骼、眼睑、装备、染色分别更新。

普通构建 `npm run build` 使用已导出的文件。离线版把模型内嵌在 HTML 里。修改模型后可运行 `node --test tools/jianxian.test.mjs`，再运行 `npm run build` 和 `npm run test:heroine`、`npm run test:camera` 检查离线客户端。
