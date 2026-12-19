# LOG.md — 《秋风邮路》开发日志

按时间顺序记录每一小步的想法、决策、踩坑与进展。

---

## 2026-12-19

### 22:04 | 启动项目，确认工具链
- 用户希望模仿《A Short Hike》美术风格（手绘风 + 像素风 + Low Poly）和《Easy Delivery Co.》前期送货循环，做一个秋日骑自行车送报送信的 3D Demo。主角是黑猫，其他角色也是 Q 版常见动物，整体温馨治愈。
- 检查了环境：`git 2.56.1`、`Godot 4.8.stable`（MCP 已连上）、`Blender 5.3.1`（命令行可用，MCP 插件未连接，打算直接用 headless Blender Python 批量建模导出 `.glb`）。
- Blender 自带 Python 3.13.13 + `numpy 2.3.4`（没有 `PIL`），不过手写 `zlib/struct` 写 PNG、`wave` 写 WAV 完全零依赖，反而很干净可控。
- 初始化 git 仓库，并建立 `.gitignore` 与 `AGENT.md`。
