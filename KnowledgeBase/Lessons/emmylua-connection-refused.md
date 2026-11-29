# EmmyLua PIE0 连接被拒绝的排查

状态：待确认
适用版本：本项目 2026-11-29 调试环境，编辑器具体版本未记录
记录日期：2026-11-29
最后验证日期：未完成 IDE 连接验证
关键词：EmmyLua、ECONNREFUSED、0.0.0.0、127.0.0.1、9966、PIE0、DS

## 问题现象

用户截图显示 VSCode 连接 0.0.0.0:9966 被拒绝，编辑器窗口显示 DS 准备好。

## 根因

最终根因待确认。静态配置中 PIE0 host 为 0.0.0.0；该地址用于监听，连接本机时改用 127.0.0.1。另有启动时序证据：DS 日志于 19:23:22 开始监听远程端口 30047，客户端日志于 19:24:05 才开始监听本地 9966。不能将 DS 准备好等同于本地客户端已开始监听。截图连接失败的精确时间未记录，不能据此断言时序就是唯一根因。

## 解决方式

将工程 .vscode/launch.json 的 PIE0 host 改为 127.0.0.1，保留 port=9966。等本地客户端启动后再连接 PIE0。重启调试后检查自动生成配置是否覆盖地址。若排查 BeginPlay，需注意连接较晚可能错过执行时机；Wait IDE 的官方说明明确涉及 DS，不应当作所有客户端启动断点的保证。

## 验证依据

- 2026-11-29 已修改并解析 JSON，确认 PIE0=127.0.0.1:9966。
- 同日 Get-NetTCPConnection 确认 9966 处于 Listen，所属进程 ShadowTrackerExtraUGCEditor，PID=29348。仅验证监听，未主动连接或验证断点。
- 引擎现有日志位于安装目录 ShadowTrackerExtra/Saved/Logs/Test/：DSlog/FullLog/2026.11.29-19.23.12_ds__dkeydlti6tjysl_realtime.log 第 583–584 行；Clientlog/LuaLog/2026.11.29-19.23.06_client__dkeydlti6tjysl_p10001.log 第 21–22 行。无需复制包含认证参数的完整日志。

## 官方参考

已读取 https://developer.gp.qq.com/oasiswikiweb/#/?path_hash=2TwkK2UV 。官方说明 PIE0 是本地客户端，DS 是远程服务端；Wait IDE 可让 DS 在启动阶段等待 IDE；自动生成调试配置由编辑器管理。官方正文未明确承诺上述 host 修改可以解决本次故障。

## 注意事项

不将端口监听等同于 IDE 已连接或断点可命中；不把远程 DS 地址改为本机地址。本次未验证最终连接结果。

## 变更记录

- 2026-11-29：首次记录，配置和日志已核对，最终连接待确认。
## 2026-11-29 后续排查：自动生成仍只有 PIE0

- 用户后续截图显示 PIE0 调试会话已暂停，调用栈顶部为 Script/Blueprint/bp_ball.lua:37。这验证了本地调试连接和该行断点；截图未能证明连接成功是否由先前 host 修改导致。状态仍为待确认，原因是远程 DS 配置缺失尚未解决。
- 已读取安装目录 Saved/Config/WindowsUGCEditor/UGCSettings.ini 的 [DebugSettings]：bWaitIDE=1、bAutoGenerateVSCodeConfig=1。无需让用户重复开启这两个设置。
- 自动生成后的项目 .vscode/launch.json 仍只有 PIE0，host 又被生成成 0.0.0.0。
- Saved/Logs/ShadowTrackerExtra.log 中 19:36:30 的自动配置覆盖提示和 19:37:43 的 DS 启动成功消息均已核对，未发现足够依据确定缺少 DS 条目的原因。启动请求中 DebugWithVSCode=1、IsUseEmmyDebug=1；不在记录中复制认证参数。
- 对本机编辑器可执行文件的只读字节检索发现 DS 与 PIE/DS 相关配置字段；这仅证明字符串存在，不能证明当前 Linux DS 流程可生成对应条目。REA 深度字符串查询未完成，不能作为反编译结论。
- 用户截图中的 Could not load source 'ugc/ugc_env.lua' 对应选中的引擎栈帧，不是连接被拒绝；点击项目源码栈帧可查看自己的代码。
- 后续需核对本次 DS 的对外调试连接信息及生成条件，不应编造远程 host/port，也不应继续把重新勾选设置描述为已经证实的解决方案。

## 2026-11-29 多客户端端口冲突（日志已确认，修复未验证）

- 用户截图显示管理器中已有 ClientId=1（PID=40060）与 ClientId=0（PID=40392）的两个客户端，VSCode 仍仅有 PIE0。
- 20:22 实际监听检查发现 9966 由 PID=40060 占用；PID=40392 没有独立的 EmmyLua 监听端口，不能凭客户端数量直接添加假定的 9967 配置。
- 编辑器日志中新增客户端 ClientID=0 及 ClientID=2 的启动参数都包含 EmmyPIEPortBias=0。客户端日志在 20:19:19 尝试监听 9966 后明确报告 `[Emmy]address already in use`。同一端口的冲突已由运行日志确认；偏移分配为什么为 0、是否属当前编辑器版本缺陷，尚未确定。
- 筛选证据保存在 Saved/Diagnostics/emmy-client-port-conflict-2026-11-29.txt。没有主动建立调试连接、停止进程或修改启动参数。
- 建议下一次停止现有调试后，使用普通调试入口预先配置两名玩家一次性启动，作为端口分配的对照；成功与否尚未验证。只有确认第二客户端建立独立监听，才应补相应 VSCode 配置。修改 launch.json 的名称或端口不会改变游戏进程实际监听的端口。
