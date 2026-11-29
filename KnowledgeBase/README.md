# 绿洲项目知识库

本地保存官方文档的标题、分类、源路径、文档 ID 和网址。先离线查目录，再联网读取命中的单篇正文。目录同步不下载正文、图片或附件。

项目踩坑与调试经验单独保存在 [Lessons/](Lessons/README.md)，使用 [固定模板](Lessons/TEMPLATE.md) 记录。官方目录同步不会覆盖项目经验；默认检索先显示项目经验，再显示官方目录。

数据来源为 `https://developer.gp.qq.com` 的教程站（oasiswikiweb）和 API 站（oasisapiweb）当前可见目录。两个前端分别使用 `category=wiki` 和 `category=api` 调用公开的 `GetTree` / `GetDocument` 接口；这是当前站点实现，并非官方承诺长期稳定的开放 API。无需账号或第三方 Python 包；需要 Python 3.9 及以上。

## 日常查问题

在工程根目录运行（其他目录需给脚本传完整路径）：

```powershell
python -B KnowledgeBase/oasis.py search 日志
python -B KnowledgeBase/oasis.py search WidgetLayout --category api
python -B KnowledgeBase/oasis.py search 网络 同步 --limit 10
python -B KnowledgeBase/oasis.py search 屏幕调试 --category project
```

项目经验检索 Markdown 全文，返回记录状态与本地绝对路径；新增条目即可检索，无需同步。默认项目经验和官方目录各返回最多 `--limit` 条结果；`--category project` 只查项目经验，`--category api|wiki` 只查官方目录。读取项目记录时注意适用版本和验证依据。

官方目录检索标题、分类和源路径，并通过 `keywords.json` 扩展中英文关联词；多个词按任意匹配计分，原词和标题匹配优先。这是目录检索，不能回答正文中的参数、返回值、示例等细节。也可以用 `rg -n -i 'WidgetLayout|界面' KnowledgeBase/INDEX.md` 直接查目录。

从结果选取文档 ID，再按需联网读取：

```powershell
python -B KnowledgeBase/oasis.py fetch CplApOBZ --category wiki
```

输出正文文件的绝对路径，文件位于工程 `.ai_tmp/oasis-kb/`，附原文链接和实际读取时间。每次 fetch 都重新联网获取，不使用旧正文缓存。阅读该文件后才能依据其正文回答；任务结束按项目规则清理临时正文。未下载图片及附件；需要解释图片或视频时，应额外打开原文对应媒体。

目录没有命中不能证明功能不存在。可换中文词、英文 API 名称，或进入 [教程站](https://developer.gp.qq.com/oasiswikiweb/) / [API 站](https://developer.gp.qq.com/oasisapiweb/) 使用官网全文搜索。目录失效、接口变更、网络失败时应说明实际情况，不凭标题猜测接口。

## 与官网同步

```powershell
python -B KnowledgeBase/oasis.py sync
```

建议每周或编辑器升级后手动运行一次。当前没有设置定时任务，也不会在每次离线查询时同步整个目录。同步同时刷新：

- `index.json`：机器可读的主索引、北京时间同步时间、分类数量、相对上次同步的新增/删除/元数据变化 ID。
- `INDEX.md`：方便人和助手全文检索的分类目录，自动生成，不要手动编辑。

同步会完整获取两份目录，不逐页抓正文。全部目录获取及校验成功后才替换主索引；空目录、接口错误、重复 ID、损坏编码会停止同步。任一类别删除超过旧条目数的 20% 时默认停止；确认官网确有大规模删改后才使用 `sync --allow-large-removal`。同步不是正文更新检查：标题和路径不变的正文改动不会出现在变更列表中，下次 fetch 获取最新正文。

索引范围是接口返回的可见目录，不包含隐藏节点，也不承诺涵盖未列入目录的页面。主索引不保留删除条目和历史版本。`INDEX.md` 写入中断时可以重新运行同步恢复，它只是主索引的阅读副本。

## 维护约定

问题解决后默认评估是否有复用价值，有则按 [项目经验维护流程](Lessons/README.md) 新增或更新条目，并在交付时说明。重复问题更新原记录；未验证的假设标为“待确认”，已有规则但缺少复测依据时标为“项目约束（未复测）”，实际完成场景验证后再标“已验证”。不要虚构版本、报错、根因或历史验证结果。

`keywords.json` 为人工检索辅助词，可补充常用叫法。不要把未经阅读的正文结论、生成的猜测或项目经验混进官方元数据。项目运行行为应结合现有 `AGENTS.md`、代码和引擎日志验证；官网示例与本项目约束冲突时，需要明确说明并遵循项目约束。

知识库与工具是长期交付物，放在 `KnowledgeBase/`；抓取过程文件及按需正文放在 `.ai_tmp/`，不提交 Git。本次未修改 Lua，也无需启动引擎。
