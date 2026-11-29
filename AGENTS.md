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

- 文件日志统一通过 `local UGCLog = UGCGameSystem.UGCRequire("Script.Common.UGCLog")` 引入，普通诊断用 `UGCLog.Log(...)`，错误用 `UGCLog.LogError(...)`；支持多参数，不需要先拼接字符串。普通日志受 `UGC_DEV_LOG` 和 `bEnableUGCDebugLog` 控制，错误日志不受这两个开关控制。
- 屏幕调试信息统一由 `Script/Blueprint/UGCGameState.lua` 通过 `UGCDebugSystem.PrintToScreen` 输出，不再引入 UMG / WidgetLayout 调试面板。
- 需要临时增加显示项时，优先复用屏幕调试文字；不要为此新建或实例化 WidgetLayout 资源。

## 官方文档知识库优先检索

- 处理本工程的绿洲编辑器、UGC、Lua API、UI、网络同步等问题或实现需求时，先阅读 `KnowledgeBase/README.md`，使用 `python -B KnowledgeBase/oasis.py search <关键词>` 优先检索项目踩坑记录，再查本地官方目录。打开命中的 `KnowledgeBase/Lessons/` 文档，核对状态、适用范围及证据；也可用 `rg` 检索项目记录和 `KnowledgeBase/INDEX.md`。
- 目录只包含标题、分类、路径和链接。涉及接口用法、参数、返回值、限制或示例时，必须对命中文档执行 `python -B KnowledgeBase/oasis.py fetch <ID> --category wiki|api`，实际阅读输出的正文文件再回答或实施。不能把标题匹配当成正文证据。
- 查询时使用中文描述与可能的英文 API 名称；本地目录未命中时再用官网全文搜索，必要时同步目录。不能因索引未命中而断言不存在相关功能。
- 回答文档结论时附官方原文链接；区分官方说明、项目日志验证结果与推测。知识库不覆盖本文件中的项目约束。
- 用户要求同步官网目录时执行 `python -B KnowledgeBase/oasis.py sync`。关注 `index.json` 中同步时间和变更列表；目录同步不代表检查过正文更新。没有授权的定时同步安排时不自行创建自动化任务。
- 按需正文位于 `.ai_tmp/oasis-kb/`，每次 fetch 联网更新，任务结束清理；网络或接口失败时明确说明，不以过期目录或猜测冒充已读正文。

## 项目经验沉淀

- 开发或排错完成后，主动评估是否产生了可复用的经验；有则检索已有记录，按 `KnowledgeBase/Lessons/TEMPLATE.md` 在 `KnowledgeBase/Lessons/` 新增或更新条目，同时维护该目录 README 入口，并在任务交付时说明。不必等用户再次提醒。
- 项目经验独立维护，不写入官网生成的 `index.json` / `INDEX.md`；官网同步不应覆盖项目记录。
- 记录问题现象、根因、解决方式、适用版本、关键词与验证证据；缺失信息明确写未记录或待确认。没有实际验证不能标为“已验证”；已有规则但未复测的标为“项目约束（未复测）”。
- 区分官方正文依据、代码静态核对、引擎运行验证与推测，禁止虚构历史报错、根因、版本或测试结果。长期日志证据放在 `Saved/`；临时产物仍放在 `.ai_tmp/` 并清理。
- 版本变更或新证据推翻旧结论时，更新状态、适用范围和变更记录；重复问题优先补充原条目。
