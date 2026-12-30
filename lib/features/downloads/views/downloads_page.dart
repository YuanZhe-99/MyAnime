import 'package:material_ui/material_ui.dart';

import '../../anime/models/anime.dart';
import 'download_tasks_page.dart';
import 'media_library_page.dart';

/// Compatibility entry forwarding to the dedicated `DownloadTasksPage` (`initialTab == 0`)
/// or `MediaLibraryPage` (`initialTab == 1` Library, `initialTab == 2` Organize) sub-pages.
class DownloadsPage extends StatelessWidget {
  final int initialTab;
  final List<Anime>? animesOverride;

  /// Purpose: Delegate legacy callers to the split Downloads Queue or Media Library sub-pages.
  /// Inputs: `initialTab` (`0` Tasks, `1` Library, `2` Organize) and optional test `animesOverride`.
  /// Returns: `DownloadTasksPage` or `MediaLibraryPage`.
  /// Side effects: None.
  /// Notes: Both target sub-pages live under Management and expose an AppBar shortcut to `DownloadSettingsPage`.
  const DownloadsPage({super.key, this.initialTab = 0, this.animesOverride});

  @override
  Widget build(BuildContext context) {
    if (initialTab <= 0) {
      return DownloadTasksPage(animesOverride: animesOverride);
    }
    return MediaLibraryPage(
      initialTab: (initialTab - 1).clamp(0, 1),
      animesOverride: animesOverride,
    );
  }
}
