import 'package:material_ui/material_ui.dart';

import '../models/library_transfer_task.dart';

/// Collapsible card showing active, completed, failed, and canceled library-to-library transfers.
class LibraryTransferTray extends StatelessWidget {
  final List<LibraryTransferTask> transfers;
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final ValueChanged<String> onCancel;
  final ValueChanged<String> onRetry;
  final ValueChanged<String> onDismiss;
  final VoidCallback onClearFinished;

  /// Purpose: Display background library copy/move progress and failure controls (shared by `MediaLibraryPage` and `DownloadTasksPage`).
  /// Inputs: Ordered `transfers`, `expanded` state, toggle callback, and per-task cancel/retry/dismiss plus clear-finished callbacks.
  /// Returns: `LibraryTransferTray` widget (renders empty box when `transfers` is empty).
  /// Side effects: Invokes caller callbacks on button taps.
  /// Notes: Preserves stable `ValueKey`s (`libraryTransferTray`, `libraryTransferTrayHeader`, `clearFinishedTransfersButton`) for widget tests.
  const LibraryTransferTray({
    super.key,
    required this.transfers,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onCancel,
    required this.onRetry,
    required this.onDismiss,
    required this.onClearFinished,
  });

  static String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  /// Purpose: Translate canonical persisted transfer error strings for the active UI locale while preserving appended diagnostic lines.
  /// Inputs: Raw `error` message and `zh` locale flag.
  /// Returns: Localized user-facing error text.
  /// Side effects: None.
  /// Notes: Unknown or platform-specific error strings are returned verbatim.
  static String localizeError(String error, {required bool zh}) {
    if (!zh) return error;
    final parts = error.split('\n');
    final head = parts.first.trim();
    final tail = parts.length > 1 ? parts.sublist(1).join('\n').trim() : '';
    final String localizedHead;
    if (head == interruptedLibraryTransferError) {
      localizedHead = '传输在完成前已中断，文件已保留在本地媒体库，请点击重试。';
    } else if (head == offlineLibraryTransferError) {
      localizedHead = '目标媒体库当前离线，已保存在本地媒体库；恢复连接后请点击重试。';
    } else if (head == 'Source or target library is unavailable') {
      localizedHead = '源媒体库或目标媒体库当前不可用';
    } else {
      return error;
    }
    return tail.isEmpty ? localizedHead : '$localizedHead（$tail）';
  }

  @override
  Widget build(BuildContext context) {
    if (transfers.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final zh = Localizations.localeOf(context).languageCode == 'zh';
    String tr(String zhText, String enText) => zh ? zhText : enText;

    final active = transfers.where((t) => t.isActive).toList();
    final running = transfers
        .where((t) => t.status == LibraryTransferStatus.transferring)
        .firstOrNull;
    final failedCount = transfers
        .where((t) => t.status == LibraryTransferStatus.failed)
        .length;
    final doneCount = transfers
        .where((t) => t.status == LibraryTransferStatus.completed)
        .length;
    final hasFinished = transfers.any((t) => t.isTerminal);

    final overallProgress = running?.progress;
    final headerTitle = active.isNotEmpty
        ? tr(
            '后台传输进行中（${active.length} 项）',
            'Background transfers (${active.length} active)',
          )
        : failedCount > 0
        ? tr(
            '传输任务结束（$doneCount 成功，$failedCount 失败）',
            'Transfers finished ($doneCount done, $failedCount failed)',
          )
        : tr(
            '媒体库传输已完成（$doneCount 项）',
            'Library transfers finished ($doneCount)',
          );
    final headerSubtitle = running != null
        ? [
            '${running.displayLabel} → ${running.targetLibraryName}',
            if (running.progress != null)
              '${(running.progress! * 100).round()}%',
            if (running.speedBytesPerSec > 0)
              '${_formatBytes(running.speedBytesPerSec)}/s',
          ].join(' · ')
        : (active.isNotEmpty
              ? tr('等待开始…', 'Queued…')
              : tr('点击展开查看详情', 'Tap to view details'));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      child: Card(
        key: const ValueKey('libraryTransferTray'),
        margin: EdgeInsets.zero,
        elevation: 0,
        color: active.isNotEmpty
            ? scheme.primaryContainer.withValues(alpha: 0.42)
            : failedCount > 0
            ? scheme.errorContainer.withValues(alpha: 0.4)
            : scheme.secondaryContainer.withValues(alpha: 0.45),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: (active.isNotEmpty ? scheme.primary : scheme.outlineVariant)
                .withValues(alpha: 0.45),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              key: const ValueKey('libraryTransferTrayHeader'),
              onTap: onToggleExpanded,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: Row(
                  children: [
                    if (active.isNotEmpty)
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          value: overallProgress,
                          strokeWidth: 2.3,
                        ),
                      )
                    else
                      Icon(
                        failedCount > 0
                            ? Icons.error_outline
                            : Icons.check_circle_outline,
                        size: 20,
                        color: failedCount > 0 ? scheme.error : scheme.primary,
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            headerTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            headerSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (active.isEmpty && hasFinished)
                      TextButton(
                        key: const ValueKey('clearFinishedTransfersButton'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: onClearFinished,
                        child: Text(tr('清除', 'Clear')),
                      ),
                    Icon(
                      expanded ? Icons.expand_less : Icons.expand_more,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
            if (!expanded && active.isNotEmpty)
              LinearProgressIndicator(value: overallProgress, minHeight: 3),
            if (expanded) ...[
              const Divider(height: 1),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                  itemCount: transfers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, idx) =>
                      _buildItemRow(transfers[idx], theme, scheme, zh, tr),
                ),
              ),
              if (active.isNotEmpty && hasFinished)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 8, 6),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: onClearFinished,
                      child: Text(tr('清除已完成', 'Clear finished')),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildItemRow(
    LibraryTransferTask task,
    ThemeData theme,
    ColorScheme scheme,
    bool zh,
    String Function(String, String) tr,
  ) {
    final routeText =
        '${task.sourceLibraryName} → ${task.targetLibraryName}'
        '${task.deleteSourceAfterCopy ? tr('（移动）', ' (Move)') : ''}';
    final statusDetail = switch (task.status) {
      LibraryTransferStatus.queued => tr('排队等待中…', 'Queued…'),
      LibraryTransferStatus.transferring => [
        if (task.totalBytes > 0)
          '${_formatBytes(task.transferredBytes)} / ${_formatBytes(task.totalBytes)}'
        else if (task.transferredBytes > 0)
          _formatBytes(task.transferredBytes),
        if (task.progress != null) '${(task.progress! * 100).round()}%',
        if (task.speedBytesPerSec > 0)
          '${_formatBytes(task.speedBytesPerSec)}/s',
      ].join(' · '),
      LibraryTransferStatus.completed => tr('已完成', 'Completed'),
      LibraryTransferStatus.failed =>
        task.error?.isNotEmpty == true
            ? '${tr('失败', 'Failed')}: ${localizeError(task.error!, zh: zh)}'
            : tr('传输失败', 'Transfer failed'),
      LibraryTransferStatus.canceled => tr('已取消', 'Canceled'),
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                task.displayLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                routeText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (task.isActive) ...[
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: task.progress,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                ),
              ],
              const SizedBox(height: 2),
              Text(
                statusDetail,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: task.status == LibraryTransferStatus.failed
                      ? scheme.error
                      : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (task.isActive)
          IconButton(
            tooltip: tr('取消', 'Cancel'),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => onCancel(task.id),
          )
        else ...[
          if (task.status == LibraryTransferStatus.failed ||
              task.status == LibraryTransferStatus.canceled)
            IconButton(
              key: ValueKey('transferRetry-${task.id}'),
              tooltip: tr('重试', 'Retry'),
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.refresh, size: 18),
              onPressed: () => onRetry(task.id),
            ),
          IconButton(
            tooltip: tr('移除', 'Dismiss'),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => onDismiss(task.id),
          ),
        ],
      ],
    );
  }
}
