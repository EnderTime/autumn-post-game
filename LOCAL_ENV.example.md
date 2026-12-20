# LOCAL_ENV.example.md — 本机环境变量模板

请将本文件复制为 **`LOCAL_ENV.md`**（已在 `.gitignore` 中忽略，不会被 Git 提交），并填写你本机的实际路径。
其他开发者或 AI Agent 在执行构建、导入、导出命令前，请先读取 `LOCAL_ENV.md`。

## 工具链路径（示例，请替换为本机实际路径）
- `GODOT_EXE`：`<path-to>/Godot_v4.8-stable_win64.exe`
- `GODOT_CONSOLE`：`<path-to>/Godot_v4.8-stable_win64_console.exe`
- `BLENDER_EXE`：`<path-to>/blender.exe`
- `BLENDER_PYTHON`：`<path-to>/Blender 5.3/5.3/python/bin/python.exe`

## 导出模板（可选）
- `GODOT_EXPORT_TEMPLATES`：`<path-to>/export_templates/4.8.stable`

## 其他本机/私有变量（可选）
- 如后续接入云存储、发布 Token、测试服务器地址等，请统一记录在 `LOCAL_ENV.md` 中，切勿写入 `AGENT.md` 或代码仓库。
