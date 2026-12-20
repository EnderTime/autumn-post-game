# RESOURCES.md — 《秋风邮路》美术、音频与资源清单

本文件记录游戏中使用的每一个美术、音频、字体、着色器资源，明确标注是否**自制**或**外部来源**（仅选用开放免费许可资源），并在末尾单开一章整理开发期间调研到的免费素材网站。

---

## 一、自制资源清单

> 所有自制资源均由本项目 `tools/` 或 `blender/` 中的脚本从零生成，版权归本项目所有，可自由修改与分发。

### 1.1 贴图资源（手绘风像素贴图，`assets/textures/`）

均由 `tools/generate_textures.py` 从零生成（纯 Python + NumPy，自制）：

| 文件名 | 尺寸 | 用途说明 |
|---|---|---|
| `terrain_autumn.png` | 512×512 | 秋日山谷整图地表（草地、金穗谷草甸、雾松林苔藓、红叶镇石板广场、土路环线、溪岸鹅卵石与零星落叶） |
| `wood_warm.png` | 64×64 | 暖色木板（建筑梁柱、门框、长椅、围栏） |
| `wood_dark.png` | 64×64 | 深色木板（猎户木屋原木、桥墩、树桩） |
| `wood_bridge.png` | 64×64 | 木桥桥面板与护栏 |
| `plaster_cream.png` | 64×64 | 奶油色灰泥墙面（邮局、面包房、村庄小屋） |
| `roof_terracotta.png` | 64×64 | 陶土红瓦片屋顶（邮局） |
| `roof_slate.png` | 64×64 | 青灰石瓦屋顶（面包房、松鼠奶奶小屋） |
| `roof_honey.png` | 64×64 | 蜂蜜金瓦屋顶（柴犬阿木小屋） |
| `cobble_stone.png` | 64×64 | 鹅卵石地基与石灯底座 |
| `bark_brown.png` | 64×64 | 枫树/松树树皮 |
| `bark_birch.png` | 64×64 | 白桦/银杏浅色树皮 |
| `leaf_maple_red.png` | 64×64 | 深秋红枫叶簇 |
| `leaf_maple_orange.png` | 64×64 | 橙黄枫叶簇 |
| `leaf_ginkgo_gold.png` | 64×64 | 金黄银杏叶簇 |
| `leaf_pine.png` | 64×64 | 雾松林松针 |
| `rock_mossy.png` | 64×64 | 带苔藓的溪边/山林低模岩石 |
| `scarf_red.png` | 32×32 | 黑猫邮差针织红金条纹围巾 |
| `assets/icon.png` / `icon_180.png` / `icon_144.png` | 512 / 180 / 144 | 游戏应用与 Web/PWA 导出图标（由 `blender/render_game_icon.py` 渲染，自制） |

### 1.2 3D 低模资产（Blender 5.3 建模并导出，`assets/models/`）

均由 `blender/build_all_assets.py` + `blender/b_helpers.py` 生成（源工程保存于 `blender/autumn_post_assets.blend`，全角色预览图 `blender/preview_cast.png`，自制）：

- **地形与桥**：`terrain.glb`（112×112 秋日山谷网格，UV 映射 `terrain_autumn.png`）、`bridge_wood.glb`（拱形双护栏木桥）
- **主角与动物角色**（Q 版常见动物，全部面向 Godot `-Z`）：
  - `cat_cyclist.glb`（黑猫邮差·下半圆慵懒眼神 + 复古红自行车 + 前编织篮信件 + 后货架报纸卷，拆出 `WheelFront`/`WheelRear`/`Handlebar`/`Crank`/`RiderBody`/`ScarfTail`/`CatTail` 用于程序动画）
  - `cat_walker.glb`（下车步行形态黑猫邮差，含摆动四肢、围巾与猫尾节点，由 `blender/build_cat_walker.py` 导出）
  - `parked_bike.glb`（带脚撑倾斜停放的空车红色复古自行车，由 `blender/build_cat_walker.py` 导出）
  - `npc_bear.glb`（棕熊邮局局长）、`npc_rabbit.glb`（白兔面包房婶婶）、`npc_dog.glb`（柴犬阿木·背带裤与早报）、`npc_squirrel.glb`（松鼠奶奶·圆框眼镜与披肩）、`npc_fox.glb`（红狐猎户阿松·斗篷与提灯）
- **建筑**（5 座）：`post_office.glb`（红叶镇邮局）、`bakery.glb`（条纹遮阳棚面包房）、`cottage_honey.glb`（金穗谷蜂蜜瓦小屋）、`cottage_slate.glb`（金穗谷青瓦小屋）、`cabin_hunter.glb`（雾松林猎户原木小屋带柴堆）
- **植被与道具**（14 件）：`tree_maple_red.glb`、`tree_maple_orange.glb`、`tree_ginkgo.glb`、`tree_pine.glb`、`bush_autumn.glb`、`rock_a.glb`、`rock_b.glb`、`pumpkin.glb`、`mailbox_red.glb`、`signpost.glb`、`lantern_post.glb`、`bench_wood.glb`、`fence_wood.glb`、`straw_hat.glb`（阿木丢失的草帽）、`mushroom_cluster.glb`

### 1.3 音乐与音效（Python/NumPy 程序合成，`assets/audio/`）

均由 `tools/generate_audio.py` 从零程序合成（22050Hz 16-bit PCM WAV，自制）：

| 文件名 | 类型 | 用途说明 |
|---|---|---|
| `bgm_autumn.wav` | 背景音乐（循环） | F 大调 92BPM 温馨木吉他分解和弦 + 卡林巴/八音盒秋日旋律（16 小节） |
| `amb_autumn_breeze.wav` | 环境音（循环） | 轻柔秋风沙沙声底层氛围 |
| `sfx_bell.wav` | 音效 | 复古自行车双响铜铃（「叮铃铃！」） |
| `sfx_deliver.wav` | 音效 | 送信完成时的温暖上行八音盒和弦 |
| `sfx_pickup.wav` | 音效 | 拾取草帽/物品的轻快木音提示 |
| `sfx_paper.wav` | 音效 | 拆信/翻读信纸的轻柔沙沙声 |
| `sfx_hop.wav` | 音效 | 自行车小跳的轻盈音 |
| `sfx_talk_cat.wav` | 语音嘟声 | 主角黑猫可爱短音 |
| `sfx_talk_bear.wav` | 语音嘟声 | 熊馆长低沉憨厚短音 |
| `sfx_talk_rabbit.wav` | 语音嘟声 | 兔婶婶轻快温柔短音 |
| `sfx_talk_dog.wav` | 语音嘟声 | 柴犬阿木爽朗元气短音 |
| `sfx_talk_squirrel.wav` | 语音嘟声 | 松鼠奶奶慈祥高频短音 |
| `sfx_talk_fox.wav` | 语音嘟声 | 红狐猎户阿松沉稳柔和短音 |

### 1.4 着色器（Godot 4.8 Shader，`shaders/`）

均由本项目自制：
- `autumn_water.gdshader`：像素格化流动秋日小溪水面（带闪烁高光）
- `sky_gradient.gdshader`：三段渐变天空盒与柔和太阳光晕（随早/午/晚动态插值）

---

## 二、外部免费资源清单

| 资源名称 | 类型 | 来源 / 作者 | 许可证 | 项目内路径 | 用途说明 |
|---|---|---|---|---|---|
| 系统默认中文字体回退（运行期由 OS 提供，不打包进仓库） | 字体 | 操作系统（`Microsoft YaHei` / `SimHei` / `Noto Sans CJK SC`） | 运行期系统字体，不入库 | 代码配置 `SystemFont` | 简体中文 UI 显示（若后续需要离线打包，将替换为开源免费中文字体） |

*其余如引入开源字体或其他免费素材，将在此表逐项记录。*

---

## 三、开发途中收集的免费素材网站（开放许可 / CC0 / 公益资源）

开发初期围绕「Low-Poly 3D 模型、像素配色与贴图、温馨氛围音频、开源中文字体」调研并核实了以下常用免费资源网站，供后续迭代或扩展内容时参考：

### 3.1 Low-Poly 3D 模型
- **Kenney**（https://kenney.nl/assets）— 独立游戏圈公认的 CC0 资源宝库，涵盖自然套件、建筑、道具、UI 与基础音效，风格统一，商用免署名。
- **Quaternius**（https://quaternius.com/）— 提供大量高质量 CC0 低模合集（自然环境、可爱动物角色、村庄建筑等），许多角色自带基础动画，适合做风格统一的原型。
- **KayKit**（https://kaylousberg.itch.io/）— 由 Kay Lousberg 维护的模块化风格化 Low-Poly 套件（角色、村庄、道具等），CC0 开源协议，即拿即用。
- **Poly Pizza**（https://poly.pizza/）— 专注于低模 3D 资源的搜索引擎（支持 glTF/GLB/OBJ/FBX），涵盖大量玩家社区上传的免费模型。注意：站内部分资源为 CC-BY（需署名），使用前请逐个核对许可证。

### 3.2 像素配色、无缝贴图与 3D 材质
- **Lospec**（https://lospec.com/）— 像素艺术家的核心社区，提供数千套精选免费调色板（Palette List）、抖动图案（Dither）与像素缩放工具，非常适合统一《A Short Hike》式的秋日配色。
- **Poly Haven**（https://polyhaven.com/）— 100% CC0 的公共 3D 资源库，无需登录即可下载无缝 PBR 贴图、HDRI 环境光与 3D 模型；也可将其降采样+减色后加工成复古像素贴图。
- **ambientCG**（https://ambientcg.com/）— 原名 CC0 Textures，专注提供高质量无缝材质贴图（木纹、砖石、泥土、草地等），全部遵循 CC0 协议。

### 3.3 温馨游戏音乐与音效
- **OpenGameArt.org**（https://opengameart.org/）— 面向开源游戏的社区资源库，可按许可证（CC0 / CC-BY / GPL）筛选原声吉他、八音盒、环境风声及 UI 音效。
- **Freesound.org**（https://freesound.org/）— 全球最大的共享音效数据库，极适合检索拟真环境音（落叶沙沙声、自行车铃声、柴火劈啪、虫鸣鸟叫）。检索时建议勾选 `CC0` 过滤器。
- **itch.io 免费素材区**（https://itch.io/game-assets/free）— 许多独立创作者在此发布主题化的「Cozy UI SFX」「Chill BGM」免费包，下载前请逐一确认是 CC0 还是 CC-BY。
- **Incompetech**（https://incompetech.com/）— 作曲家 Kevin MacLeod 的经典免版税配乐库，曲风温和轻快。注意：多为 **CC-BY 3.0/4.0**（免费使用但须在制作名单中署名）。

### 3.4 开源免费中文字体（适合像素风游戏）
- **Fusion Pixel Font（缝合像素字体）**（https://github.com/TakWolf/fusion-pixel-font）— 开源泛中日韩像素字体，以方舟像素字体为基础融合扩展，遵循 **SIL Open Font License 1.1**，可安心随游戏商用打包。
- **Cubic 11（俐方体 11 号）**（https://github.com/ACh-K/Cubic-11）— 风格精致的开源点阵像素体（偏繁体/日系点阵手感，SIL OFL 1.1）。
- **Zpix（最像素）**（https://github.com/SolidZORO/zpix-pixel-font）— 覆盖简繁英日的知名中文像素体。注意：其个人/教育免费，但商业授权有独立条款（非纯 OFL），使用前需核对仓库协议。
