# 《问剑山海 · 归灯》画稿与声音

图像由 ImageGen 生成。主视觉、人物、章节与结局为本作新增，题字、技能、装备和地表延续《问剑山海》的视觉设计。以下保留原图和完整提示词。章节与结局图涉及剧透。

| 用途 | 原图 | 完整提示词 | 游戏实际使用 |
| --- | --- | --- | --- |
| 女剑仙造型与五幅剧情图 | [制作说明](jianxian/README.md) | [正脸](jianxian/lumen.txt)、[衣料](jianxian/brocade.txt) | [骨骼模型](../assets/jianxian.glb)、[肖像](../assets/jianxian.webp)、[灯市](../assets/river-jianxian.webp) |
| 近景远山 | [山水长卷](jianxian/ranges.png) | [山水](jianxian/ranges.txt) | [远山](../assets/ranges.webp) |
| 上元夜主视觉 | [river.png](river.png) | [river.txt](river.txt) | [river.webp](../assets/river.webp) |
| 云行舟、唐梨、沈照夜、白芥、周伯、闻栖白 | [faces.png](faces.png) | [faces.txt](faces.txt) | [faces.webp](../assets/faces.webp) |
| 第一至四章插图 | [scrollA.png](scrollA.png) | [scrollA.txt](scrollA.txt) | [一](../assets/ink-0.webp)　[二](../assets/ink-1.webp)　[三](../assets/ink-2.webp)　[四](../assets/ink-3.webp) |
| 第五至八章插图 | [scrollB.png](scrollB.png) | [scrollB.txt](scrollB.txt) | [五](../assets/ink-4.webp)　[六](../assets/ink-5.webp)　[七](../assets/ink-6.webp)　[八](../assets/ink-7.webp) |
| 结局图 | [epilogues.png](epilogues.png) | [epilogues.txt](epilogues.txt) | [甲](../assets/end-1.webp)　[乙](../assets/end-2.webp)　[丙](../assets/end-3.webp) |
| 灵界、魔界、仙界、神界画卷 | [five-realms.png](five-realms.png) | [five-realms.txt](five-realms.txt) | [灵界](../assets/beyond-1.webp)　[魔界](../assets/beyond-2.webp)　[仙界](../assets/beyond-3.webp)　[神界](../assets/beyond-4.webp) |
| 四界野外及副本地表，四列四行 | [realm-grounds.png](realm-grounds.png) | [realm-grounds.txt](realm-grounds.txt) | [realm-grounds.webp](../assets/realm-grounds.webp) |
| 手书题字 | [logo.png](logo.png) | [logo.txt](logo.txt) | [logo.webp](../assets/logo.webp) |
| 普攻、功法、身法和丹药图标 | [arts.png](arts.png) | [arts.txt](arts.txt) | [arts.webp](../assets/arts.webp) |
| 四套装备图标，各含四个部位 | [relics.png](relics.png) | [relics.txt](relics.txt) | [relics.webp](../assets/relics.webp) |
| 七式雷法及罗盘、古钟 | [thunder.png](thunder.png) | [thunder.txt](thunder.txt) | [thunder.webp](../assets/thunder.webp) |
| 震泽四件套 | [tempest.png](tempest.png) | [tempest.txt](tempest.txt) | [tempest.webp](../assets/tempest.webp) |
| 江小弦与枫叶驿 | [courier.png](courier.png) | [courier.txt](courier.txt) | [courier.webp](../assets/courier.webp) |
| 四式石坪 | [pavements.png](pavements.png) | [pavements.txt](pavements.txt) | [pavements.webp](../assets/pavements.webp) |
| 双鹤石台 | [court.png](court.png) | [court.txt](court.txt) | [court.webp](../assets/court.webp) |
| 四种地面纹理 | [lands.png](lands.png) | [lands.txt](lands.txt) | [lands.webp](../assets/lands.webp) |
| 树冠枝叶 | [maple.png](maple.png) | [maple.txt](maple.txt) | [maple.webp](../assets/maple.webp) |

六人头像是三列两行图集。江小弦的头像取自独立插画。原有功法和装备图标各四列四行，雷法图集三列三行，震泽、石坪和地面各两列两行。将两张四格章画和一张三格结局原稿放在本目录后，可在工程根目录运行 `npm run illustrations` 重建 11 张分图。打包入口直接使用 [assets](../assets/) 的 WebP 与 MP3。替换同名资源后，重新构建即可生效。

游戏中的剑修、人物、妖兽、纸鹤、信物、建筑和法术由 [src](../src/) 下的 Three.js 模型、骨骼动画和着色程序实时绘制。背景音乐由 Sound 生成。探索曲为 `guideng.mp3`，入战后渐变为 `shanhai.mp3`。打击、法术与交互音效由 Web Audio 实时合成，剧情对白使用文字和立绘。
