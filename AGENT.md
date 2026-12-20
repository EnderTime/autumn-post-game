# AGENT.md — 《秋风邮路 (Autumn Post)》项目协作指南

本文档面向后续参与本项目的 AI Agent 与人类开发者，记录项目架构、工具链、运行方式、美术风格规范与协作注意事项。

## 1. 项目概览
- **游戏名称**：《秋风邮路》（Autumn Post）
- **语言**：简体中文（所有游戏内 UI、对话、信件、路标、结算卡片均使用简体中文）
- **类型**：3D 温馨治愈系骑行送货模拟 Demo
- **风格参考**：
  - 美术风格：《A Short Hike》（Low-Poly 建模 + 手绘风像素纹理 + 低分辨率像素化 3D 视口渲染 + 明亮秋日色调）
  - 核心玩法：《Easy Delivery Co.》前期轻松送货循环（从邮局出发 → 乡间/深林送报送信 → 途中帮忙、读信、收下回信 → 暮色返回邮局寄出结单）
- **主角与角色**：Q 版常见动物角色，主角为戴着红色围巾、骑复古红色自行车的**黑猫邮差**。

## 2. 工具链与环境路径
- **Godot 版本**：`4.8.stable.official`
  - 可执行文件路径：`C:\Users\23251\Gemini_workspace\Utils\Godot_v4.8\Godot_v4.8-stable_win64.exe`
  - 控制台路径：`C:\Users\23251\Gemini_workspace\Utils\Godot_v4.8\Godot_v4.8-stable_win64_console.exe`
  - MCP Server：`godot`（可用 `run_project`、`get_debug_output` 等工具）
- **Blender 版本**：`5.3.1`
  - 可执行文件路径：`C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`
  - 内置 Python：`C:\Program Files\Blender Foundation\Blender 5.3\5.3\python\bin\python.exe`（包含 `numpy 2.3.4`，无 `PIL`；生成 PNG 使用内置 `zlib`/`struct` + `numpy`，生成 WAV 使用 `wave` + `numpy`）
  - 注：当前环境未安装 Blender MCP addon，所有 Blender 建模与导出均通过 headless CLI 脚本驱动（`blender.exe --background --python blender/<script>.py`）。
- **Git**：`git 2.56.1`

## 3. 目录结构
```text
hike-3d-game/
├── project.godot          # Godot 4.8 项目配置（1280×720 窗口，像素风渲染）
├── AGENT.md               # 本文件（项目协作说明）
├── LOG.md                 # 按时间顺序记录的开发者日志（少量多次）
├── RESOURCES.md           # 资源清单（自制/外链来源）及免费素材网站汇总
├── tools/                 # Python 离线生成脚本（像素贴图、音乐与音效）
├── blender/               # Blender 建模脚本（.py）、源工程（.blend）及渲染预览
├── assets/
│   ├── models/            # Blender 导出的 .glb 低模资产
│   ├── textures/          # 手绘像素风 PNG 贴图（Nearest 采样）
│   └── audio/             # 自制程序合成 BGM 与 SFX（.wav）
├── shaders/               # 自定义着色器（水波、像素轮廓/树叶飘动、天空渐变等）
├── scenes/                # 静态可编辑 Godot 场景树（模块化子场景便于人机协作）
│   ├── main.tscn          # 主场景（SubViewportContainer → SubViewport → World + CatCyclist，以及 GameUI）
│   ├── world.tscn         # 完整秋日山谷静态场景（按 Environment / TerrainAndWater / MapleTown / GoldenValley / HillOverlook / ForestHollow / TreesAndNature / Particles 分组）
│   ├── characters/        # cat_cyclist.tscn 及 5 位动物 NPC 子场景
│   ├── buildings/         # 5 座建筑子场景（含烟囱炊烟）
│   ├── props/             # 木桥、路灯（含灯光）、邮箱/草帽（含 Interactable）、长椅、树木等 16 个道具子场景
│   └── ui/                # game_ui.tscn
└── scripts/               # GDScript 游戏逻辑
    ├── autoload/          # 全局管理（任务状态、音频、对话与时间光照）
    ├── player/            # 黑猫骑行控制器、相机跟随、动画反馈
    ├── world/             # 地形高度查询、落叶、NPC 交互、拾取物
    └── ui/                # 复古信纸风 HUD、对话、读信、地图、结算卡
```

## 4. 美术与技术约定
1. **双重分辨率像素美学（《A Short Hike》式）**：
   - 3D 世界通过 `SubViewportContainer`（`stretch_shrink = 2` 或 3，推荐 `640×360` 渲染放大至 `1280×720`）以 `TEXTURE_FILTER_NEAREST` 输出，呈现干净柔和的像素块感。
   - 简体中文 UI 放在外层 `CanvasLayer` 上，以原生 `1280×720` 渲染，保证汉字清晰易读且保留手绘信纸与像素边框感。
2. **贴图采样**：所有 3D 像素贴图材质必须设置为 `Nearest`（无 Mipmap 或 `Nearest Mipmap`），避免发糊。
3. **坐标系与比例**：
   - Blender 中 `Z` 向上、`1 unit = 1m`；导出 `.glb` 时默认自动转为 Godot 的 `Y` 向上。
   - 角色身高约 `1.0m ~ 1.35m`（Q 版大头比例），自行车总长约 `1.6m`，建筑门高约 `1.9m ~ 2.2m`。
4. **地形高度同步**：
   - 地形高度函数在 `tools/terrain_math.py`（Blender 生成时用）与 `scripts/world/terrain_height.gd`（Godot 放置物体/骑行贴地/碰撞参考时用）中保持完全一致的数学定义！修改地形前务必两边同步更新。
5. **字体规范**：
   - 不要将 Windows 系统商业字体（如 `msyh.ttc`）提交进仓库。优先使用 Godot `SystemFont` 回退链（`"Microsoft YaHei", "SimHei", "Noto Sans CJK SC"`）保证跨设备可显示中文，并可在需要时引入开源免费中文字体（需在 `RESOURCES.md` 标注许可）。
6. **文档与版本管理习惯**：
   - 每完成一小步就在 `LOG.md` 追加一条简短的时间顺序记录。
   - 每新增/修改一个美术或音频资源，同步更新 `RESOURCES.md`。
   - 每个里程碑完成后执行 `git commit`，保持提交粒度清晰。

## 5. 常用命令
```powershell
# 生成所有手绘像素风贴图
& "C:\Program Files\Blender Foundation\Blender 5.3\5.3\python\bin\python.exe" tools/generate_textures.py

# 生成自制秋日音乐与音效
& "C:\Program Files\Blender Foundation\Blender 5.3\5.3\python\bin\python.exe" tools/generate_audio.py

# 运行 Blender 无头脚本建模并导出 GLB 资产
& "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python blender/build_all_assets.py

# 运行 Godot 语法检查 / 导入资源
& "C:\Users\23251\Gemini_workspace\Utils\Godot_v4.8\Godot_v4.8-stable_win64_console.exe" --headless --path . --import

# 启动游戏
& "C:\Users\23251\Gemini_workspace\Utils\Godot_v4.8\Godot_v4.8-stable_win64.exe" --path .

# 启动时注入自动化调试命令（支持分号分隔）
& "C:\Users\23251\Gemini_workspace\Utils\Godot_v4.8\Godot_v4.8-stable_win64_console.exe" --path . -- "--exec=ui play; tp bridge_e; cam 52 -16 11.5; wait 0.4; shot check_bridge; quit"

# 导出 Web（需先在 Godot 编辑器 → 编辑器 → 管理导出模板 中安装 4.8.stable 模板）
& "C:\Users\23251\Gemini_workspace\Utils\Godot_v4.8\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-release "Web" "builds/web/index.html"
```

## 6. 任务与剧情设计速览
- **红叶镇（西南）**：熊局长（邮局出发/收信结单）、兔婶婶（面包房支线：托带桂花板栗）。
- **金穗谷（东北）**：过加长拱形东木桥。柴犬阿木（送《秋日早报》+ 帮找被风吹走的草帽）、松鼠奶奶（送孙子的家书 + 桂花板栗、帮读信、收下回信）。
- **望谷山坡（中西北）**：连接金穗谷/西木桥与雾松林深处的高地小坡，设有瞭望木椅与路标。
- **雾松林（西北深处）**：红狐猎户阿松（送旧友明信片、读信、收下回信与松果谢礼）。
- **时间与光线流转**：清晨(08:00) → 正午(11:30) → 午后金晖(15:30) → 暮色点灯(18:00)，随任务进度平滑过渡。

## 6.1 调试命令行（聊天栏 `/` 或 `--exec=`）
- `/help`：列出可用命令
- `/tp <地点|x z>`：支持 `town`、`post`、`bear`/`熊局长`、`bakery`、`rabbit`、`bridge_e`/`东桥`、`bridge_w`/`西桥`、`hat`/`草帽`、`dog`/`阿木`、`squirrel`/`松鼠奶奶`、`hill`/`山坡`、`fox`/`阿松`
- `/time <0..1|morning|noon|afternoon|dusk>`：切换时间与光照
- `/speed <num>`、`/gamma <num>`、`/sens <num>`：调节速度、亮度与灵敏度
- `/touch <auto|on|off>`、`/mouselock <on|off>`：测试移动端触控 UI 与鼠标锁定
- `/give <all|bag|cake|hat|replies>`：发放任务道具
- `/bubble <target_id> <text>`、`/cam <yaw> <pitch> <dist>`、`/shot <name>`、`/wait <sec>`、`/ui <title|play|map|bag|pause|settings|chat|close>`、`/interact`、`/ending`、`/pos`、`/quit`

## 7. 已知注意事项
- Windows PowerShell 5.1 不支持 `&&` 连接命令，请用 `;` 分隔并检查 `$LASTEXITCODE`。
- 不要随意更改 `blender/build_all_assets.py` 输出的 `.glb` 节点名（如 `WheelFront`, `WheelRear`, `Handlebar`, `RiderBody`, `Scarf`, `Tail`），Godot 的骑行动画脚本依赖这些命名。
