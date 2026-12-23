# 每日提醒通知

`lib/shared/services/reminder_service.dart` 负责调度每日「今日播出／已播待看」本地通知，移动端使用操作系统级定时通知，桌面端使用应用内周期检查。提醒开关与时间（`reminderEnabled`、`reminderHour`、`reminderMinute`、`lastReminderDate`）保存在设备本地 `storage_config.json` 中（见 [`../data-formats.md`](../data-formats.md)）。

## 移动端（Android 与 iOS）

- **未来 7 天按内容滚动调度**：调用 `flutter_local_notifications` 的 `zonedSchedule`（采用 `AndroidScheduleMode.inexactAllowWhileIdle`，无需申请高风险的 `SCHEDULE_EXACT_ALARM` 权限），为**未来 7 天**逐日注册单次（one-shot）通知。
- **零空白打扰**：每天的通知文案均根据当前片库数据预先算出（今日播出集数＋已播待看集数）；当天无任何可看内容的日期直接跳过，绝不发送空洞的通用提醒。
- **IANA 标准时区解析**：通过 `flutter_timezone` 读取系统 **IANA 时区标识**定位时区数据库（绝不使用 `DateTime.now().timeZoneName`，因其返回的 `JST`、`CST` 等简写在 `timezone` 库中无法可靠查找）。
- **重排触发时机**：在应用启动、回到前台、修改提醒设置及片库保存（`ReminderService.notifyDataChanged()` 防抖后）自动刷新未来 7 天计划。Android 在 `AndroidManifest.xml` 中注册了 `ScheduledNotificationReceiver` 与 `ScheduledNotificationBootReceiver` 以跨重启保留提醒。

## 桌面端（Windows 与 macOS）

- **进程内 60 秒周期检查**：仅在桌面端启动每 60 秒运行一次的 `local_notifier` 轮询定时器（移动端不启动该定时器，杜绝双重通知），在窗口打开或驻留系统托盘期间持续生效。
- **当日防重**：当本地系统时间达到设定提醒时刻且 `storage_config.json` 中的 `lastReminderDate` 尚未记录今天（同时存在今日播出或待看剧集）时推送通知并记录当日日期。

## 时区语义说明

剧集播出日期与是否已播出始终按**日本标准时间（JST）**计算（[`anime-tracking.md`](anime-tracking.md)），而提醒触发时刻则按设备所在的**本地系统时区**比对。提醒设置变更后调用 `ReminderService.startPeriodicCheck()` 即可重新调度。
