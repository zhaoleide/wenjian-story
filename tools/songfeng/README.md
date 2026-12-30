# 松风台美术工具

[Godot 试玩工程](../../native/README.md)已包含可直接运行的模型、音频和贴图。要编辑和重建，以下命令从仓库根目录执行。创作工程 ZIP 内的根目录名为 `Songfeng`。

## 角色与转职

[wardrobe.py](wardrobe.py) 使用云行舟的 57 根骨骼制作 20 件装备与 4 个突破部件，沿用原角色的绑定姿势。[heirlooms.py](heirlooms.py) 在同一骨架上再制作九套人间地域装备，[cloud_silk.py](cloud_silk.py) 增加三套仙界装备。每套二十件，共 260 款。游戏在 [wardrobe.gd](../../native/songfeng/scripts/wardrobe.gd) 中选择部件、同步动作与染色。炼气保留角色基础轮廓。境界、装备和淬炼数据分别保存。

```bash
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/wardrobe.py
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/finery.py
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/travellers.py
python3 tools/songfeng/check_models.py output/songfeng/Regalia.glb output/songfeng/Finery.glb output/songfeng/Travellers.glb
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/fitting_room.py
blender -b output/songfeng/YunWardrobe.blend --python-exit-code 1 --python tools/songfeng/check_blend.py
```

- `fitting_room.py` 需要 `output/jianxian/yun-xingzhou.blend`。从 Git 开始时，先按[女剑仙制作说明](../../art/jianxian/README.md)安装依赖并运行 `npm run model:build`。创作工程 ZIP 已含这个文件和四张转换好的贴图，可直接运行上面的命令。
- 打开 `output/songfeng/YunWardrobe.blend`，展开「境界」「装备」集合，同时切换显示器和相机图标。默认化神配仙品。隐藏全部境界集合并开启「云肩与披帛 · 初境」可查看炼气。每组装备保留一套，也可单独显隐具体部件。切换初始长剑时先隐藏另一把剑。
- 选中 `YunXingzhou` 骨架，在动作编辑器切换 32 个动作。除了原有的 12 个动作，[finery.py](finery.py) 为云行舟添加点翠发冠、发束、云肩、披帛，并用 [forms.py](forms.py) 制作 16 段以 `Forms_` 开头的剑式与身法。以每秒 60 帧依次播放 Cut、Return、Cleave 可查看流云三连。Thunderbolt、Relay、Flash、Storm、Judgment 分别对应 4 至 8 的五招雷诀。[ceremony.py](ceremony.py) 为四次突破额外制作了 Lotus、Phoenix、Moon 和 Sun 四段动作，每段 156 帧，60 帧每秒。检查脚本在每个动作的 5 个时间点计算 28 个部件的变形范围，合计检查 4,480 个样本，能发现错绑和异常位移。衣料交叠还需目视检查。
- 在 `output/songfeng/Travellers.blend` 选择八位同道和对应的佩剑。[travellers.py](travellers.py) 与 [greetings.py](greetings.py) 共用云行舟的骨架规格，分别生成造型和 Walk、Bow、Gather、Rest 四段动作。野外战斗共用 [forms.gd](../../native/songfeng/scripts/forms.gd) 载入的剑招。
- 重建后把 `output/songfeng/` 中的 `Regalia.glb`、`Finery.glb`、`Travellers.glb` 及 `assets/jianxian.glb` 复制到 `native/songfeng/art/`。保留骨骼名、动作名、形态键与同名 `.import` 设置。实时发色、衣料、剑光、日夜与技能以 Godot 为准。

### 九境问心

- [beyond.py](beyond.py) 输出四套法衣和四段骨骼动画，借用角色的 57 根骨骼。游戏按需挂接网格与动画库。[brocade.mjs](brocade.mjs) 生成四张刺绣遮罩和两行两列的被动图标。请保留同名导入配置。
- [ascension.gd](../../native/songfeng/scripts/ascension.gd) 读取旧任务账本，仅保存问心试剑的胜场与最佳用时。[duel.gd](../../native/songfeng/scripts/duel.gd) 控制两阶段对战。[reflection.gd](../../native/songfeng/scripts/reflection.gd) 让剑影使用独立骨骼和动画。[lineage.gd](../../native/songfeng/scripts/lineage.gd) 管理四招追击，伤害分栏记入战报。
- [foley.py](foley.py) 合成 raincut、blossom、windfeather、stormseal 四种招式音效。重新生成中文字体时运行 `python3 tools/songfeng/typefaces.py`。

```sh
node tools/songfeng/brocade.mjs
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/beyond.py
python3 tools/songfeng/check_models.py output/songfeng/Beyond.glb
cp output/songfeng/Beyond.glb output/songfeng/damask/Lineage.png native/songfeng/art/
cp output/songfeng/damask/Beyond*.png native/songfeng/art/Silk/
godot --headless --editor --path native/songfeng --import
```

[四场试剑录制脚本](capture/ninefold.gd) 从标题按键 5 的独立试玩开始。开场、招式和换装都由游戏实时计算，省略每战中段，突破时用环绕镜头展示衣装。输出 896 帧，保留环境和招式音效，关闭配乐。录制时使用 16∶10 的窗口。

```sh
mkdir -p output/songfeng/mirrors
CAPTURE_DIR="$PWD/output/songfeng/mirrors" STORYBOARD=1 godot --path native/songfeng \
  --resolution 1280x800 --fixed-fps 30 --script "$PWD/tools/songfeng/capture/ninefold.gd" -- --probe
godot --path native/songfeng --resolution 1280x800 --fixed-fps 30 \
  --write-movie "$PWD/output/songfeng/mirrors/DUEL.png" \
  --script "$PWD/tools/songfeng/capture/ninefold.gd" -- --probe
```

### 霓裳衣橱

[tailor.py](tailor.py) 生成十二套共用原角色骨骼的服饰，每套由衣料、配件和可切换头饰三个网格构成。顶点色保存部件类型，主色、辅色、绣线、宝石等八种材质在 [damask.gdshader](../../native/songfeng/shaders/damask.gdshader) 中着色。Blender 工程提供绑定与基础色预览。[damask.mjs](damask.mjs) 使用项目已有的 sharp 将原创矢量图案制成三个通道的遮罩，分别表示金属线、亮丝和撞色。保留每个文件同名的 .import 设置。

~~~bash
node tools/songfeng/damask.mjs
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/tailor.py
python3 tools/songfeng/check_models.py output/songfeng/damask/Look*.glb
cp output/songfeng/damask/Look*.glb output/songfeng/damask/Pattern*.png native/songfeng/art/Silk/
godot --headless --editor --path native/songfeng --import
CAPTURE_DIR="$PWD/output/songfeng/damask" godot --path native/songfeng --script "$PWD/tools/songfeng/capture/silk.gd" -- --probe
cp output/songfeng/damask/Silk.png native/songfeng/art/Silk/
godot --headless --editor --path native/songfeng --import
~~~

最后一张图集由 Godot 在透明背景上实际渲染，使用原角色、原动作和十二套初始配色。仅重建一套可在 Blender 命令末尾加 `-- 3` 等编号。编号与 [fashion.gd](../../native/songfeng/scripts/fashion.gd) 相同，从 0 起。

### 地域装备与图标

在备好角色骨架后，执行以下命令生成人间 Set1 至 Set9，以及仙界 Set10 至 Set12。也可在第一条命令的最后加 `-- 7` 只生成震泽套。每个 Blender 工程默认仅显示仙品。游戏中的套系序号、部位和品质顺序与 [treasures.gd](../../native/songfeng/scripts/treasures.gd) 一致，0 保留给松风。

~~~bash
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/heirlooms.py
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/cloud_silk.py
python3 tools/songfeng/check_models.py output/songfeng/Set*.glb
cp output/songfeng/Set*.glb native/songfeng/art/Robes/
godot --headless --editor --path native/songfeng --import
CAPTURE_DIR="$PWD/output/songfeng" godot --path native/songfeng --script "$PWD/tools/songfeng/capture/portraits.gd" -- --probe
cp output/songfeng/Portraits.webp native/songfeng/art/
godot --headless --editor --path native/songfeng --import
~~~

[portraits.gd](capture/portraits.gd) 需要可用的渲染器。以正交镜头直接渲染 260 个穿戴网格，缩小后写入透明图集。每格 144 × 144，横向按部位和品质分 20 列，纵向按套系分 13 行。保留导入文件里的 mipmap 设置。图鉴、战报与实际掉落都读取同一张图集。

## 地图与生物

建模环境为 Blender 4.3.2 和 Python 3。门匾轮廓使用 `/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc`，Linux 可安装 `fonts-noto-cjk`。首次从仓库还原山石和植物时运行 `python3 tools/songfeng/polyhaven.py` 获取缺少的几何文件。创作工程 ZIP 已包含这些输入，下面只做离线校验。

```bash
python3 tools/songfeng/polyhaven.py --offline
python3 tools/songfeng/layout.py
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/build.py
python3 tools/songfeng/check_models.py output/songfeng/models/*.glb
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/assemble.py
```

`output/songfeng/Songfeng.blend` 含松风台及周边 305 个静态摆件。只重建单个模型可在 `build.py` 命令末尾加 `-- Tower`。将确认后的 GLB 从 `output/songfeng/models/` 复制到 `native/songfeng/art/Stage/`。修改中心布局时还需把 `output/songfeng/Terrace.json` 复制到 `native/songfeng/art/`。保留同名导入设置。

### 九霄仙途

[firmament.gd](../../native/songfeng/scripts/firmament.gd) 保存三域的浮岛中心、标高、半径、桥和风道。岛面、地图、寻路和御剑高度都引用这些坐标。改动后可运行 `skyways`、`sky_clearance` 和 `sky_letters` 检查地面可达性、地标净空与纸鹤落点。仙界使用独立的场景坐标，原有存档中的十五处人间位置和十四印仍按旧编号读取。

[upper_air.py](upper_air.py) 提供仙宫、飞瀑下的石柱、三类庭园、剑碑、天仪、玉栏、纸鹤与天灯等静态和分件模型。六处战区共用 [SkyHosts.json](../../native/songfeng/art/SkyHosts.json) 的 33 条记录。[sky_hosts.py](sky_hosts.py) 在生物骨架上安装冠饰、武器和转动法轮。可在仓库根目录单独重做这一批模型。以下命令使用 Bash、Blender 和 Python。

~~~bash
hosts=()
while IFS= read -r model
do
  hosts+=("$model")
done < <(python3 -c 'import json; print(*(row[0] for group in json.load(open("native/songfeng/art/SkyHosts.json")) for row in group), sep=chr(10))')
stage=(AetherBase AetherNeedle HighLamp JadeRail PhoenixWay StarPavilion StormEye SunPalace SunWheel WinterJian PeachBank FrostBank FulguriteBank CloudCourier WishLamp)
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/build.py -- "${stage[@]}" "${hosts[@]}"
for model in "${stage[@]}" "${hosts[@]}"
do
  cp "output/songfeng/models/$model.glb" native/songfeng/art/Stage/
done
python3 tools/songfeng/check_models.py
~~~

[sky_inlay.py](sky_inlay.py) 使用 NumPy 和 Inkscape 生成云海噪声与三种庭院纹样。改动仙界模型或场景后，在可用图形显示的环境里用 [celestial_views.gd](celestial_views.gd) 实拍六张目的地卡片。图标、服装、怪物名称和界面词条有变动时，还需按上面的步骤重新渲染相应图集，并用 `typefaces.py` 更新字体子集。

~~~bash
python3 tools/songfeng/sky_inlay.py
python3 tools/songfeng/typefaces.py
godot --headless --editor --path native/songfeng --import
godot --path native/songfeng --resolution 960x600 --script "$PWD/tools/songfeng/celestial_views.gd" -- --probe
godot --headless --editor --path native/songfeng --import
python3 tools/songfeng/test.py --skip-import
~~~

### 人间万灯

- [provinces.gd](../../native/songfeng/scripts/provinces.gd) 定义六处野外和照水城的坐标、河道与地标。[district.gd](../../native/songfeng/scripts/district.gd) 生成道路和通行边界。[wards.gd](../../native/songfeng/scripts/wards.gd) 布置城墙、街市与十六处灯火。
- [watertown.py](watertown.py) 提供城门、商铺、木人和野外地标等十四个 Blender 模型。下例重建这组 GLB 文件。只改路线时可以跳过这一步。
- [province_bake.gd](province_bake.gd) 按同一份地形数据为每区生成 63 块地表，[province_atlas.gd](province_atlas.gd) 输出当地全图的底图。默认生成全部七处，单独重做一处可在命令最后加 `-- 4` 指定照水城。行图底图由 [scroll.py](scroll.py) 生成，标记和路线由游戏实时绘制。
- [realm.gd](capture/realm.gd) 从标题进入试玩，拍摄照水城、木人试剑、御剑、翠竹谷全图与战斗，再调整机位拍摄六处野外地标。最后一条命令需要图形显示环境。

```sh
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/build.py -- \
  RiverGate WardWall LanternArch RiverInn PhoenixHall ShellPavilion TeaBooth LionPlinth \
  OchreStack WaterRow QuayRail LightRope JianStand WillowPost
python3 tools/songfeng/scroll.py
godot --headless --editor --path native/songfeng --import
godot --headless --path native/songfeng --script "$PWD/tools/songfeng/province_bake.gd"
godot --headless --path native/songfeng --script "$PWD/tools/songfeng/province_atlas.gd"
godot --headless --editor --path native/songfeng --import
python3 tools/songfeng/check_models.py
python3 tools/songfeng/test.py --skip-import
mkdir -p output/songfeng/realm
CAPTURE_DIR="$PWD/output/songfeng/realm" godot --path native/songfeng --resolution 1600x1000 \
  --script "$PWD/tools/songfeng/capture/realm.gd" -- --probe
```

### 惊雷原

- [stormland.gd](../../native/songfeng/scripts/stormland.gd) 定义海岸、河床、三座桥的通行宽度、道路和猎场坐标。[stormgroves.gd](../../native/songfeng/scripts/stormgroves.gd) 用固定种子布局树木与障碍物。更新地形、障碍物或寻路网格后，从仓库根目录重新生成分块地表、草丛、通行掩码和寻踪图，连同生成物提交。
- [rainworks.py](rainworks.py) 为桥梁、路石、枯桐村屋舍、殿门、林木和祭坛建模。[storm_beasts.py](storm_beasts.py) 读取[惊雷原妖谱](../../native/songfeng/art/StormSpirits.json) 和原有的动作骨架，为当地妖灵制作外形与机关。更改模型时按上面的 `build.py` 流程重建对应的 GLB。若更改岛屿在世界地图上的位置，同步更新 [scroll.py](scroll.py) 与游戏中地图的投影。
- [storm.gd](capture/storm.gd) 通过标题试玩入口拍摄渡桥、寻踪与伏雷林实战，再切换站位和镜头拍摄地标。最后一条命令需要图形环境，其余步骤可以在无图形界面的环境中运行。

```bash
godot --headless --path native/songfeng --script "$PWD/tools/songfeng/storm_terrain.gd" -- --probe
godot --headless --path native/songfeng --script "$PWD/tools/songfeng/storm_atlas.gd" -- --probe
python3 tools/songfeng/scroll.py
python3 tools/songfeng/typefaces.py
godot --headless --path native/songfeng --editor --import
CAPTURE_DIR="$PWD/output/songfeng/storm" godot --path native/songfeng --resolution 1600x1000 \
  --script "$PWD/tools/songfeng/capture/storm.gd" -- --probe
```

### 星灾天关

- [divinities.py](divinities.py) 导出 Islet、Drummer、Cinnabar、Astrologer 四个原创首领。关节父子关系与动画在 [guardians.gd](../../native/songfeng/scripts/guardians.gd)，活动面板的独立视口使用同一套模型。[foley.py](foley.py) 生成 conch、drum、sunbird、orbit 四个起手音效。
- [hunts.gd](../../native/songfeng/scripts/hunts.gd) 只保存轮换时钟、六项通关次数和纪录、佩戴选择。星珏数量从通关次数计算。旧档缺字段时从零开始。[incursion.gd](../../native/songfeng/scripts/incursion.gd) 在战斗实例中管理首领、护阵、追击、换场，切图即清空。
- [starhunt.gd](tests/starhunt.gd) 以同一角色连续模拟 2100 秒，逐关重读存档。其余六组覆盖 73 个模型部件、准入和战果、星珏特效、攻击时序、面板入口、灯阵与音效。

### 人间绘卷

- [vistas.py](vistas.py)、[flora.py](flora.py) 和 [ornaments.py](ornaments.py) 都从 `build.py` 进入。十五组地标、九种植物和七十种妖灵在 Blender 中导出。摆件的活动轴和飞行避障半径见 [vistas.gd](../../native/songfeng/scripts/vistas.gd)。
- 用 `python3 tools/songfeng/courts.py` 和 `python3 tools/songfeng/canopy.py` 调用 Inkscape 重绘六张阵纹和两种花簇。保留贴图的 mipmap 设置。地表脚印、水纹共用环形缓冲区，上限 28 枚。
- [scenic.gd](tests/scenic.gd) 遍历十五个试玩地点并恢复原角色。[vistas.gd](tests/vistas.gd)、[wildflowers.gd](tests/wildflowers.gd)、[footfalls.gd](tests/footfalls.gd) 和 [ornaments.gd](tests/ornaments.gd) 覆盖场景、地形、脚步和动作。

### 雷霆觉醒

- [awakening.gd](../../native/songfeng/scripts/awakening.gd) 保管图鉴词条、觉醒、四套方案和追击请求。[manifest.gd](../../native/songfeng/scripts/manifest.gd) 只负责追踪、飞剑、金龙和碎冰。切场销毁短时效果，四把追击剑和金龙节点可复用。
- [sigils.py](sigils.py) 用 Inkscape 重建四枚原创流派印。战场和 F4 共用同一张图。音效见 [foley.py](foley.py)。
- [awaken.gd](tests/awaken.gd)、[loadout.gd](tests/loadout.gd)、[schools.gd](tests/schools.gd)、[phenomena.gd](tests/phenomena.gd) 分别覆盖专属掉落与命中、持续挂机与损坏存档、真实按键与点击、特效回收与换装。

### 雷霆试剑

[fulmination.py](fulmination.py) 制作雷殿、云塔、龙柱、桥和浑仪。[thunderlords.py](thunderlords.py) 为铜甲雷将和独角雷兽保留八鼓、雷锤、长角与下颌的独立支点，动作由 [spirits.gd](../../native/songfeng/scripts/spirits.gd) 控制。[longyin.py](longyin.py) 把龙身沿轴线建成连续网格，游戏在 [longyin.gd](../../native/songfeng/scripts/longyin.gd) 中为它绑定 26 节骨骼，逐节计算朝向和高度。

```bash
parts=(ThunderHall CloudSpire DragonPier Span SkyClock Longyin LeiShou ThunderGeneral)
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/build.py -- "${parts[@]}"
for part in "${parts[@]}"; do
  cp "output/songfeng/models/$part.glb" native/songfeng/art/Stage/
done
python3 tools/songfeng/check_models.py
godot --headless --editor --path native/songfeng --import
python3 tools/songfeng/test.py --skip-import
```

场景和战斗共用游戏时间。[monsoon.gd](../../native/songfeng/scripts/monsoon.gd) 连接雷雨、天光、浑仪和积水的反射。[vault.gd](../../native/songfeng/scripts/vault.gd) 只记录本次试炼的阶段和引雷进度。雷击一拍命中多个目标时，[thunder.gd](../../native/songfeng/scripts/thunder.gd) 选一个主目标触发运镜、停顿和声音，其他目标仍分别计算伤害与受击。[skyfall.gd](tests/skyfall.gd) 检查命中与特效时机，[apparition.gd](tests/apparition.gd) 检查龙身和龙息，[prelude.gd](tests/prelude.gd) 检查独立试剑角色退出后原存档保持不变。

### 归灯演出

[festival.py](festival.py) 制作夺灯人、灯锁、手绘灯笼、天灯、河灯与桥头的面摊。骨架分件及元数据由 [check_models.py](check_models.py) 校验。单独重建这六件时无需渲染全景。

```bash
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/build.py -- Keeper SealedWish Holiday Wish RiverLight Supper
python3 tools/songfeng/check_models.py output/songfeng/models/{Keeper,SealedWish,Holiday,Wish,RiverLight,Supper}.glb
cp output/songfeng/models/{Keeper,SealedWish,Holiday,Wish,RiverLight,Supper}.glb native/songfeng/art/Stage/
godot --headless --editor --path native/songfeng --import
```

[libretto.gd](../../native/songfeng/scripts/libretto.gd) 保存台词、心愿、地点和分镜。[theatre.gd](../../native/songfeng/scripts/theatre.gd) 在原场景上放置临时演员，复用角色所穿的时装、镇上同道的骨架动作和地图材质。河灯、天灯各由一个 MultiMesh 绘制。用 [stagecraft.gd](tests/stagecraft.gd) 检查全部篇章在不同画质下的生命周期。修改汉字后重新运行 `python3 tools/songfeng/typefaces.py`。

### 生成全景

[wayside.py](wayside.py) 制作洞窟、营旗、引路灯与古钟。洞口与地形使用同一组世界坐标。对应的 Godot 模型为 Grotto、Wayflag、OathLamp 和 RiftBell。

[world_layout.gd](world_layout.gd) 从 Godot 运行时读取各地摆件、地形与花草位置。导出坐标时使用有显示设备的渲染器，避免无图形模式下读取不到 MultiMesh 矩阵。创作工程可直接从已有 `Regions.json` 组装。

```bash
godot --headless --editor --path native/songfeng --import
godot --path native/songfeng --script "$PWD/tools/songfeng/world_layout.gd" -- "$PWD/output/songfeng/Regions.json"
blender -b --factory-startup --python-exit-code 1 --python tools/songfeng/assemble.py -- --world
blender -b output/songfeng/Shanhai.blend --python-exit-code 1 --python tools/songfeng/check_blend.py
```

1.1.0 的 `Shanhai.blend` 组合了 9,549 个静态摆件与八处地形，重复物件共享网格。材质预览或渲染视图可查看打包的贴图。角色、天气、水面特效、动态草叶与战斗由游戏实时绘制。无图形模式导出会省略花草实例。给 `assemble.py` 加 `-- --world --proof` 可额外渲染一张全景。

| 工具 | 用途 |
| --- | --- |
| [terrace.py](terrace.py)、[timbers.py](timbers.py) | 鹤纹石台、栏杆、牌楼、廊桥、灯与塔楼 |
| [garden.py](garden.py)、[natural.py](natural.py)、[grove.py](grove.py) | 枫树、山松、竹林、紫藤、花草、湖岸与远山 |
| [settlement.py](settlement.py)、[artisan.py](artisan.py) | 民居、摊位、匠人、熔炉、问道碑与凌霄剑柱 |
| [spirits.py](spirits.py)、[bestiary.py](bestiary.py)、[crane.py](crane.py)、[sword.py](sword.py) | 妖灵、首领、丹顶鹤与御剑 |
| [menagerie.py](menagerie.py)、[roster.py](roster.py)、[relief.py](relief.py) | 根据 [Spirits.json](../../native/songfeng/art/Spirits.json) 为 14 处战区各配置五种妖灵，按八类骨架为 70 种妖灵雕刻细节并保留 567 个动作支点 |
| [landscapes.py](landscapes.py)、[sanctuaries.py](sanctuaries.py)、[talismans.py](talismans.py) | 各地标志物、秘境、宝匣与法宝 |
| [festival.py](festival.py) | 归灯终战、花灯与桥边小景 |
| [forge.py](forge.py)、[layout.py](layout.py) | 几何工具、场景坐标 |
| [check_models.py](check_models.py) | 默认检查 248 个场景和生物模型，再校验 260 款装备与四个突破部件、四个衣饰部件、十二套时装和八位同道与各自的佩剑，包括骨骼顺序、权重与动作 |
| [test.py](test.py)、[package_mac.py](package_mac.py) | 122 组检查及 Mac 试玩包导出 |

空间以米计，glTF 使用 Y 轴向上、角色面向 +Z 的局部坐标。Blender 源文件中对应 `(x, -z, y)`。每件摆件的角度以度为单位，围绕竖轴旋转，`vertical` 指定额外的高度缩放。场景网格的 `COLOR_0` 保存顶点颜色，第一套 UV 对应贴图。导出后用 `round(UV2.x * 16)` 选择表面类型，用 `1 - UV2.y` 还原顶点遮蔽。[land.gd](../../native/songfeng/scripts/land.gd) 按部件名分配材质。

## 离线衣录与工程包

[衣录脚本](capture/catalogue.gd) 按相同光照和动作截取五境与松风套的六组装备状态的正背面，共 60 张图。在「五境同览」中可固定初装或任意品质并排比较，切换「逐境换装」则从凡品排到仙品。点击单人图可返回详情。用安装好项目 Node 依赖和 Chrome 的环境运行网页检查，也可用环境变量 `CHROMIUM` 指定本机 Chromium 路径。测试会断网，逐一解码图片并验证桌面、手机尺寸、键盘和按住对比。

```bash
CAPTURE_DIR="$PWD/output/songfeng/catalogue" godot --path native/songfeng --resolution 1260x1296 \
  --script "$PWD/tools/songfeng/capture/catalogue.gd" -- --probe
python3 tools/songfeng/catalogue/build.py output/songfeng/catalogue preview/松风台-五境衣录.html
node tools/songfeng/catalogue/test.mjs
```

要加入四段可独立回放的突破演出，先安装提供 `ffprobe`、`ffmpeg`、H.264 和 AAC 编码器的 FFmpeg。用下列命令录制并打包。`--movie` 接受 [showcase.gd](capture/showcase.gd) 以每秒 24 帧直接录制、保留片头和游戏声音的 AVI。省略 `--robes-only` 会在四段演出之后继续录制换装、御剑和首领战，衣录仍只截取四次突破。播放默认静音，可在播放器内打开声音。

```bash
godot --path native/songfeng --resolution 1280x800 --fixed-fps 24 \
  --write-movie "$PWD/output/songfeng/robes.avi" \
  --script "$PWD/tools/songfeng/capture/showcase.gd" -- --probe --robes-only
python3 tools/songfeng/catalogue/build.py output/songfeng/catalogue preview/松风台-五境衣录.html \
  --movie output/songfeng/robes.avi
node tools/songfeng/catalogue/test.mjs preview/松风台-五境衣录.html --movies
```

在 Git 仓库中生成上述文件、[打好 Mac 版](../../native/README.md#开发与打包)并将新增源文件加入 Git 后，可以生成附有引擎和第三方许可的创作工程。该命令只读取指定的源码目录、模型、贴图与场景数据。

```bash
python3 tools/songfeng/check_models.py
python3 tools/songfeng/test.py
python3 tools/songfeng/package_art.py preview/问剑山海-松风台-1.1.0-工程.zip \
  --mac output/songfeng/问剑山海-松风台-Mac.zip
```

## 素材与辅助工具

- [Poly Haven 的 14 组 CC0 环境素材](../../native/songfeng/art/Nature/CREDITS.txt)包含山石、植物和地表贴图。[下载清单](polyhaven.json)记录资源地址及 SHA-256。
- 雷诀图标使用生成的图集 `StormArts.png` 和原剑诀图集。雷击判定在 [thunder.gd](../../native/songfeng/scripts/thunder.gd) 中运行。[tempest.gd](../../native/songfeng/scripts/tempest.gd) 读取同一批命中位置，[filament.gd](../../native/songfeng/scripts/filament.gd) 生成分叉的三维电弧。
- [filigree.py](filigree.py) 生成两张法阵遮罩，[scroll.py](scroll.py) 生成地图底图。动态标记、路径与色彩由游戏绘制。
- 修改中文字后，在装有 `fonttools`、`fonts-noto-cjk` 的 Linux 上执行 `python3 tools/songfeng/typefaces.py`。重建环境及战斗音效需要 NumPy 和 SciPy，执行 `python3 tools/songfeng/foley.py`，再从 `output/songfeng/audio` 选取 WAV 更新到 `native/songfeng/sound`。
