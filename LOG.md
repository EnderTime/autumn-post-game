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

---

## 2026-12-20

### 18:25 | 收到实玩反馈，规划第二轮大更新
- 根据玩家实测反馈整理出 5 大改进方向：
  1. **双端操作升级（参考《原神》）**：PC 端直接追踪鼠标移动旋转视角、长按 `Alt` 呼出鼠标点击 UI 且不转动视角；移动端增加与本游戏手绘信纸风格一致的虚拟摇杆、右侧拖屏转视角及功能按键（交互/车铃/加速）。
  2. **聊天气泡与表情**：NPC 对话后在头顶弹出带颜文字/表情的聊天气泡并缓慢淡出；玩家按 `T` 或点右上角「聊天」按钮发送文字气泡。
  3. **暂停/设置与 Debug 命令行**：`Esc` 或左上角齿轮按钮暂停并进入设置（灵敏度、Gamma 亮度、音量、触控开关）；聊天栏输入 `/` 开头执行 debug 命令（`/tp`、`/time`、`/speed`、`/give`、`/shot` 等），并支持启动参数 `--exec="..."` 注入自动测试命令。
  4. **模型与体验打磨**：黑猫眼睛改为下半圆凸显慵懒悠闲感；「熊馆长」改名为「熊局长」并修正朝向（原来朝向反了面对邮局门）；重建加长拱形木桥并增加桥头石台与土坡衔接彻底解决悬空；非 Shift 默骑速度调慢便于操控；扩大山谷并把猎户木屋移到更远的西北深林，中间加入需要翻越的小山坡。
  5. **Web 导出准备**：检查 Godot 4.8 Web 导出模板情况并配置导出预设。
- 检查发现本地暂未安装 Godot 4.8 导出模板（`%APPDATA%\Godot\export_templates` 为空），稍后在收尾阶段尝试获取或完成完整预设配置。

### 18:36 | 完成建模升级、地形扩展与全套交互/UI/调试重构
- 更新 `tools/terrain_math.py` 与 `scripts/world/terrain_height.gd`：世界扩大至 `WORLD_HALF = 96.0`，猎户木屋移至更远的西北深处 `(-48.2, -39.8)`，中间新增需要翻越的 **望谷山坡**（设有瞭望长椅、路标与路灯），并在桥头加入平滑衔接土坡。
- 更新 `blender/b_helpers.py`、`blender/build_all_assets.py`：给主角黑猫新增真·下半圆平顶慵懒眼（`add_half_disc_lower`）；重建加长拱形木桥（`13.6m` 跨度 + 桥头鹅卵石石台 + 斜坡踏板 + 6 根深埋桥墩），彻底解决悬空问题；重新生成 `terrain_autumn.png` 与全套 `.glb`。
- 重构 `cat_cyclist.gd`：PC 端实现类《原神》鼠标直接追踪转视角、长按 `Alt` 呼出鼠标且不转视角、滚轮微调视距；默认非加速骑行速度由 `10.5` 调慢至 `6.2`（Shift 加速 `12.2`）更易操控；预留完整移动端摇杆/拖屏/按钮接口。
- 新增 `bubble_layer.gd`（屏幕空间锐利投影气泡，支持 NPC 颜文字反应气泡与玩家文字气泡，缓慢淡出）和 `touch_controls.gd`（暖色信纸风格虚拟摇杆 + 交互/叮铃/加速圆钮）。
- 重构 `game_ui.gd` 与 `main.gd`：加入左上角 `⚙` 与 `Esc` 暂停页、系统设置页（灵敏度、Gamma 亮度、主/音乐/音效音量、触控按键自动/开/关）、`T` 聊天栏（`/` 开头执行 debug 命令）、启动参数 `--exec=` 自动测试注入，并全局将「熊馆长」改为「熊局长」且修正熊局长与红邮箱朝向（`yaw_deg = 0.0`）。

### 18:45 | --exec 实机多角度验证与 Web 导出配置
- 通过 `--exec=` 连续两轮自动传送并截图验收：
  - 黑猫下半圆慵懒眼神超级可爱，熊局长正面朝向邮局广场且带 `(^◡^)ﾉ 路上小心!` 气泡；
  - 东西两座拱形木桥均严丝合缝连接两岸河堤，完全消除悬空；
  - 望谷山坡视野开阔，通往远处猎户木屋的路线清晰；
  - 修复初次验证中 `BubbleLayer`/`TouchControls` 因 `_ready` 未调用 `set_anchors_and_offsets_preset` 导致气泡挤到左上角与右侧按钮偏移的问题，并挪开一盏位于雾松林路中央的路灯。
- 更新 `export_presets.cfg`（单线程免 SharedArrayBuffer、启用移动端虚拟键盘、`exclude_filter` 排除源码与临时文件）与 `project.godot`（`renderer/rendering_method.web="gl_compatibility"`）。
- 执行 `--export-release "Web"` 时确认本地尚未安装 Godot `4.8.stable` Web 导出模板（缺少 `web_nothreads_debug.zip` 与 `web_nothreads_release.zip`），已在回复与 `AGENT.md` 中标注一键安装后即可直接导出。

### 20:00 | 规划第三轮精细打磨（6 项体验与场景问题）
- 收到玩家详细反馈，逐项落实：
  1. 移动端摇杆改为**固定位置方向按键（↑↓←→）**，支持**按压不抬手直接滑动切换方向**。
  2. 新增主要路径清障检查，修复已发现阻挡物：西桥正中央路灯、松鼠奶奶家门口路灯、望谷山坡挡路树、斜坡浮空长椅与山坡旁紧贴的两棵树。
  3. NPC 交互改为**可点击头顶/气泡触发**；PC 保留 `E` 键并提示「`E` 或点击气泡」，移动端仅显示点击气泡并**移除右下角交互键**。
  4. 与 NPC 对话时，**NPC 平滑转向主角**增强沉浸感。
  5. 新增**下车步行**机制（PC 按 `F` / 移动端按「下车」）：自行车留在原地停放，黑猫出现在车左侧步行；回到车旁按 `E`/点击气泡/按 `F` 重新骑上。
  6. 移动端按住「加速」时按钮周围出现**扩散波纹圆圈**；`Esc` 暂停页下方新增操作说明；所有按钮/提示严格区分 PC 与移动端（移动端不出现键盘提示，并为地图/邮袋/信件补全一键关闭按钮）。

### 20:09 | 完成 6 项打磨并达成全路 0 阻挡物验收
- 通过 Blender 新增 `blender/build_cat_walker.py`，导出 `cat_walker.glb` 与 `parked_bike.glb`，实现下车后黑猫出现在自行车左侧摇摆步行、红单车斜撑停放且可点击/按 `E`/按 `F` 重新骑上。
- `touch_controls.gd` 替换为固定位置 `▲ ▼ ◀ ▶` 方向键，支持按压不抬手直接滑动转向，去掉右下角交互键，并新增按住「加速」时的双层金色扩散波纹圆圈。
- `bubble_layer.gd` 新增近距 NPC/物品/单车气泡屏幕点击触发；底部提示改为可点击按钮，并随 PC/移动端自动切换文案；`game_ui.gd` 在暂停页底部加入分平台操作说明，同时为地图/邮袋/信件补全触控关闭按钮。
- `world_builder.gd` 新增自动道路清障检查（`_audit_road_clearance`），修复西桥路灯、松鼠奶奶门口路灯、望谷山坡挡路树、紧贴双树与浮空长椅（长椅按坡面法线与最低脚高度贴地），并调远镇口路牌与雾松林路灯后达成 `ROAD_CLEARANCE_AUDIT: 0 blockers (201 trees checked)`！
- NPC 对话时自动平滑转向主角；最终截图确认下车停放 `◈` 标志、PC/移动端提示隔离与加速扩散圆圈全部干净准确，清理 `tmp/` 并提交 git。

### 20:06 | 渲染游戏导出图标并写入项目配置
- 编写 `blender/render_game_icon.py`，基于实际黑猫邮差模型（下半圆慵懒眼、邮差帽、红金围巾、装满信件的编织车筐）与暖色圆形光晕 + 秋日红枫银杏背景，渲染 `assets/icon.png`（512×512）、`assets/icon_180.png` 与 `assets/icon_144.png`。
- 审阅初稿后将背景叶簇后移并调整构图，让暖奶油光晕完整环绕黑猫轮廓，小尺寸下也辨识度极高。
- 将图标接入 `project.godot`（`config/icon`）与 `export_presets.cfg`（Web/PWA `144/180/512` 图标与秋日背景色），并登记至 `RESOURCES.md`。

### 20:36 | 重构为全静态模块化 Godot 场景树（30 个 `.tscn`）
- 应协作开发需求，编写 `tools/bake_scenes.gd` 将原本运行期动态搭建的世界固化为 30 个干净、可在 Godot 3D 编辑器直接打开拖拽编辑的静态场景：
  - `scenes/characters/`：`cat_cyclist.tscn`（含 `BikeVisual`/`WalkerVisual`/`ParkedBike`/灯光/粒子/相机）与 5 个动物 NPC 子场景（内置 `Interactable`）。
  - `scenes/buildings/`：5 座建筑子场景（内置 `ChimneySmoke`）。
  - `scenes/props/`：16 个道具/植被子场景（木桥、带灯光路灯、带交互红邮箱与草帽、长椅、围栏、路标、南瓜、蘑菇、灌木、岩石、4 种秋树）。
  - `scenes/ui/game_ui.tscn`、`scenes/world.tscn`（按区域分组整理）、`scenes/main.tscn`（完整双层渲染树）。
- 重构 `world_builder.gd`、`cat_cyclist.gd`、`interactable.gd`、`main.gd` 改为直接绑定场景树中已有静态节点，零重复生成。
- 实机截图验收 `static_dismount` / `static_bridge` / `static_fox` 画面与交互完全一致，清障审计保持 `0 blockers (201 trees checked)`！

### 21:11 | 剥离本机路径与隐私配置，为协作推送 GitHub 做准备
- 新增 `LOCAL_ENV.md` 保存本机工具路径（Godot / Blender / Python），并在 `.gitignore` 中忽略 `LOCAL_ENV.md`、`*.local.md` 与 `.env*`。
- 新增入库模板 `LOCAL_ENV.example.md`，清理 `AGENT.md` 中所有硬编码的本机路径，改用占位符并指导其他开发者/Agent 优先创建并读取 `LOCAL_ENV.md`。
