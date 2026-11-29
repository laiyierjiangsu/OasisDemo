# WidgetLayout 资源不能直接用 CreateWidget 实例化

状态：项目约束（未复测）
适用版本：本项目；编辑器具体版本未记录
记录日期：2026-11-29
最后验证日期：未记录
关键词：UI、界面、控件、WidgetLayout、UserWidgetLayout、UGCWidgetUtility.CreateWidget、SetWidgetLayout、CustomUserWidgetLayoutList、UserWidget

## 问题现象

已有项目规则禁止使用 `UGCWidgetUtility.CreateWidget` 实例化 `UserWidgetLayout` / WidgetLayout 资源。原始触发步骤、报错和日志未在本次任务中提供，不能据此声称已复现某一种崩溃或异常。

## 根因

原始故障根因待确认。当前能确认的是项目对 WidgetLayout 与普通 UserWidget 采用不同的创建/显示方式；本条不推断引擎内部原因。

## 解决方式

- WidgetLayout 资源按项目约定走 `SetWidgetLayout` + `CustomUserWidgetLayoutList`。
- 需要独立显示时，使用普通 UserWidget 资源。
- 实施前查清具体资源类型；方法签名、调用对象和调用时机需按实际需求读取官方文档并核对项目代码。

## 验证依据

依据：工程根目录 `AGENTS.md` 的“修改范围”明确规定上述用法。本次仅将既有项目约束沉淀为记录，未修改 Lua、未启动引擎、未重现原始问题，也未找到原始运行日志。

因此状态为“项目约束（未复测）”，不标为已验证。后续复测时补充实际版本、资源路径、步骤及 `Saved/` 下的日志证据。

## 官方参考

待核对入口（仅通过现有官方目录定位，本文未以其正文作为结论依据）：

- [UserWidgetLayout](https://developer.gp.qq.com/oasisapiweb/#/?path_hash=V8PBrkGZ)
- [UGCWidgetUtility](https://developer.gp.qq.com/oasisapiweb/#/?path_hash=hIqAVgex)

## 注意事项

不要把本条扩大解释为普通 UserWidget 一律不能使用 CreateWidget。其他项目或版本的适用性尚未验证。本工程调试输出还需遵循 [屏幕调试记录](screen-debug-output.md)。

## 变更记录

- 2026-11-29：从已有 `AGENTS.md` 规则整理；保留原始故障与运行验证信息缺失的说明。
