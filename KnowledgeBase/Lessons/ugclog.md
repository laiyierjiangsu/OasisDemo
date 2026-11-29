# 文件日志统一使用 UGCLog

状态：项目约束（未复测）
适用版本：本工程；独立 Lua 5.1 检查通过，绿洲编辑器运行尚未验证
记录日期：2026-11-29
最后验证日期：2026-11-29（独立 Lua 验证；未进行引擎运行验证）
关键词：UGCLog、ugclog、ugcprint、日志、nil、循环表、UGC_DEV_LOG、bEnableUGCDebugLog

## 问题现象

项目原先没有 UGCLog 模块，各脚本直接使用 ugcprint，并手动拼接参数。用户要求接入官方文档介绍的自定义日志工具，今后统一使用。

## 根因

官方此节提供的是可集成的 Lua 示例，不应将其视作项目已经具备的全局函数。项目静态检索未找到实现；未声称本次发生过 nil 拼接运行报错。

## 解决方式

模块放在 `Script/Common/UGCLog.lua`。每个使用者显式引入局部模块，避免依赖其他 Actor 的加载顺序：

```lua
local UGCLog = UGCGameSystem.UGCRequire("Script.Common.UGCLog")
UGCLog.Log("[Room] Spawn result", count, actor, nil)
UGCLog.LogError("[Room] Spawn failed", classPath)
UGCLog.LogIf(count > 100, "[Room] Large count", count)
```

- Log、LogIf、LogUEObj 等开发日志使用 ugcprint，遵循官方 UGC_DEV_LOG 和 bEnableUGCDebugLog 开关。UGC_DEV_LOG 为 nil/false 或 bEnableUGCDebugLog 为 0 时，普通日志不输出。
- LogError、LogErrorIf 使用 print，不受开发日志开关控制；LogGameFlow 同样使用 print，追加递增步骤编号。正常信息不要用错误接口绕过开关。
- 支持多参数及中间/末尾 nil、嵌套表、UE userdata 的完整名称。相较官方示例增加循环引用检测，限制表深度为 5、每条消息表遍历总条目为 100、正文约 10 KB，避免无限展开。表字段顺序不保证，userdata 查询异常退回 tostring。
- 未复制官方示例中无实际用途的 TableHelper 依赖。不创建全局 UGCLog，调用前显式 UGCRequire。
- bp_ball、bp_room、UGCGameState、Action_PlayerLeave 的现有日志已迁移；屏幕数量文字仍通过 UGCGameState 的 PrintToScreen 输出。

## 验证依据

2026-11-29 用临时安装的 lupa 2.8 / Lua 5.1：解析全部 10 个工程 Lua 文件；检查 nil 参数位置、循环表、模拟 UE 对象及查询失败、开发日志开关、条件输出、双端标签、长度/条目限制和流程编号；通过模拟 UGCRequire 加载四个已迁移脚本。验证结果见 `Saved/Validation/ugclog-2026-11-29.txt`。

该验证使用模拟引擎接口，不能代替绿洲引擎实际的模块加载、UE 对象转换、客户端/DS 路由及控制台开关验证。本次未重启或热重载用户的调试进程。

## 官方参考

已读取 [调试日志说明](https://developer.gp.qq.com/oasiswikiweb/#/?path_hash=CplApOBZ) 中“更方便的自定义日志打印工具”及日志路由说明。官方示例是本模块调用接口和日志开关的依据；循环检测及遍历限制属于项目补充。

## 注意事项

官方说明：ugcprint 在 PIE 可见于双端，真机只在 DS 日志中输出；print 可用于客户端和 DS 日志。因此真机客户端排查时注意输出渠道。避免逐帧输出大表。项目屏幕调试规则另见 screen-debug-output.md，不由本模块取代。

## 变更记录

- 2026-11-29：集成项目模块并迁移已有日志，独立 Lua 检查通过，待引擎验证。
