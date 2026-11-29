# 客户端调试管理器创建失败排查

状态：待确认
适用版本：Test.ugcproj 记录 1.39.13.16226；当前项目调试环境
记录日期：2026-11-29
最后验证日期：未验证修复；2026-11-29 已核对现有引擎日志
关键词：客户端调试管理器、创建客户端、ClientId、TeamId、DebugGameThread、CheckLuaStateContext、no active session

## 问题现象

用户反馈管理器无法创建客户端，具体 UI 提示未提供。20:18:15 点击创建的日志参数为 TeamId=1、ClientId=0；20:19:55 再次操作参数为 TeamId=2、ClientId=2。

## 根因

待确认。前一操作后存档注册流程出现 CheckLuaStateContext 的 DebugGameThread / not in GameThread 警告。警告是实际日志证据，但尚不能证明其为创建失败的唯一原因。

较早的 20:15–20:16 日志还显示一个遗留客户端没有 active session，管理器不跟踪。不能凭旧记录断言后续创建时依然没有会话。

## 解决方式

建议先通过编辑器正常调试入口启动可用的 DS/客户端会话，再在管理器里使用与已有客户端不重复的 ClientId 和符合预期分队的 TeamId 创建。需要快速验证多人时，可先用普通调试入口设置玩家数量，作为管理器路径的对照。上述方法未实际复测成功。

当前 Test.ugcproj 的 MatchSetting 为 NumberOfTeams=1、TeamPlayers=1，DebugSettings 的 TeamPlayers=1,0;。这些是静态配置事实；官方匹配文档没有说明它们直接禁止管理器创建额外客户端，不能将其定为本次根因。

## 验证依据

安装目录 ShadowTrackerExtra/Saved/Logs/ShadowTrackerExtra.log：20:18:15 的创建、存档 UID 注册及线程上下文警告；20:19:55 的创建参数。筛选后的长期证据保存于工程 Saved/Diagnostics/client-manager-2026-11-29.txt。未修改匹配设置、未操作引擎 UI、未验证修复。

## 官方参考

已读取 [客户端调试管理器](https://developer.gp.qq.com/oasiswikiweb/#/?path_hash=PYiW_NQp)：创建时填写 ClientId、TeamId，普通 Debug 可启动指定玩家数量的客户端，管理器可重启客户端并重新连接服务器。文档未列额外安装项或完整创建失败前置条件。

已读取 [匹配设置](https://developer.gp.qq.com/oasiswikiweb/#/?path_hash=lv9ijB7m)：队伍数量和小队人数用于大厅匹配，不能直接等同于战斗内实际分队。

## 注意事项

先确认实际 UI 现象（灰色、无反应或进程闪退）。不能将编辑器存档注册路径的线程警告归咎于项目 UGCLog，当前没有该关联证据。

## 变更记录

- 2026-11-29：首次记录现有配置和日志证据；原因及修复均待确认。
