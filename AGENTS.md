# AGENTS.md

本文件约束所有 AI / 自动化助手在本工程中的操作方式。

## 临时文件

- 所有 AI 产生的临时文件必须放在工程根目录下的 `.ai_tmp/` 中。
- “临时文件”包括但不限于：截图、日志摘录、崩溃分析脚本、`*.py` / `*.js` / `*.ps1` 辅助脚本、克隆的工具仓库、导出的 dump、测试输出、临时文本。
- 禁止在工程根目录、`Asset/`、`Script/` 下直接创建临时文件。
- 任务结束前清理 `.ai_tmp/`，只保留用户需要的最终交付物。
- `.ai_tmp/` 已加入 `.gitignore`，不应提交到 Git。
- 需要长期保留的日志/证据请留在 `Saved/` 下，或先与用户确认位置，不要放回工程根目录。

## 修改范围

- 只修改与当前任务直接相关的文件；不要顺手整理无关资源。
- 不提交、不推送 Git，除非用户明确要求。
- 修改 Lua 后至少做一次语法解析；能用引擎日志验证的，优先看日志证据。
- 不要用 `UGCWidgetUtility.CreateWidget` 实例化 `UserWidgetLayout` / WidgetLayout 资源；这类资源走 `SetWidgetLayout` + `CustomUserWidgetLayoutList`。需要独立显示时，应使用普通 UserWidget 资源。

## 本项目注意事项

- 调试信息统一由 `Script/Blueprint/UGCGameState.lua` 通过 `UGCDebugSystem.PrintToScreen` 输出，不再引入 UMG / WidgetLayout 调试面板。
- 需要临时增加显示项时，优先复用屏幕调试文字；不要为此新建或实例化 WidgetLayout 资源。
