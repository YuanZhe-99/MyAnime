import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Visual dual-row (`Get` / `Real`) episode alignment ruler with slider,
/// fine-tune steppers, direct horizontal drag and previous-season suggestions.
class EpisodeOffsetAligner extends StatefulWidget {
  final int startEpisode;
  final int? endEpisode;
  final int offset;
  final int? season;
  final Set<int> rawEpisodes;
  final bool hasSeasonRelative;
  final int matchedReleases;
  final int totalReleases;
  final int? suggestedPrevOffset;
  final int? suggestedDetectedOffset;
  final int? minRawEpisode;
  final bool dirty;
  final bool busy;
  final bool showSaveActions;
  final String Function(String zh, String en) tr;
  final ValueChanged<int> onOffsetChanged;
  final VoidCallback onEditExact;
  final VoidCallback? onDiscard;
  final VoidCallback? onSave;

  /// Purpose: Create the visual Get/Real episode alignment control.
  /// Inputs: Episode bounds, live offset, discovered raw numbers, match stats and callbacks.
  /// Returns: Alignment widget.
  /// Side effects: None.
  /// Notes: Moving the slider right shifts the `Real` row right (negative offset).
  const EpisodeOffsetAligner({
    super.key,
    required this.startEpisode,
    required this.endEpisode,
    required this.offset,
    required this.season,
    required this.rawEpisodes,
    required this.hasSeasonRelative,
    required this.matchedReleases,
    required this.totalReleases,
    required this.suggestedPrevOffset,
    required this.suggestedDetectedOffset,
    required this.minRawEpisode,
    required this.tr,
    required this.onOffsetChanged,
    required this.onEditExact,
    this.dirty = false,
    this.busy = false,
    this.showSaveActions = false,
    this.onDiscard,
    this.onSave,
  });

  /// Purpose: Create mutable drag-tracking state for the alignment ruler.
  /// Inputs: None.
  /// Returns: Aligner state.
  /// Side effects: None.
  /// Notes: Flutter lifecycle override.
  @override
  State<EpisodeOffsetAligner> createState() => _EpisodeOffsetAlignerState();
}

class _EpisodeOffsetAlignerState extends State<EpisodeOffsetAligner> {
  double _dragAccum = 0;

  /// Purpose: Build the dual-row Get/Real alignment ruler, slider and suggestion chips.
  /// Inputs: Build context.
  /// Returns: Styled alignment widget.
  /// Side effects: Invokes offset change, discard and save callbacks.
  /// Notes: Supports both slider scrubbing and direct horizontal dragging on the ruler.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tr = widget.tr;
    final shift = -widget.offset;
    final maxRaw = widget.rawEpisodes.isEmpty
        ? 0
        : widget.rawEpisodes.reduce(math.max);
    final suggestedMax = [
      24,
      maxRaw + 2,
      shift + 6,
      if (widget.suggestedPrevOffset != null) -widget.suggestedPrevOffset! + 6,
    ].reduce(math.max);
    // Keep slider granularity comfortable even for 1000-episode long runners.
    var sliderMin = math.min(0, shift);
    var sliderMax = suggestedMax;
    if (sliderMax - sliderMin > 120) {
      sliderMin = math.max(0, shift - 40);
      if (shift < 0) sliderMin = shift - 20;
      sliderMax = shift + 40;
    }

    final mappingText = widget.offset == 0
        ? tr(
            '1:1 直接对应（Get ${widget.startEpisode} → Real ${widget.startEpisode}）',
            'Direct 1:1 (Get ${widget.startEpisode} → Real ${widget.startEpisode})',
          )
        : widget.offset < 0
        ? tr(
            '资源第 ${widget.startEpisode - widget.offset} 集 → 本季第 ${widget.startEpisode} 集',
            'Source #${widget.startEpisode - widget.offset} → Ep ${widget.startEpisode}',
          )
        : tr(
            '资源第 1 集 → 本季第 ${1 + widget.offset} 集',
            'Source #1 → Ep ${1 + widget.offset}',
          );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.linear_scale, size: 17, color: scheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tr('集数对齐', 'Episode alignment'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (widget.totalReleases > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: widget.matchedReleases > 0
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    tr(
                      '已匹配 ${widget.matchedReleases}/${widget.totalReleases}',
                      '${widget.matchedReleases}/${widget.totalReleases} matched',
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: widget.matchedReleases > 0
                          ? scheme.onPrimaryContainer
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            mappingText,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          // Interactive Get / Real alignment ruler
          GestureDetector(
            key: const ValueKey('episodeAlignmentRuler'),
            onHorizontalDragStart: (_) => _dragAccum = 0,
            onHorizontalDragUpdate: widget.busy
                ? null
                : (details) {
                    _dragAccum += details.delta.dx;
                    const stepPx = 28.0;
                    if (_dragAccum.abs() >= stepPx) {
                      final steps = (_dragAccum / stepPx).truncate();
                      _dragAccum -= steps * stepPx;
                      // Dragging right shifts Real right (decreases offset).
                      widget.onOffsetChanged(widget.offset - steps);
                    }
                  },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, box) {
                  const labelWidth = 40.0;
                  final slots = ((box.maxWidth - labelWidth) / 36)
                      .floor()
                      .clamp(6, 12);
                  final sourceAnchor = widget.startEpisode - widget.offset;
                  final windowStart = sourceAnchor <= 1
                      ? 1
                      : sourceAnchor <= slots - 2
                      ? 1
                      : sourceAnchor - 2;
                  final cols = [
                    for (var i = 0; i < slots; i++) windowStart + i,
                  ];

                  return Column(
                    children: [
                      // Get row (source episode numbers)
                      Row(
                        children: [
                          SizedBox(
                            width: labelWidth,
                            child: Text(
                              'Get',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          for (final getEp in cols)
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '$getEp',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color:
                                              widget.rawEpisodes.contains(getEp)
                                              ? scheme.onSurface
                                              : scheme.onSurfaceVariant,
                                          fontWeight:
                                              widget.rawEpisodes.contains(getEp)
                                              ? FontWeight.w700
                                              : FontWeight.w400,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Container(
                                    width: 4,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: widget.rawEpisodes.contains(getEp)
                                          ? scheme.primary
                                          : Colors.transparent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      // Anchor arrow indicator row
                      Row(
                        children: [
                          const SizedBox(width: labelWidth),
                          for (final getEp in cols)
                            Expanded(
                              child: SizedBox(
                                height: 14,
                                child:
                                    getEp + widget.offset == widget.startEpisode
                                    ? Icon(
                                        Icons.arrow_downward,
                                        size: 12,
                                        color: scheme.primary,
                                      )
                                    : null,
                              ),
                            ),
                        ],
                      ),
                      // Real row (mapped local episode numbers)
                      Row(
                        children: [
                          SizedBox(
                            width: labelWidth,
                            child: Text(
                              'Real',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          for (final getEp in cols)
                            Expanded(
                              child: _realCell(
                                theme,
                                getEp: getEp,
                                realEp: getEp + widget.offset,
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Slider + fine-tune stepper buttons
          Row(
            children: [
              IconButton(
                key: const ValueKey('offsetStepLeft'),
                icon: const Icon(Icons.remove_circle_outline, size: 20),
                tooltip: tr('向左移一集', 'Shift left by 1'),
                visualDensity: VisualDensity.compact,
                onPressed: widget.busy
                    ? null
                    : () => widget.onOffsetChanged(widget.offset + 1),
              ),
              Expanded(
                child: Slider(
                  key: const ValueKey('episodeOffsetSlider'),
                  value: shift.clamp(sliderMin, sliderMax).toDouble(),
                  min: sliderMin.toDouble(),
                  max: sliderMax.toDouble(),
                  divisions: math.max(1, sliderMax - sliderMin),
                  label:
                      'Get ${widget.startEpisode + shift} → Real ${widget.startEpisode}',
                  onChanged: widget.busy
                      ? null
                      : (v) => widget.onOffsetChanged(-v.round()),
                ),
              ),
              IconButton(
                key: const ValueKey('offsetStepRight'),
                icon: const Icon(Icons.add_circle_outline, size: 20),
                tooltip: tr('向右移一集', 'Shift right by 1'),
                visualDensity: VisualDensity.compact,
                onPressed: widget.busy
                    ? null
                    : () => widget.onOffsetChanged(widget.offset - 1),
              ),
            ],
          ),
          // Quick preset and exact-entry chips
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ActionChip(
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                avatar: const Icon(Icons.edit_outlined, size: 14),
                label: Text(
                  tr('偏移 ${widget.offset}', 'Offset ${widget.offset}'),
                ),
                onPressed: widget.busy ? null : widget.onEditExact,
              ),
              if (widget.offset != 0)
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: Text(tr('1:1 直接对应 (0)', 'Direct 1:1 (0)')),
                  onPressed: widget.busy
                      ? null
                      : () => widget.onOffsetChanged(0),
                ),
              if (widget.suggestedPrevOffset != null &&
                  widget.suggestedPrevOffset != widget.offset)
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  avatar: const Icon(Icons.auto_awesome, size: 14),
                  label: Text(
                    tr(
                      '续接上一季：从第 ${widget.startEpisode - widget.suggestedPrevOffset!} 集开始 (${widget.suggestedPrevOffset})',
                      'Continue prev: start #${widget.startEpisode - widget.suggestedPrevOffset!} (${widget.suggestedPrevOffset})',
                    ),
                  ),
                  onPressed: widget.busy
                      ? null
                      : () =>
                            widget.onOffsetChanged(widget.suggestedPrevOffset!),
                ),
              if (widget.suggestedDetectedOffset != null &&
                  widget.suggestedDetectedOffset != widget.offset &&
                  widget.suggestedDetectedOffset !=
                      widget.suggestedPrevOffset &&
                  widget.minRawEpisode != null)
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: Text(
                    tr(
                      '从第 ${widget.minRawEpisode} 集开始 (${widget.suggestedDetectedOffset})',
                      'Start at #${widget.minRawEpisode} (${widget.suggestedDetectedOffset})',
                    ),
                  ),
                  onPressed: widget.busy
                      ? null
                      : () => widget.onOffsetChanged(
                          widget.suggestedDetectedOffset!,
                        ),
                ),
            ],
          ),
          if (widget.hasSeasonRelative) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tr(
                      '含 S${(widget.season ?? 1).toString().padLeft(2, '0')}E… 等带季号资源，将自动按本季集数匹配',
                      'Releases tagged S${(widget.season ?? 1).toString().padLeft(2, '0')}E… keep season-relative numbering',
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (widget.showSaveActions && widget.dirty) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (widget.onDiscard != null)
                  TextButton(
                    onPressed: widget.busy ? null : widget.onDiscard,
                    child: Text(tr('撤销', 'Discard')),
                  ),
                const SizedBox(width: 8),
                if (widget.onSave != null)
                  FilledButton(
                    onPressed: widget.busy ? null : widget.onSave,
                    child: Text(tr('保存对齐', 'Save alignment')),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Purpose: Build one cell in the `Real` row of the alignment ruler.
  /// Inputs: Theme, source episode number and resulting local episode number.
  /// Returns: Dash for out-of-range cells or styled numeral pill for mapped episodes.
  /// Side effects: None.
  /// Notes: Highlights the starting episode and cells with discovered releases.
  Widget _realCell(ThemeData theme, {required int getEp, required int realEp}) {
    final scheme = theme.colorScheme;
    final inRange =
        realEp >= widget.startEpisode &&
        (widget.endEpisode == null || realEp <= widget.endEpisode!);
    if (!inRange) {
      return Center(
        child: Text(
          '-',
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant.withValues(alpha: 0.45),
          ),
        ),
      );
    }
    final isAnchor = realEp == widget.startEpisode;
    final hasHit = widget.rawEpisodes.contains(getEp);
    final bg = isAnchor
        ? scheme.primary
        : hasHit
        ? scheme.primaryContainer
        : scheme.surfaceContainerHigh;
    final fg = isAnchor
        ? scheme.onPrimary
        : hasHit
        ? scheme.onPrimaryContainer
        : scheme.onSurface;
    return Center(
      child: Container(
        constraints: const BoxConstraints(minWidth: 26),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          '$realEp',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium?.copyWith(
            color: fg,
            fontWeight: isAnchor || hasHit ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
