# LOG.md — 《秋风邮路》开发日志

按时间顺序记录每一小步的想法、决策、踩坑与进展。

---

## 2026-12-19

### 22:04 | 启动项目，确认工具链
- 用户希望模仿《A Short Hike》美术风格（手绘风 + 像素风 + Low Poly）和《Easy Delivery Co.》前期送货循环，做一个秋日骑自行车送报送信的 3D Demo。主角是黑猫，其他角色也是 Q 版常见动物，整体温馨治愈。
- 检查了环境：`git 2.56.1`、`Godot 4.8.stable`（MCP 已连上）、`Blender 5.3.1`（命令行可用，MCP 插件未连接，打算直接用 headless Blender Python 批量建模导出 `.glb`）。
- Blender 自带 Python 3.13.13 + `numpy 2.3.4`（没有 `PIL`），不过手写 `zlib/struct` 写 PNG、`wave` 写 WAV 完全零依赖，反而很干净可控。
- 初始化 git 仓库，并建立 `.gitignore` 与 `AGENT.md`。

### 22:06 | 调研免费开放素材网站并完善 RESOURCES.md
- 检索核实了适合本项目风格的免费 CC0 / 开源资源站：Kenney、Quaternius、KayKit、Poly Pizza、Lospec、Poly Haven、ambientCG、OpenGameArt、Freesound、itch.io、Incompetech 以及开源中文像素字体（Fusion Pixel Font、Cubic 11、Zpix）。
- 将这些站点及许可注意点整理进 `RESOURCES.md` 第三章，并区分了 CC0 与 CC-BY / 商业限制条款。
- 本 Demo 仍坚持「尽量自制」原则：贴图、3D 模型与音乐音效全部用脚本在本地程序化手绘/合成，确保风格高度统一且零版权风险。

### 22:07 | 设计世界布局与核心循环
- 确定游戏名：《秋风邮路》（Autumn Post）。
- 采用《A Short Hike》招牌的「低分辨率 3D 像素视口（640×360 Nearest 放大）+ 原生 1280×720 清晰简体中文 UI」双层渲染方案，既保留温馨颗粒像素味，又让中文信件清晰易读。
- 规划 Compact 160m × 160m 秋日山谷地图：红叶镇（邮局/熊馆长、面包房/兔婶婶）→ 过木桥小溪 → 金穗谷（柴犬阿木送报+找草帽、松鼠奶奶送家书+板栗+读信+收下回信）→ 雾松林（红狐猎户阿松送明信片+读信+收下回信）→ 暮色返程回镇寄信结单。
- 下一步：编写 `tools/terrain_math.py`（Blender/Godot 共享地形高度定义）与 `tools/generate_textures.py`（手绘风像素贴图生成器）。

### 22:09 | 生成手绘风像素贴图与秋日背景音乐/音效
- 完成 `tools/terrain_math.py`，统一采用 Godot `(gx, gz)` 世界坐标定义起伏地形、小溪河床、三段闭合环路土路与两座木桥桥面，避免 Blender/Godot 坐标镜像错位。
- 完成 `tools/generate_textures.py`（纯 stdlib `zlib/struct` + `numpy`），一次生成 17 张 32~512px 手绘像素风贴图，包括整张 `terrain_autumn.png`。预览确认道路、小溪、红叶碎点与屋顶瓦片效果很温馨！
- 完成 `tools/generate_audio.py`，合成了 16 小节 F 大调木吉他+卡林巴秋日主题循环 BGM、微风环境音、自行车铃、送信和弦、翻信纸与 6 种动物角色短音。
- 顺手修复了 `make_paper_rustle` 中浮点边界负值导致 `** 1.4` 产生 `NaN` 的警告，重新生成全部音频。
- 已将上述 30 个自制资源补录进 `RESOURCES.md`，准备提交并开始 Blender 5.3 批量低模建模。

### 22:12 | 完成 Blender 5.3 全套 28 个低模资产建模并目视打磨
- 编写 `blender/b_helpers.py` 与 `blender/build_all_assets.py`，批量建模并导出 28 个 `.glb`：山谷地形、黑猫骑复古红自行车（拆分车轮/车把/脚踏/围巾/猫尾节点供 Godot 程序动画）、5 位 Q 版动物 NPC、5 座温馨建筑、拱形木桥、4 种秋日树木与 10 种生活道具。
- 生成全角色预览图 `blender/preview_cast.png` 后发现三处小瑕疵并当场修复：黑猫尾巴贴合躯干、柴犬背带裤抬高并补上肩带、红狐提灯补上木质灯顶与底座。再次渲染确认全员造型圆润可爱！
- 同步建立 Godot `project.godot`、`scripts/world/terrain_height.gd`（与 `terrain_math.py` 严格一致）及两个自定义着色器 `autumn_water.gdshader`、`sky_gradient.gdshader`。
- 下一步：在 Godot 4.8 中编写全局状态/音频管理器、黑猫骑行控制器与秋日世界搭建脚本。

### 22:20 | 搭建 Godot 4.8 世界、骑行控制器与完整任务剧情
- 完成 `audio_manager.gd`（循环 BGM/风声、车铃、送信和弦与 6 种动物短音）、`game_state.gd`（清晨出发→金穗谷→雾松林→暮色返程完整任务链、桂花板栗捎带支线、找草帽支线、两封可拆读信件与两封回信寄出）。
- 完成 `interactable.gd`（角色头顶悬浮 `! / ✉ / ★ / ✓` 提示）与 `cat_cyclist.gd`（地形法线贴合、车轮/脚踏/车把/围巾/猫尾动画、后轮落叶粒子、车铃+小跳、平滑跟随相机及 Q/R/右键视角旋转）。
- 完成 `world_builder.gd`（放置全部建筑、NPC、两座木桥、小溪水面着色器、155+ 棵分区秋树、岩石/灌木/蘑菇/南瓜、飘落枫叶/银杏叶、烟囱炊烟、暮色萤火虫与早午晚动态光照渐变）。
- 完成 `map_canvas.gd` 与 `game_ui.gd`（双层渲染：640×360 像素 3D + 1280×720 清晰简体中文手绘信纸 UI，涵盖标题页、HUD 罗盘、打字机对话、带红蜡封读信界面、手绘秋日地图、邮袋清单与「今日邮路小结」结算卡）。

### 22:28 | 实机截图验收与细节打磨
- 初次运行发现此前 `--import` 因未忽略 `blender/*.blend` 提前中断，导致 `.glb` 未生成导入缓存；立即在 `blender/` 与 `tools/` 加入 `.gdignore` 并重新完成全部 60 个资产干净导入。
- 编写可选命令行参数 `--verify-shots` 自动截取 8 张 1280×720 实机画面并逐张检查，发现并修复了 5 处细节：
  1. 标题卡片改为靠左上留白排布，完整露出红叶镇邮局、熊馆长、兔婶婶与黑猫邮差。
  2. 略微调低清晨/正午太阳强度与雾浓度，使白天色彩更温暖饱和。
  3. 木桥桥面与地形判定同步从 `1.55` 调至 `1.32`，让桥头两端严丝合缝贴入溪岸土路。
  4. 提高头顶 `Label3D` 的 `pixel_size` 与渲染优先级，确保 `! / ★ / ✉` 任务图标清晰醒目；微调落叶尺寸以免近景误看成木板。
  5. 手绘地图中「面包房」标签左移避开邮局红圈；对话栏开启时自动隐藏右下角按键提示条避免重叠。
- 复检截图全部干净美观，清理临时 `tmp/` 目录并完成最终提交！
