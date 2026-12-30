import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme.dart';
import '../../features/anime/models/anime.dart';
import '../../l10n/app_localizations.dart';
import '../utils/jst_time.dart';
import '../utils/status_colors.dart';
import 'file_open_service.dart';
import 'image_service.dart';

class RankingShareEntry {
  final Anime anime;
  final int rank;
  final double score;

  /// Purpose: Create a ranking share entry instance.
  /// Inputs: `anime`, `rank`, `score`.
  /// Returns: A new `RankingShareEntry` instance.
  /// Side effects: None.
  /// Notes: None.
  const RankingShareEntry({
    required this.anime,
    required this.rank,
    required this.score,
  });
}

class ShareService {
  static const double _cardWidth = 480;
  static const double _rankingCardWidth = 560;
  static const double _padding = 24;
  static const double _gap = 16;
  static const double _coverWidth = 130;
  static const double _coverHeight = 180;
  static const double _rankingCoverWidth = 44;
  static const double _rankingCoverHeight = 62;
  static const double _rankingRowHeight = 86;
  static const double _rankingRankSize = 36;
  static const double _rankingScoreWidth = 68;
  static const double _qrSize = 100;
  static const double _headerHeight = 6;
  static const double _pixelRatio = 3.0;
  static const double _logoSize = 18.0;
  static const double _maxImageDimension = 16000;

  // Share images are always drawn as a light card, whatever the app theme or
  // wallpaper colors, so the same anime looks the same on every device. The
  // palette is the light Material 3 scheme generated from the app seed.
  static final ColorScheme _palette = ColorScheme.fromSeed(
    seedColor: AppTheme.seedColor,
  );
  static final _accentColor = _palette.primary;
  static final _onAccentColor = _palette.onPrimary;
  static final _bgColor = _palette.surface;
  static final _textColor = _palette.onSurface;
  static final _subtitleColor = _palette.onSurfaceVariant;
  static final _borderColor = _palette.outlineVariant;
  static final _trackColor = _palette.surfaceContainerHighest;
  static final _rowTintColor = _palette.surfaceContainerLow;
  static final _placeholderColor = _palette.primaryContainer;
  static final _completedColor = StatusColors.completed(_palette);
  static final _droppedColor = StatusColors.dropped(_palette);

  /// Purpose: Share anime through the relevant platform flow.
  /// Inputs: `context`, `anime`.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: None.
  static Future<void> shareAnime(BuildContext context, Anime anime) async {
    final l10n = AppLocalizations.of(context)!;

    // Ask share type: image or data file
    final shareType = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.shareTypeTitle),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'image'),
            child: ListTile(
              leading: const Icon(Icons.image),
              title: Text(l10n.shareAsImage),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'data'),
            child: ListTile(
              leading: const Icon(Icons.file_present),
              title: Text(l10n.shareAsData),
            ),
          ),
        ],
      ),
    );
    if (shareType == null || !context.mounted) return;

    if (shareType == 'data') {
      await _shareAnimeData(context, anime, l10n);
    } else {
      await _shareAnimeImage(context, anime, l10n);
    }
  }

  /// Purpose: Share ranking image through the relevant platform flow.
  /// Inputs: `context`, `entries`, `title`, `subtitle`, `sortLabel`,
  /// `orderLabel`, `l10n`, `progress`.
  /// Returns: None.
  /// Side effects: Reads cover images, writes temp PNG(s), invokes share/preview
  /// UI, and reports progress when provided.
  /// Notes: Tall exports are split across multiple PNG pages and shared via
  /// [shareImageBytesMulti].
  static Future<void> shareRankingImage(
    BuildContext context, {
    required List<RankingShareEntry> entries,
    required String title,
    required String subtitle,
    required String sortLabel,
    required String orderLabel,
    required AppLocalizations l10n,
    ValueNotifier<double>? progress,
  }) async {
    if (entries.isEmpty) return;

    try {
      final pages = await _generateRankingShareImage(
        entries: entries,
        title: title,
        subtitle: subtitle,
        sortLabel: sortLabel,
        orderLabel: orderLabel,
        l10n: l10n,
        progress: progress,
      );
      if (!context.mounted) return;
      await shareImageBytesMulti(
        context,
        pages,
        l10n,
        fileNameBase: 'myanime_ranking',
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
      }
    }
  }

  /// Purpose: Provide the internal share anime data helper for this file.
  /// Inputs: `context`, `anime`, `l10n`.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  static Future<void> _shareAnimeData(
    BuildContext context,
    Anime anime,
    AppLocalizations l10n,
  ) async {
    try {
      final filePath = await FileOpenService.exportAnimeItem(anime);
      if (filePath == null) throw Exception('Export failed');
      if (!context.mounted) return;

      if (Platform.isAndroid) {
        const channel = MethodChannel('com.yuanzhe.my_anime/share');
        await channel.invokeMethod('shareFile', {
          'path': filePath,
          'mimeType': 'application/json',
        });
      } else if (Platform.isIOS) {
        await Share.shareXFiles([XFile(filePath)]);
      } else {
        // Desktop: save as dialog
        final result = await FilePicker.platform.saveFile(
          dialogTitle: l10n.shareSaveAs,
          fileName: p.basename(filePath),
          type: FileType.any,
        );
        if (result != null) {
          await File(filePath).copy(result);
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.shareSaved)));
          }
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
      }
    }
  }

  /// Purpose: Provide the internal share anime image helper for this file.
  /// Inputs: `context`, `anime`, `l10n`.
  /// Returns: None.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  static Future<void> _shareAnimeImage(
    BuildContext context,
    Anime anime,
    AppLocalizations l10n,
  ) async {
    // Show URL options dialog if any URL is available
    final hasInfoUrl = anime.infoUrl != null && anime.infoUrl!.isNotEmpty;
    final hasWatchUrl = anime.watchUrl != null && anime.watchUrl!.isNotEmpty;
    bool includeInfoUrl = false;
    bool includeWatchUrl = false;

    if (hasInfoUrl || hasWatchUrl) {
      final result = await _showUrlOptionsDialog(
        context,
        l10n,
        hasInfoUrl,
        hasWatchUrl,
      );
      if (result == null) return; // cancelled
      includeInfoUrl = result.includeInfoUrl;
      includeWatchUrl = result.includeWatchUrl;
    }

    try {
      final imageBytes = await _generateShareImage(
        anime,
        l10n,
        includeInfoUrl: includeInfoUrl,
        includeWatchUrl: includeWatchUrl,
      );
      if (!context.mounted) return;
      await _shareImageBytes(
        context,
        imageBytes,
        l10n,
        fileName: 'myanime_share.png',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
      }
    }
  }

  /// Purpose: Share already-generated image bytes via the platform share flow.
  /// Inputs: `context`, `imageBytes`, `l10n`, `fileName`.
  /// Returns: None.
  /// Side effects: Writes a temp file and invokes platform share / desktop preview.
  /// Notes: Public entrypoint for callers that generate image bytes separately
  /// (e.g. with a progress dialog between generation and sharing).
  static Future<void> shareImageBytes(
    BuildContext context,
    Uint8List imageBytes,
    AppLocalizations l10n, {
    required String fileName,
  }) async {
    await _shareImageBytes(context, imageBytes, l10n, fileName: fileName);
  }

  /// Purpose: Share one or more generated image pages via the platform flow.
  /// Inputs: `context`, `pages`, `l10n`, `fileNameBase`.
  /// Returns: None.
  /// Side effects: Writes a temp PNG per page and invokes platform share /
  /// desktop preview. Multi-page shares use platform multi-file sharing.
  /// Notes: Public entrypoint for callers that generate a list of image pages
  /// (e.g. split tall statistics/ranking exports). When `pages` has one entry
  /// the single-file share flow is reused.
  static Future<void> shareImageBytesMulti(
    BuildContext context,
    List<Uint8List> pages,
    AppLocalizations l10n, {
    required String fileNameBase,
  }) async {
    if (pages.isEmpty) return;
    if (pages.length == 1) {
      await _shareImageBytes(
        context,
        pages.first,
        l10n,
        fileName: '$fileNameBase.png',
      );
      return;
    }
    await _shareImageBytesMulti(
      context,
      pages,
      l10n,
      fileNameBase: fileNameBase,
    );
  }

  /// Purpose: Generate the statistics share image bytes (no share UI).
  /// Inputs: `entries`, `title`, `subtitle`, `l10n`, `summary`, `progress`.
  /// Returns: `Future<List<Uint8List>>` of one or more PNG pages. A single page
  /// is returned when the image fits within the platform dimension cap; otherwise
  /// the anime rows are split across multiple pages.
  /// Side effects: Reads cover images from storage; reports progress via
  /// `progress` (0..1) when provided.
  /// Notes: Public entrypoint so callers can wrap generation in a progress
  /// dialog and then share the pages via [shareImageBytesMulti].
  static Future<List<Uint8List>> generateStatisticsShareBytes({
    required List<StatisticsShareEntry> entries,
    required String title,
    required String subtitle,
    required AppLocalizations l10n,
    StatisticsShareSummary? summary,
    ValueNotifier<double>? progress,
  }) async {
    if (entries.isEmpty) throw StateError('No entries to render');
    return _generateStatisticsShareImage(
      entries: entries,
      title: title,
      subtitle: subtitle,
      l10n: l10n,
      summary: summary,
      progress: progress,
    );
  }

  /// Purpose: Generate the ranking share image bytes (no share UI).
  /// Inputs: `entries`, `title`, `subtitle`, `sortLabel`, `orderLabel`, `l10n`,
  /// `progress`.
  /// Returns: `Future<List<Uint8List>>` of one or more PNG pages. A single page
  /// is returned when the image fits within the platform dimension cap; otherwise
  /// the ranked rows are split across multiple pages.
  /// Side effects: Reads cover images from storage; reports progress via
  /// `progress` (0..1) when provided.
  /// Notes: Public entrypoint so callers can wrap generation in a progress
  /// dialog and then share the pages via [shareImageBytesMulti].
  static Future<List<Uint8List>> generateRankingShareBytes({
    required List<RankingShareEntry> entries,
    required String title,
    required String subtitle,
    required String sortLabel,
    required String orderLabel,
    required AppLocalizations l10n,
    ValueNotifier<double>? progress,
  }) async {
    if (entries.isEmpty) throw StateError('No entries to render');
    return _generateRankingShareImage(
      entries: entries,
      title: title,
      subtitle: subtitle,
      sortLabel: sortLabel,
      orderLabel: orderLabel,
      l10n: l10n,
      progress: progress,
    );
  }

  /// Purpose: Share image bytes through the relevant platform flow.
  /// Inputs: `context`, `imageBytes`, `l10n`, `fileName`.
  /// Returns: None.
  /// Side effects: Writes a temp file and invokes platform share / desktop preview.
  /// Notes: Internal helper used within this file only; public callers should
  /// use [shareImageBytes].
  static Future<void> _shareImageBytes(
    BuildContext context,
    Uint8List imageBytes,
    AppLocalizations l10n, {
    required String fileName,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final file = File(p.join(tempDir.path, fileName));
    await file.writeAsBytes(imageBytes);

    if (!context.mounted) return;

    if (Platform.isAndroid) {
      const channel = MethodChannel('com.yuanzhe.my_anime/share');
      await channel.invokeMethod('shareFile', {
        'path': file.path,
        'mimeType': 'image/png',
      });
    } else if (Platform.isIOS) {
      await Share.shareXFiles([XFile(file.path)]);
    } else {
      await _showDesktopPreview(
        context,
        imageBytes,
        file.path,
        l10n,
        fileName: fileName,
      );
    }
  }

  /// Purpose: Share multiple image pages through the relevant platform flow.
  /// Inputs: `context`, `pages`, `l10n`, `fileNameBase`.
  /// Returns: None.
  /// Side effects: Writes a temp PNG per page and invokes platform multi-file
  /// share / desktop multi-page preview.
  /// Notes: Internal helper used within this file only. Android uses the
  /// `shareFiles` (plural) MethodChannel; iOS uses `Share.shareXFiles` with a
  /// list; desktop shows a scrollable multi-page preview with a save-all action.
  static Future<void> _shareImageBytesMulti(
    BuildContext context,
    List<Uint8List> pages,
    AppLocalizations l10n, {
    required String fileNameBase,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final files = <File>[];
    for (var i = 0; i < pages.length; i++) {
      final name = '$fileNameBase${pages.length > 1 ? '_${i + 1}' : ''}.png';
      final file = File(p.join(tempDir.path, name));
      await file.writeAsBytes(pages[i]);
      files.add(file);
    }

    if (!context.mounted) return;

    if (Platform.isAndroid) {
      const channel = MethodChannel('com.yuanzhe.my_anime/share');
      await channel.invokeMethod('shareFiles', {
        'paths': files.map((f) => f.path).toList(),
        'mimeType': 'image/png',
      });
    } else if (Platform.isIOS) {
      await Share.shareXFiles(files.map((f) => XFile(f.path)).toList());
    } else {
      await _showDesktopPreviewMulti(
        context,
        pages,
        files.map((f) => f.path).toList(),
        l10n,
        fileNameBase: fileNameBase,
      );
    }
  }

  static Future<({bool includeInfoUrl, bool includeWatchUrl})?>
  _showUrlOptionsDialog(
    BuildContext context,
    AppLocalizations l10n,
    bool hasInfoUrl,
    bool hasWatchUrl,
  ) async {
    bool infoUrl = false;
    bool watchUrl = false;
    return showDialog<({bool includeInfoUrl, bool includeWatchUrl})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.shareUrlOptions),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasInfoUrl)
                CheckboxListTile(
                  value: infoUrl,
                  onChanged: (v) => setDialogState(() => infoUrl = v ?? false),
                  title: Text(l10n.animeInfoUrl),
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              if (hasWatchUrl)
                CheckboxListTile(
                  value: watchUrl,
                  onChanged: (v) => setDialogState(() => watchUrl = v ?? false),
                  title: Text(l10n.animeWatchUrl),
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(
                ctx,
              ).pop((includeInfoUrl: infoUrl, includeWatchUrl: watchUrl)),
              child: Text(l10n.animeShare),
            ),
          ],
        ),
      ),
    );
  }

  /// Purpose: Provide the internal generate share image helper for this file.
  /// Inputs: `anime`, `l10n`, `includeInfoUrl`, `includeWatchUrl`.
  /// Returns: `Future<Uint8List>`.
  /// Side effects: May read or mutate application state, storage, or service resources.
  /// Notes: Internal helper used within this file only.
  /// Disposes its codecs, logo and cover images, picture and image; covers decode at no more than the card width.
  static Future<Uint8List> _generateShareImage(
    Anime anime,
    AppLocalizations l10n, {
    bool includeInfoUrl = false,
    bool includeWatchUrl = false,
  }) async {
    // Load app logo
    ui.Image? logoImage;
    try {
      final logoData = await rootBundle.load('assets/icon/app_icon.png');
      final logoCodec = await ui.instantiateImageCodec(
        logoData.buffer.asUint8List(),
      );
      final logoFrame = await logoCodec.getNextFrame();
      logoCodec.dispose();
      logoImage = logoFrame.image;
    } catch (_) {
      // Proceed without logo
    }

    // Load cover image
    ui.Image? coverImage;
    if (anime.coverImage != null) {
      try {
        final file = await ImageService.resolve(anime.coverImage!);
        if (file.existsSync()) {
          final bytes = await file.readAsBytes();
          final codec = await ui.instantiateImageCodec(
            bytes,
            targetWidth: (_cardWidth * _pixelRatio).toInt(),
            allowUpscaling: false,
          );
          final frame = await codec.getNextFrame();
          codec.dispose();
          coverImage = frame.image;
        }
      } catch (_) {
        // Proceed without cover if decoding fails
      }
    }

    try {
      final contentWidth = _cardWidth - _padding * 2;
      final hasCover = coverImage != null;
      // Build list of URLs to show on the card
      final shareUrls = <({String url, String label})>[];
      if (includeInfoUrl &&
          anime.infoUrl != null &&
          anime.infoUrl!.isNotEmpty) {
        shareUrls.add((url: anime.infoUrl!, label: anime.infoUrl!));
      }
      if (includeWatchUrl &&
          anime.watchUrl != null &&
          anime.watchUrl!.isNotEmpty) {
        shareUrls.add((url: anime.watchUrl!, label: anime.watchUrl!));
      }
      final hasQr = shareUrls.isNotEmpty;
      final hasNotes = anime.notes != null && anime.notes!.isNotEmpty;

      // Info text width (beside cover or full width)
      final infoWidth = hasCover
          ? contentWidth - _coverWidth - _gap
          : contentWidth;

      // ── Layout calculation ──
      double y = _padding + _headerHeight + _gap;
      final topY = y;

      // Title
      final titlePainter = _layoutText(
        anime.displayTitle,
        TextStyle(color: _textColor, fontSize: 20, fontWeight: FontWeight.bold),
        infoWidth,
      );
      final titleY = y;
      y += titlePainter.height;

      // Japanese title (show only when both titles exist and differ)
      TextPainter? titleJaPainter;
      double titleJaY = y;
      final showJa =
          anime.titleJa != null &&
          anime.titleJa!.isNotEmpty &&
          anime.title != null &&
          anime.title!.isNotEmpty &&
          anime.titleJa != anime.title;
      if (showJa) {
        y += 4;
        titleJaY = y;
        titleJaPainter = _layoutText(
          anime.titleJa!,
          TextStyle(color: _subtitleColor, fontSize: 14),
          infoWidth,
        );
        y += titleJaPainter.height;
      }

      // Info lines
      y += 12;
      final infoLines = <String>[];

      // Season + Type
      infoLines.add(
        '${anime.season} · ${_typeLabel(anime.effectiveType, l10n)}',
      );

      // Schedule
      if (anime.airDayOfWeek != null) {
        final day = _dayName(anime.airDayOfWeek!, l10n);
        final time = anime.airTime ?? '';
        infoLines.add(time.isNotEmpty ? '$day $time JST' : '$day JST');
      }

      // First air date
      if (anime.firstAirDate != null) {
        final d = anime.firstAirDate!;
        infoLines.add(
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
        );
      }

      final infoPainters = <TextPainter>[];
      final infoYs = <double>[];
      for (final line in infoLines) {
        infoYs.add(y);
        final tp = _layoutText(
          line,
          TextStyle(color: _textColor, fontSize: 14),
          infoWidth,
        );
        infoPainters.add(tp);
        y += tp.height + 4;
      }

      // Progress: aired episodes based on JST today
      y += 4;
      final totalEps = anime.totalEpisodes ?? 0;
      final airedCount = _countAiredEpisodes(anime);
      final progressY = y;
      final progressText = anime.endEpisode != null
          ? '$airedCount / $totalEps ${l10n.animeEpisodes}'
          : '$airedCount ${l10n.animeEpisodes}';
      final progressPainter = _layoutText(
        progressText,
        TextStyle(color: _textColor, fontSize: 14),
        infoWidth,
      );
      y += progressPainter.height + 8;

      // Progress bar
      final progressBarY = y;
      y += 6;

      // Top section height (max of cover and info column)
      final infoHeight = y - topY;
      final topSectionHeight = hasCover
          ? max<double>(infoHeight, _coverHeight)
          : infoHeight;
      y = topY + topSectionHeight;

      // Notes section
      TextPainter? notesPainter;
      TextPainter? notesEllipsisPainter;
      double notesY = y;
      double notesEllipsisY = y;
      bool notesTruncated = false;
      if (hasNotes) {
        y += _gap;
        notesY = y;
        var notesText = anime.notes!;
        if (notesText.length > 300) {
          notesText = notesText.substring(0, 297);
          notesTruncated = true;
        }
        notesPainter = _layoutText(
          notesText,
          TextStyle(color: _textColor, fontSize: 13),
          contentWidth,
          maxLines: 6,
        );
        // Check if TextPainter itself truncated (didExceedMaxLines)
        if (notesPainter.didExceedMaxLines) {
          notesTruncated = true;
        }
        y += notesPainter.height;
        if (notesTruncated) {
          y += 4;
          notesEllipsisY = y;
          notesEllipsisPainter = _layoutText(
            '...',
            TextStyle(
              color: _accentColor,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
            contentWidth,
          );
          y += notesEllipsisPainter.height;
        }
      }

      // QR + URL section(s)
      // For each URL: QR code on the left, URL text on the right
      final qrEntries = <({double y, String url, TextPainter painter})>[];
      if (hasQr) {
        for (final entry in shareUrls) {
          y += _gap;
          final entryY = y;
          final urlPainter = _layoutText(
            entry.label,
            TextStyle(color: _subtitleColor, fontSize: 11),
            contentWidth - _qrSize - _gap,
            maxLines: 3,
          );
          qrEntries.add((y: entryY, url: entry.url, painter: urlPainter));
          y += max<double>(_qrSize, urlPainter.height);
        }
      }

      // Watermark: [logo] [MyAnime!!!!!]
      y += _gap;
      final watermarkPainter = _layoutText(
        'MyAnime!!!!!',
        TextStyle(
          color: _accentColor,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
        contentWidth,
      );
      final watermarkY = y;
      // Row height = max(logo, text)
      final watermarkRowHeight = logoImage != null
          ? max<double>(_logoSize, watermarkPainter.height)
          : watermarkPainter.height;
      y += watermarkRowHeight;
      y += _padding;

      final cardHeight = y;

      // ── Drawing ──
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.scale(_pixelRatio, _pixelRatio);

      // Background
      canvas.drawRect(
        Rect.fromLTWH(0, 0, _cardWidth, cardHeight),
        Paint()..color = _bgColor,
      );

      // Border
      canvas.drawRect(
        Rect.fromLTWH(0, 0, _cardWidth, cardHeight),
        Paint()
          ..color = _borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );

      // Header accent bar
      canvas.drawRect(
        Rect.fromLTWH(0, 0, _cardWidth, _headerHeight),
        Paint()..color = _accentColor,
      );

      // Cover image with BoxFit.cover + rounded corners
      final infoX = hasCover ? _padding + _coverWidth + _gap : _padding;
      if (hasCover) {
        _drawCoverImage(
          canvas,
          coverImage,
          Rect.fromLTWH(_padding, topY, _coverWidth, _coverHeight),
          radius: 8,
        );
      }

      // Title
      titlePainter.paint(canvas, Offset(infoX, titleY));

      // Japanese title
      titleJaPainter?.paint(canvas, Offset(infoX, titleJaY));

      // Info lines
      for (int i = 0; i < infoPainters.length; i++) {
        infoPainters[i].paint(canvas, Offset(infoX, infoYs[i]));
      }

      // Progress text
      progressPainter.paint(canvas, Offset(infoX, progressY));

      // Progress bar
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(infoX, progressBarY, infoWidth, 6),
          const Radius.circular(3),
        ),
        Paint()..color = _trackColor,
      );
      if (totalEps > 0) {
        final fillWidth = infoWidth * airedCount / totalEps;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(infoX, progressBarY, fillWidth, 6),
            const Radius.circular(3),
          ),
          Paint()..color = _accentColor,
        );
      }

      // Notes
      notesPainter?.paint(canvas, Offset(_padding, notesY));

      // Notes truncation indicator
      if (notesEllipsisPainter != null) {
        notesEllipsisPainter.paint(
          canvas,
          Offset(
            _padding + (contentWidth - notesEllipsisPainter.width) / 2,
            notesEllipsisY,
          ),
        );
      }

      // QR code + URL entries
      for (final entry in qrEntries) {
        final qrPainter = QrPainter(data: entry.url, version: QrVersions.auto);
        canvas.save();
        canvas.translate(_padding, entry.y);
        qrPainter.paint(canvas, Size(_qrSize, _qrSize));
        canvas.restore();

        entry.painter.paint(
          canvas,
          Offset(
            _padding + _qrSize + _gap,
            entry.y + (_qrSize - entry.painter.height) / 2,
          ),
        );
      }

      // Watermark row (right-aligned): [logo] [gap] [MyAnime!!!!!]
      _drawWatermark(
        canvas,
        logoImage,
        watermarkPainter,
        watermarkY,
        watermarkRowHeight,
        _cardWidth,
      );

      // Encode to PNG
      final picture = recorder.endRecording();
      final ui.Image image;
      try {
        image = await picture.toImage(
          (_cardWidth * _pixelRatio).toInt(),
          (cardHeight * _pixelRatio).toInt(),
        );
      } finally {
        picture.dispose();
      }
      try {
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        return byteData!.buffer.asUint8List();
      } finally {
        image.dispose();
      }
    } finally {
      logoImage?.dispose();
      coverImage?.dispose();
    }
  }

  /// Purpose: Provide the internal layout text helper for this file.
  /// Inputs: `text`, `style`, `maxWidth`, `maxLines`.
  /// Returns: `TextPainter`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  static TextPainter _layoutText(
    String text,
    TextStyle style,
    double maxWidth, {
    int? maxLines,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
      ellipsis: maxLines != null ? '...' : null,
    );
    tp.layout(maxWidth: maxWidth);
    return tp;
  }

  /// Purpose: Provide the internal generate ranking share image helper for this file.
  /// Inputs: `entries`, `title`, `subtitle`, `sortLabel`, `orderLabel`, `l10n`,
  /// `progress`.
  /// Returns: `Future<List<Uint8List>>` of one or more PNG pages.
  /// Side effects: Reads cover images from storage and reports progress when provided.
  /// Notes: Internal helper used within this file only. When the single-page
  /// pixel height exceeds [_maxImageDimension], the ranked rows are split across
  /// multiple pages so each page stays within the platform texture limit. The
  /// header (title/subtitle/meta) repeats on every page; the watermark appears
  /// only on the final page.
  /// Disposes its logo and cover images when finished, and each page's picture and image.
  static Future<List<Uint8List>> _generateRankingShareImage({
    required List<RankingShareEntry> entries,
    required String title,
    required String subtitle,
    required String sortLabel,
    required String orderLabel,
    required AppLocalizations l10n,
    ValueNotifier<double>? progress,
  }) async {
    ui.Image? logoImage;
    try {
      final logoData = await rootBundle.load('assets/icon/app_icon.png');
      final logoCodec = await ui.instantiateImageCodec(
        logoData.buffer.asUint8List(),
      );
      final logoFrame = await logoCodec.getNextFrame();
      logoCodec.dispose();
      logoImage = logoFrame.image;
    } catch (_) {
      // Proceed without logo.
    }

    final coverImages = await _loadShareCoverImages(
      entries.map((e) => e.anime).toList(),
      progress,
    );

    try {
      final contentWidth = _rankingCardWidth - _padding * 2;
      double y = _padding + _headerHeight + _gap;

      final titlePainter = _layoutText(
        title,
        TextStyle(color: _textColor, fontSize: 24, fontWeight: FontWeight.bold),
        contentWidth,
      );
      final titleY = y;
      y += titlePainter.height + 6;

      final subtitlePainter = _layoutText(
        subtitle,
        TextStyle(color: _subtitleColor, fontSize: 14),
        contentWidth,
        maxLines: 2,
      );
      final subtitleY = y;
      y += subtitlePainter.height + 8;

      final metaPainter = _layoutText(
        '${l10n.statsRankingSortBy}: $sortLabel · $orderLabel · ${l10n.statsRankingCount(entries.length)}',
        TextStyle(color: _textColor, fontSize: 13),
        contentWidth,
        maxLines: 2,
      );
      final metaY = y;
      y += metaPainter.height + _gap;

      final preRowsY = y;

      final watermarkPainter = _layoutText(
        'MyAnime!!!!!',
        TextStyle(
          color: _accentColor,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
        contentWidth,
      );
      final watermarkRowHeight = logoImage != null
          ? max<double>(_logoSize, watermarkPainter.height)
          : watermarkPainter.height;
      final watermarkBlockHeight = _gap + watermarkRowHeight + _padding;

      final totalCardHeight =
          preRowsY + entries.length * _rankingRowHeight + watermarkBlockHeight;

      Future<Uint8List> renderPage(int start, int end, bool isLast) async {
        final rowsOnPage = end - start;
        final pageHeight =
            preRowsY +
            rowsOnPage * _rankingRowHeight +
            (isLast ? watermarkBlockHeight : _padding);
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.scale(_pixelRatio, _pixelRatio);

        canvas.drawRect(
          Rect.fromLTWH(0, 0, _rankingCardWidth, pageHeight),
          Paint()..color = _bgColor,
        );
        canvas.drawRect(
          Rect.fromLTWH(0, 0, _rankingCardWidth, pageHeight),
          Paint()
            ..color = _borderColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
        canvas.drawRect(
          Rect.fromLTWH(0, 0, _rankingCardWidth, _headerHeight),
          Paint()..color = _accentColor,
        );

        titlePainter.paint(canvas, Offset(_padding, titleY));
        subtitlePainter.paint(canvas, Offset(_padding, subtitleY));
        metaPainter.paint(canvas, Offset(_padding, metaY));

        for (var i = start; i < end; i++) {
          final rowY = preRowsY + (i - start) * _rankingRowHeight;
          _drawRankingRow(canvas, entries[i], rowY, coverImages, l10n);
        }

        if (isLast) {
          final watermarkY = preRowsY + rowsOnPage * _rankingRowHeight + _gap;
          _drawWatermark(
            canvas,
            logoImage,
            watermarkPainter,
            watermarkY,
            watermarkRowHeight,
            _rankingCardWidth,
          );
        }

        final picture = recorder.endRecording();
        final ui.Image image;
        try {
          image = await picture.toImage(
            (_rankingCardWidth * _pixelRatio).toInt(),
            (pageHeight * _pixelRatio).toInt(),
          );
        } finally {
          picture.dispose();
        }
        try {
          final byteData = await image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          return byteData!.buffer.asUint8List();
        } finally {
          image.dispose();
        }
      }

      final totalPixelHeight = totalCardHeight * _pixelRatio;
      if (totalPixelHeight <= _maxImageDimension) {
        return [await renderPage(0, entries.length, true)];
      }

      final maxCardHeight = _maxImageDimension / _pixelRatio;
      final availableForRows = maxCardHeight - preRowsY - watermarkBlockHeight;
      final rowsPerPage = max(
        1,
        (availableForRows / _rankingRowHeight).floor(),
      );

      final pages = <Uint8List>[];
      for (int start = 0; start < entries.length; start += rowsPerPage) {
        final end = min(start + rowsPerPage, entries.length);
        pages.add(await renderPage(start, end, end == entries.length));
      }
      return pages;
    } finally {
      logoImage?.dispose();
      for (final image in coverImages.values) {
        image.dispose();
      }
    }
  }

  /// Purpose: Provide the internal draw ranking row helper for this file.
  /// Inputs: `canvas`, `entry`, `rowY`, `coverImages`, `l10n`.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  static void _drawRankingRow(
    Canvas canvas,
    RankingShareEntry entry,
    double rowY,
    Map<String, ui.Image> coverImages,
    AppLocalizations l10n,
  ) {
    final contentWidth = _rankingCardWidth - _padding * 2;
    final rowRect = Rect.fromLTWH(
      _padding,
      rowY,
      contentWidth,
      _rankingRowHeight - 8,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rowRect, const Radius.circular(12)),
      Paint()..color = _rowTintColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rowRect, const Radius.circular(12)),
      Paint()
        ..color = _borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final rankX = _padding + 12;
    final rankY = rowY + (rowRect.height - _rankingRankSize) / 2;
    canvas.drawCircle(
      Offset(rankX + _rankingRankSize / 2, rankY + _rankingRankSize / 2),
      _rankingRankSize / 2,
      Paint()..color = _accentColor,
    );
    final rankPainter = _layoutText(
      '${entry.rank}',
      TextStyle(
        color: _onAccentColor,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
      _rankingRankSize,
    );
    rankPainter.paint(
      canvas,
      Offset(
        rankX + (_rankingRankSize - rankPainter.width) / 2,
        rankY + (_rankingRankSize - rankPainter.height) / 2,
      ),
    );

    final coverX = rankX + _rankingRankSize + 12;
    final coverY = rowY + (rowRect.height - _rankingCoverHeight) / 2;
    final coverRect = Rect.fromLTWH(
      coverX,
      coverY,
      _rankingCoverWidth,
      _rankingCoverHeight,
    );
    final cover = entry.anime.coverImage == null
        ? null
        : coverImages[entry.anime.coverImage!];
    if (cover != null) {
      _drawCoverImage(canvas, cover, coverRect, radius: 6);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(coverRect, const Radius.circular(6)),
        Paint()..color = _placeholderColor,
      );
      final placeholder = _layoutText(
        '#',
        TextStyle(
          color: _accentColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        _rankingCoverWidth,
      );
      placeholder.paint(
        canvas,
        Offset(
          coverX + (_rankingCoverWidth - placeholder.width) / 2,
          coverY + (_rankingCoverHeight - placeholder.height) / 2,
        ),
      );
    }

    final scorePainter = _layoutText(
      _formatScore(entry.score),
      TextStyle(color: _accentColor, fontSize: 22, fontWeight: FontWeight.bold),
      _rankingScoreWidth,
    );
    final scoreX = _rankingCardWidth - _padding - 12 - _rankingScoreWidth;
    scorePainter.paint(
      canvas,
      Offset(scoreX + _rankingScoreWidth - scorePainter.width, rowY + 18),
    );

    final textX = coverX + _rankingCoverWidth + 12;
    final textWidth = scoreX - textX - 12;
    final titlePainter = _layoutText(
      entry.anime.displayTitle,
      TextStyle(color: _textColor, fontSize: 16, fontWeight: FontWeight.bold),
      textWidth,
      maxLines: 1,
    );
    titlePainter.paint(canvas, Offset(textX, rowY + 14));

    final overall = entry.anime.rating?.effectiveOverall;
    final detail = [
      _typeLabel(entry.anime.effectiveType, l10n),
      if (overall != null)
        '${l10n.animeRatingOverall}: ${_formatScore(overall)}',
    ].join(' · ');
    final detailPainter = _layoutText(
      detail,
      TextStyle(color: _subtitleColor, fontSize: 12),
      textWidth,
      maxLines: 1,
    );
    detailPainter.paint(canvas, Offset(textX, rowY + 40));
  }

  /// Purpose: Provide the internal draw cover image helper for this file.
  /// Inputs: `canvas`, `image`, `dstRect`, `radius`.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  static void _drawCoverImage(
    Canvas canvas,
    ui.Image image,
    Rect dstRect, {
    required double radius,
  }) {
    final srcW = image.width.toDouble();
    final srcH = image.height.toDouble();
    final scale = max(dstRect.width / srcW, dstRect.height / srcH);
    final cropW = dstRect.width / scale;
    final cropH = dstRect.height / scale;
    final srcRect = Rect.fromLTWH(
      (srcW - cropW) / 2,
      (srcH - cropH) / 2,
      cropW,
      cropH,
    );
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(dstRect, Radius.circular(radius)));
    canvas.drawImageRect(image, srcRect, dstRect, Paint());
    canvas.restore();
  }

  /// Purpose: Provide the internal draw watermark helper for this file.
  /// Inputs: `canvas`, `logoImage`, `watermarkPainter`, `watermarkY`, `watermarkRowHeight`, `cardWidth`.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  static void _drawWatermark(
    Canvas canvas,
    ui.Image? logoImage,
    TextPainter watermarkPainter,
    double watermarkY,
    double watermarkRowHeight,
    double cardWidth,
  ) {
    const logoGap = 6.0;
    if (logoImage != null) {
      final logoAspect = logoImage.width / logoImage.height;
      final logoDrawW = _logoSize * logoAspect;
      final rowWidth = logoDrawW + logoGap + watermarkPainter.width;
      final rowX = cardWidth - _padding - rowWidth;
      final logoY = watermarkY + (watermarkRowHeight - _logoSize) / 2;
      final textY =
          watermarkY + (watermarkRowHeight - watermarkPainter.height) / 2;
      canvas.drawImageRect(
        logoImage,
        Rect.fromLTWH(
          0,
          0,
          logoImage.width.toDouble(),
          logoImage.height.toDouble(),
        ),
        Rect.fromLTWH(rowX, logoY, logoDrawW, _logoSize),
        Paint(),
      );
      watermarkPainter.paint(canvas, Offset(rowX + logoDrawW + logoGap, textY));
    } else {
      watermarkPainter.paint(
        canvas,
        Offset(cardWidth - _padding - watermarkPainter.width, watermarkY),
      );
    }
  }

  /// Purpose: Provide the internal format score helper for this file.
  /// Inputs: `score`.
  /// Returns: `String`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  static String _formatScore(double score) {
    if (score == score.roundToDouble()) return score.toInt().toString();
    return score.toStringAsFixed(1);
  }

  /// Purpose: Provide the internal type label helper for this file.
  /// Inputs: `type`, `l10n`.
  /// Returns: `String`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  static String _typeLabel(AnimeType type, AppLocalizations l10n) {
    switch (type) {
      case AnimeType.singleCour:
        return l10n.animeTypeSingleCour;
      case AnimeType.halfYear:
        return l10n.animeTypeHalfYear;
      case AnimeType.fullYear:
        return l10n.animeTypeFullYear;
      case AnimeType.longRunning:
        return l10n.animeTypeLongRunning;
      case AnimeType.allAtOnce:
        return l10n.animeTypeAllAtOnce;
    }
  }

  /// Purpose: Provide the internal day name helper for this file.
  /// Inputs: `dow`, `l10n`.
  /// Returns: `String`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  static String _dayName(int dow, AppLocalizations l10n) {
    final days = [
      '',
      l10n.dayMon,
      l10n.dayTue,
      l10n.dayWed,
      l10n.dayThu,
      l10n.dayFri,
      l10n.daySat,
      l10n.daySun,
    ];
    return days[dow.clamp(1, 7)];
  }

  /// Purpose: Count episodes that have aired as of today (JST).
  /// Inputs: `anime`.
  /// Returns: `int`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only. Count episodes that have aired as of today (JST).
  static int _countAiredEpisodes(Anime anime) {
    if (anime.endEpisode == null) return 0;
    if (anime.firstAirDate == null) return anime.totalEpisodes ?? 0;

    final today = JstTime.today();

    if (anime.effectiveType == AnimeType.allAtOnce) {
      final airDate = DateTime(
        anime.firstAirDate!.year,
        anime.firstAirDate!.month,
        anime.firstAirDate!.day,
      );
      return airDate.isAfter(today) ? 0 : (anime.totalEpisodes ?? 0);
    }

    int count = 0;
    for (int ep = anime.startEpisode; ep <= anime.endEpisode!; ep++) {
      final airDate = anime.getEpisodeCalendarDate(ep);
      if (airDate == null || !airDate.isAfter(today)) {
        count++;
      }
    }
    return count;
  }

  /// Purpose: Provide the internal show desktop preview helper for this file.
  /// Inputs: `context`, `imageBytes`, `tempPath`, `l10n`, `fileName`.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  static Future<void> _showDesktopPreview(
    BuildContext context,
    Uint8List imageBytes,
    String tempPath,
    AppLocalizations l10n, {
    required String fileName,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 700),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Image.memory(imageBytes, fit: BoxFit.contain),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.copy),
                      label: Text(l10n.shareCopy),
                      onPressed: () async {
                        await _copyImageToClipboard(tempPath);
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text(l10n.shareCopied)),
                          );
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      icon: const Icon(Icons.save_alt),
                      label: Text(l10n.shareSaveAs),
                      onPressed: () async {
                        final result = await FilePicker.platform.saveFile(
                          dialogTitle: l10n.shareSaveAs,
                          fileName: fileName,
                          type: FileType.image,
                        );
                        if (result != null) {
                          await File(result).writeAsBytes(imageBytes);
                          if (ctx.mounted) {
                            Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text(l10n.shareSaved)),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Purpose: Show a desktop preview dialog for multiple image pages with save-all.
  /// Inputs: `context`, `pages`, `tempPaths`, `l10n`, `fileNameBase`.
  /// Returns: None.
  /// Side effects: Shows a scrollable preview of all pages; on save-all prompts
  /// for a directory and writes one PNG per page as `name_1.png`, `name_2.png`, ...
  /// Notes: Internal helper used within this file only. The first page can be
  /// copied to the clipboard; save-all writes every page into the chosen folder.
  static Future<void> _showDesktopPreviewMulti(
    BuildContext context,
    List<Uint8List> pages,
    List<String> tempPaths,
    AppLocalizations l10n, {
    required String fileNameBase,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 760),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    Text(
                      l10n.sharePagesLabel(pages.length),
                      style: Theme.of(ctx).textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  itemCount: pages.length,
                  itemBuilder: (c, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Image.memory(pages[i], fit: BoxFit.contain),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.copy),
                      label: Text(l10n.shareCopy),
                      onPressed: () async {
                        await _copyImageToClipboard(tempPaths.first);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text(l10n.shareCopied)),
                          );
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      icon: const Icon(Icons.save_alt),
                      label: Text(l10n.shareSaveAll),
                      onPressed: () async {
                        final dir = await FilePicker.platform.getDirectoryPath(
                          dialogTitle: l10n.shareSaveAll,
                        );
                        if (dir == null) return;
                        for (var i = 0; i < pages.length; i++) {
                          final name =
                              '$fileNameBase${pages.length > 1 ? '_${i + 1}' : ''}.png';
                          await File(p.join(dir, name)).writeAsBytes(pages[i]);
                        }
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text(l10n.shareSaved)),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Purpose: Provide the internal copy image to clipboard helper for this file.
  /// Inputs: `imagePath`.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  /// A single quote in the path is doubled inside the PowerShell string.
  static Future<void> _copyImageToClipboard(String imagePath) async {
    if (Platform.isWindows) {
      await Process.run('powershell', [
        '-command',
        "Add-Type -AssemblyName System.Drawing; "
            "Add-Type -AssemblyName System.Windows.Forms; "
            "\$img = [System.Drawing.Image]::FromFile('${imagePath.replaceAll("'", "''")}'); "
            "[System.Windows.Forms.Clipboard]::SetImage(\$img); "
            "\$img.Dispose()",
      ]);
    } else if (Platform.isMacOS) {
      await Process.run('osascript', [
        '-e',
        "set the clipboard to (read (POSIX file \"$imagePath\") as \u00ABclass PNGf\u00BB)",
      ]);
    } else if (Platform.isLinux) {
      await Process.run('xclip', [
        '-selection',
        'clipboard',
        '-target',
        'image/png',
        '-i',
        imagePath,
      ]);
    }
  }

  // ── Statistics share ──

  /// Purpose: Share the current statistics view as an image or data file.
  /// Inputs: `context`, `entries`, `title`, `subtitle`, `summary`, `l10n`,
  /// `progress`.
  /// Returns: None.
  /// Side effects: Shows dialogs, generates images, shares files.
  /// Notes: When `summary` is non-null the image includes a horizontal bar
  /// chart at the top with tracked/completed/dropped counts. When `summary`
  /// is null the entries are rendered as a ranking list with scores.
  static Future<void> shareStatisticsImage(
    BuildContext context, {
    required List<StatisticsShareEntry> entries,
    required String title,
    required String subtitle,
    required AppLocalizations l10n,
    StatisticsShareSummary? summary,
    ValueNotifier<double>? progress,
  }) async {
    if (entries.isEmpty) return;

    try {
      final pages = await _generateStatisticsShareImage(
        entries: entries,
        title: title,
        subtitle: subtitle,
        l10n: l10n,
        summary: summary,
        progress: progress,
      );
      if (!context.mounted) return;
      await shareImageBytesMulti(
        context,
        pages,
        l10n,
        fileNameBase: summary != null ? 'myanime_stats' : 'myanime_ranking',
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
      }
    }
  }

  /// Purpose: Share the current statistics view as a .myanimeitem data file.
  /// Inputs: `context`, `animes`, `displayName`, `l10n`.
  /// Returns: None.
  /// Side effects: Writes a temporary .myanimeitem bundle and shares it.
  /// Notes: Exports the visible anime list as a multi-anime bundle.
  static Future<void> shareStatisticsData(
    BuildContext context, {
    required List<Anime> animes,
    required String displayName,
    required AppLocalizations l10n,
  }) async {
    if (animes.isEmpty) return;

    try {
      final filePath = await FileOpenService.exportAnimeBundle(
        animes,
        displayName: displayName,
      );
      if (filePath == null) throw Exception('Export failed');
      if (!context.mounted) return;

      if (Platform.isAndroid) {
        const channel = MethodChannel('com.yuanzhe.my_anime/share');
        await channel.invokeMethod('shareFile', {
          'path': filePath,
          'mimeType': 'application/json',
        });
      } else if (Platform.isIOS) {
        await Share.shareXFiles([XFile(filePath)]);
      } else {
        final fileBytes = await File(filePath).readAsBytes();
        if (!context.mounted) return;
        await _showDesktopPreview(
          context,
          fileBytes,
          filePath,
          l10n,
          fileName: '$displayName.myanimeitem',
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
      }
    }
  }

  /// Purpose: Share the current statistics view as a TXT file of anime names only.
  /// Inputs: `context`, `animes`, `displayName`, `l10n`.
  /// Returns: None.
  /// Side effects: Writes a temporary `.txt` file and shares it via the platform
  /// share flow; shows a snackbar on failure or when the list is empty.
  /// Notes: Names are sorted in dictionary order by `displayTitle`. Each name
  /// occupies one line. No personal viewing data is included.
  static Future<void> shareStatisticsTxt(
    BuildContext context, {
    required List<Anime> animes,
    required String displayName,
    required AppLocalizations l10n,
  }) async {
    if (animes.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.statsShareTxtEmpty)));
      }
      return;
    }

    final sorted = [...animes]
      ..sort((a, b) => a.displayTitle.compareTo(b.displayTitle));
    final buf = StringBuffer();
    for (final anime in sorted) {
      buf.writeln(anime.displayTitle);
    }

    try {
      final tempDir = await getTemporaryDirectory();
      final file = File(p.join(tempDir.path, '$displayName.txt'));
      await file.writeAsString(buf.toString());
      if (!context.mounted) return;

      if (Platform.isAndroid) {
        const channel = MethodChannel('com.yuanzhe.my_anime/share');
        await channel.invokeMethod('shareFile', {
          'path': file.path,
          'mimeType': 'text/plain',
        });
      } else if (Platform.isIOS) {
        await Share.shareXFiles([XFile(file.path)]);
      } else {
        final result = await FilePicker.platform.saveFile(
          dialogTitle: l10n.shareSaveAs,
          fileName: '$displayName.txt',
          type: FileType.any,
        );
        if (result != null) {
          await file.copy(result);
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.shareSaved)));
          }
        }
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
      }
    }
  }

  /// Purpose: Provide the internal generate statistics share image helper for this file.
  /// Inputs: `entries`, `title`, `subtitle`, `l10n`, `summary`, `progress`.
  /// Returns: `Future<List<Uint8List>>` of one or more PNG pages.
  /// Side effects: Reads cover images from storage; reports progress to
  /// `progress` (0..1) when provided.
  /// Notes: Internal helper used within this file only. When `summary` is
  /// provided, draws a horizontal bar chart at the top showing tracked,
  /// completed, and dropped counts, followed by anime rows grouped by status.
  /// When `summary` is null, draws a ranking list with scores (reuses the
  /// ranking row layout). When the single-page pixel height exceeds
  /// [_maxImageDimension], the anime rows are split across multiple pages. The
  /// summary bar chart only appears on the first page; the header
  /// (title/subtitle) repeats on every page; the watermark appears only on the
  /// final page.
  /// Disposes its logo and cover images when finished, and each page's picture and image.
  static Future<List<Uint8List>> _generateStatisticsShareImage({
    required List<StatisticsShareEntry> entries,
    required String title,
    required String subtitle,
    required AppLocalizations l10n,
    StatisticsShareSummary? summary,
    ValueNotifier<double>? progress,
  }) async {
    ui.Image? logoImage;
    try {
      final logoData = await rootBundle.load('assets/icon/app_icon.png');
      final logoCodec = await ui.instantiateImageCodec(
        logoData.buffer.asUint8List(),
      );
      final logoFrame = await logoCodec.getNextFrame();
      logoCodec.dispose();
      logoImage = logoFrame.image;
    } catch (_) {
      // Proceed without logo.
    }

    final coverImages = await _loadShareCoverImages(
      entries.map((e) => e.anime).toList(),
      progress,
    );

    try {
      final contentWidth = _rankingCardWidth - _padding * 2;
      double y = _padding + _headerHeight + _gap;

      final titlePainter = _layoutText(
        title,
        TextStyle(color: _textColor, fontSize: 24, fontWeight: FontWeight.bold),
        contentWidth,
      );
      final titleY = y;
      y += titlePainter.height + 6;

      final subtitlePainter = _layoutText(
        subtitle,
        TextStyle(color: _subtitleColor, fontSize: 14),
        contentWidth,
        maxLines: 2,
      );
      final subtitleY = y;
      y += subtitlePainter.height + _gap;

      // Optional summary bar chart section (first page only).
      final headerBottomY = y;
      double? chartY;
      double? chartHeight;
      const barLabelH = 20.0;
      const barH = 22.0;
      const barGap = 8.0;
      if (summary != null) {
        chartY = y;
        final barCount = 3; // tracked, completed, dropped
        chartHeight = barCount * (barH + barGap) + barLabelH * barCount;
        y += chartHeight + _gap;
      }

      final firstPagePreRowsY = y;
      final subsequentPreRowsY = headerBottomY;

      final watermarkPainter = _layoutText(
        'MyAnime!!!!!',
        TextStyle(
          color: _accentColor,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
        contentWidth,
      );
      final watermarkRowHeight = logoImage != null
          ? max<double>(_logoSize, watermarkPainter.height)
          : watermarkPainter.height;
      final watermarkBlockHeight = _gap + watermarkRowHeight + _padding;

      final totalCardHeight =
          firstPagePreRowsY +
          entries.length * _rankingRowHeight +
          watermarkBlockHeight;

      Future<Uint8List> renderPage(
        int start,
        int end,
        bool isFirst,
        bool isLast,
      ) async {
        final preRowsY = isFirst ? firstPagePreRowsY : subsequentPreRowsY;
        final rowsOnPage = end - start;
        final pageHeight =
            preRowsY +
            rowsOnPage * _rankingRowHeight +
            (isLast ? watermarkBlockHeight : _padding);
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.scale(_pixelRatio, _pixelRatio);

        canvas.drawRect(
          Rect.fromLTWH(0, 0, _rankingCardWidth, pageHeight),
          Paint()..color = _bgColor,
        );
        canvas.drawRect(
          Rect.fromLTWH(0, 0, _rankingCardWidth, pageHeight),
          Paint()
            ..color = _borderColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
        canvas.drawRect(
          Rect.fromLTWH(0, 0, _rankingCardWidth, _headerHeight),
          Paint()..color = _accentColor,
        );

        titlePainter.paint(canvas, Offset(_padding, titleY));
        subtitlePainter.paint(canvas, Offset(_padding, subtitleY));

        // Draw summary bar chart on the first page only.
        if (isFirst &&
            summary != null &&
            chartY != null &&
            chartHeight != null) {
          _drawSummaryBars(
            canvas,
            chartY,
            contentWidth,
            summary,
            l10n,
            barH: barH,
            barGap: barGap,
          );
        }

        // Draw anime rows for this page.
        for (var i = start; i < end; i++) {
          final rowY = preRowsY + (i - start) * _rankingRowHeight;
          _drawStatisticsRow(canvas, entries[i], rowY, coverImages, l10n);
        }

        if (isLast) {
          final watermarkY = preRowsY + rowsOnPage * _rankingRowHeight + _gap;
          _drawWatermark(
            canvas,
            logoImage,
            watermarkPainter,
            watermarkY,
            watermarkRowHeight,
            _rankingCardWidth,
          );
        }

        final picture = recorder.endRecording();
        final ui.Image image;
        try {
          image = await picture.toImage(
            (_rankingCardWidth * _pixelRatio).toInt(),
            (pageHeight * _pixelRatio).toInt(),
          );
        } finally {
          picture.dispose();
        }
        try {
          final byteData = await image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          return byteData!.buffer.asUint8List();
        } finally {
          image.dispose();
        }
      }

      final totalPixelHeight = totalCardHeight * _pixelRatio;
      if (totalPixelHeight <= _maxImageDimension) {
        return [await renderPage(0, entries.length, true, true)];
      }

      // Split: page 1 uses the chart-inclusive preRowsY; later pages use the
      // header-only preRowsY which is smaller and fits more rows.
      final maxCardHeight = _maxImageDimension / _pixelRatio;
      final firstPageRows = max(
        1,
        ((maxCardHeight - firstPagePreRowsY - watermarkBlockHeight) /
                _rankingRowHeight)
            .floor(),
      );
      final laterRows = max(
        1,
        ((maxCardHeight - subsequentPreRowsY - watermarkBlockHeight) /
                _rankingRowHeight)
            .floor(),
      );

      final pages = <Uint8List>[];
      int start = 0;
      int pageIdx = 0;
      while (start < entries.length) {
        final isFirst = pageIdx == 0;
        final capacity = isFirst ? firstPageRows : laterRows;
        final end = min(start + capacity, entries.length);
        final isLast = end == entries.length;
        pages.add(await renderPage(start, end, isFirst, isLast));
        start = end;
        pageIdx++;
      }
      return pages;
    } finally {
      logoImage?.dispose();
      for (final image in coverImages.values) {
        image.dispose();
      }
    }
  }

  /// Purpose: Provide the internal draw summary bars helper for this file.
  /// Inputs: `canvas`, `y`, `contentWidth`, `summary`, `l10n`, `barH`, `barGap`.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only. Draws three horizontal
  /// bars for tracked, completed, and dropped counts.
  static void _drawSummaryBars(
    Canvas canvas,
    double y,
    double contentWidth,
    StatisticsShareSummary summary,
    AppLocalizations l10n, {
    required double barH,
    required double barGap,
  }) {
    final bars = [
      (l10n.statsTracked, summary.tracked.toDouble(), _accentColor),
      (l10n.statsCompleted, summary.completed.toDouble(), _completedColor),
      (l10n.statsDropped, summary.dropped.toDouble(), _droppedColor),
    ];
    final maxVal = bars.map((b) => b.$2).fold<double>(0, max);
    double cy = y;
    for (final (label, value, color) in bars) {
      final labelPainter = _layoutText(
        '$label: ${value.toInt()}',
        TextStyle(color: _textColor, fontSize: 13),
        contentWidth,
      );
      labelPainter.paint(canvas, Offset(_padding, cy));
      cy += labelPainter.height + 2;

      // Track
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(_padding, cy, contentWidth, barH),
          const Radius.circular(4),
        ),
        Paint()..color = _trackColor,
      );
      // Fill
      final fillW = maxVal > 0 ? contentWidth * value / maxVal : 0.0;
      if (fillW > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(_padding, cy, fillW, barH),
            const Radius.circular(4),
          ),
          Paint()..color = color,
        );
      }
      cy += barH + barGap;
    }
  }

  /// Purpose: Load cover images for a list of anime into a map keyed by cover key.
  /// Inputs: `animes` (sources of `coverImage` filenames), `progress` (optional,
  /// reports 0..1 as covers are loaded; set to 1 when done).
  /// Returns: `Map<String, ui.Image>` of decoded cover images.
  /// Side effects: Reads files from storage; mutates `progress` if provided.
  /// Notes: Internal helper used within this file only. Deduplicates by cover key
  /// and skips missing/invalid covers silently.
  static Future<Map<String, ui.Image>> _loadShareCoverImages(
    List<Anime> animes,
    ValueNotifier<double>? progress,
  ) async {
    final coverImages = <String, ui.Image>{};
    final coversToLoad = <String>[];
    for (final anime in animes) {
      final cover = anime.coverImage;
      if (cover == null ||
          coverImages.containsKey(cover) ||
          coversToLoad.contains(cover)) {
        continue;
      }
      coversToLoad.add(cover);
    }
    if (coversToLoad.isEmpty) {
      progress?.value = 1;
      return coverImages;
    }
    for (var i = 0; i < coversToLoad.length; i++) {
      final cover = coversToLoad[i];
      try {
        final file = await ImageService.resolve(cover);
        if (!file.existsSync()) continue;
        final bytes = await file.readAsBytes();
        final codec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: (_cardWidth * _pixelRatio).toInt(),
          allowUpscaling: false,
        );
        final frame = await codec.getNextFrame();
        codec.dispose();
        coverImages[cover] = frame.image;
      } catch (_) {
        // Keep exporting even if one cover is missing or invalid.
      }
      progress?.value = (i + 1) / coversToLoad.length;
    }
    progress?.value = 1;
    return coverImages;
  }

  /// Purpose: Provide the internal draw statistics row helper for this file.
  /// Inputs: `canvas`, `entry`, `rowY`, `coverImages`, `l10n`.
  /// Returns: None.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only. Draws one anime row
  /// with rank circle, cover thumbnail, title, status/progress detail, and
  /// optional score.
  static void _drawStatisticsRow(
    Canvas canvas,
    StatisticsShareEntry entry,
    double rowY,
    Map<String, ui.Image> coverImages,
    AppLocalizations l10n,
  ) {
    final contentWidth = _rankingCardWidth - _padding * 2;
    final rowRect = Rect.fromLTWH(
      _padding,
      rowY,
      contentWidth,
      _rankingRowHeight - 8,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rowRect, const Radius.circular(12)),
      Paint()..color = _rowTintColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rowRect, const Radius.circular(12)),
      Paint()
        ..color = _borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final rankX = _padding + 12;
    final rankY = rowY + (rowRect.height - _rankingRankSize) / 2;
    canvas.drawCircle(
      Offset(rankX + _rankingRankSize / 2, rankY + _rankingRankSize / 2),
      _rankingRankSize / 2,
      Paint()..color = _accentColor,
    );
    final rankPainter = _layoutText(
      '${entry.rank}',
      TextStyle(
        color: _onAccentColor,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
      _rankingRankSize,
    );
    rankPainter.paint(
      canvas,
      Offset(
        rankX + (_rankingRankSize - rankPainter.width) / 2,
        rankY + (_rankingRankSize - rankPainter.height) / 2,
      ),
    );

    final coverX = rankX + _rankingRankSize + 12;
    final coverY = rowY + (rowRect.height - _rankingCoverHeight) / 2;
    final coverRect = Rect.fromLTWH(
      coverX,
      coverY,
      _rankingCoverWidth,
      _rankingCoverHeight,
    );
    final cover = entry.anime.coverImage == null
        ? null
        : coverImages[entry.anime.coverImage!];
    if (cover != null) {
      _drawCoverImage(canvas, cover, coverRect, radius: 6);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(coverRect, const Radius.circular(6)),
        Paint()..color = _placeholderColor,
      );
      final placeholder = _layoutText(
        '#',
        TextStyle(
          color: _accentColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        _rankingCoverWidth,
      );
      placeholder.paint(
        canvas,
        Offset(
          coverX + (_rankingCoverWidth - placeholder.width) / 2,
          coverY + (_rankingCoverHeight - placeholder.height) / 2,
        ),
      );
    }

    // Score (right side) — show when available.
    final scoreX = _rankingCardWidth - _padding - 12 - _rankingScoreWidth;
    if (entry.score != null) {
      final scorePainter = _layoutText(
        _formatScore(entry.score!),
        TextStyle(
          color: _accentColor,
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
        _rankingScoreWidth,
      );
      scorePainter.paint(
        canvas,
        Offset(scoreX + _rankingScoreWidth - scorePainter.width, rowY + 18),
      );
    }

    final textX = coverX + _rankingCoverWidth + 12;
    final textWidth = scoreX - textX - 12;
    final titlePainter = _layoutText(
      entry.anime.displayTitle,
      TextStyle(color: _textColor, fontSize: 16, fontWeight: FontWeight.bold),
      textWidth,
      maxLines: 1,
    );
    titlePainter.paint(canvas, Offset(textX, rowY + 14));

    final detail = [
      _typeLabel(entry.anime.effectiveType, l10n),
      if (entry.statusLabel != null) entry.statusLabel!,
      if (entry.progressLabel != null) entry.progressLabel!,
    ].join(' · ');
    final detailPainter = _layoutText(
      detail,
      TextStyle(color: _subtitleColor, fontSize: 12),
      textWidth,
      maxLines: 1,
    );
    detailPainter.paint(canvas, Offset(textX, rowY + 40));
  }
}

/// One anime entry in a statistics share image.
class StatisticsShareEntry {
  final Anime anime;
  final int rank;
  final double? score;
  final String? statusLabel;
  final String? progressLabel;

  /// Purpose: Create a statistics share entry instance.
  /// Inputs: `anime`, `rank`, `score`, `statusLabel`, `progressLabel`.
  /// Returns: A new `StatisticsShareEntry` instance.
  /// Side effects: None.
  /// Notes: None.
  const StatisticsShareEntry({
    required this.anime,
    required this.rank,
    this.score,
    this.statusLabel,
    this.progressLabel,
  });
}

/// Summary counts for a statistics share image bar chart.
class StatisticsShareSummary {
  final int tracked;
  final int completed;
  final int dropped;

  /// Purpose: Create a statistics share summary instance.
  /// Inputs: `tracked`, `completed`, `dropped`.
  /// Returns: A new `StatisticsShareSummary` instance.
  /// Side effects: None.
  /// Notes: None.
  const StatisticsShareSummary({
    required this.tracked,
    required this.completed,
    required this.dropped,
  });
}
