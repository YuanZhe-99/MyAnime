import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/anime/services/series_service.dart';
import '../features/anime/views/anime_detail_page.dart';
import '../features/anime/views/anime_edit_page.dart';
import '../features/anime/views/anime_match_page.dart';
import '../features/anime/views/home_page.dart';
import '../features/anime/views/management_page.dart';
import '../features/anime/views/metadata_updates_page.dart';
import '../features/anime/views/statistics_page.dart';
import '../features/downloads/services/download_capability.dart';
import '../features/downloads/views/download_tasks_page.dart';
import '../features/downloads/views/media_library_page.dart';
import '../features/kana/views/kana_page.dart';
import '../features/recommendations/views/recommendation_trash_page.dart';
import '../features/recommendations/views/recommendations_page.dart';
import '../features/settings/views/settings_page.dart';
import '../shared/providers/app_settings.dart';
import '../shared/widgets/duplicate_check_page.dart';
import '../shared/widgets/shell_scaffold.dart';
import 'flavor.dart';

/// Purpose: Keep `/kana` unreachable while the Kana tab is hidden.
/// Inputs: `context` — must sit below the app's `ProviderScope`; `state`.
/// Returns: `String?` — `null` to allow the route, or `'/home'`.
/// Side effects: None; reads `appSettingsProvider` without listening.
/// Notes: The tab is off by default. Settings load asynchronously, but the
/// initial location is `/home`, so no real visit is bounced before they do.
String? kanaRouteRedirect(BuildContext context, GoRouterState state) {
  final settings = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(appSettingsProvider);
  return settings.kanaTabEnabled ? null : '/home';
}

final appRouter = GoRouter(
  initialLocation: '/home',
  routes: [
    ShellRoute(
      builder: (context, state, child) => ShellScaffold(child: child),
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomePage()),
        GoRoute(
          path: '/manage',
          builder: (context, state) => const ManagementPage(),
        ),
        GoRoute(
          path: '/stats',
          builder: (context, state) => const StatisticsPage(),
        ),
        GoRoute(
          path: '/kana',
          redirect: kanaRouteRedirect,
          builder: (context, state) => const KanaPage(),
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsPage(),
        ),
      ],
    ),
    GoRoute(
      path: '/anime/detail/:id',
      // Keyed by id, so a detail page reached from another detail page
      // never reuses the previous record's State.
      builder: (context, state) => AnimeDetailPage(
        key: ValueKey(state.pathParameters['id']!),
        animeId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/anime/edit',
      // `extra` may carry a NextSeasonPrefill from the series card's "Add next
      // season" action. Full builds open the unified search/edit workflow on Step 1.
      builder: (context, state) {
        final prefill = state.extra is NextSeasonPrefill
            ? state.extra! as NextSeasonPrefill
            : null;
        return AppFlavor.isFull
            ? AnimeMatchPage(prefill: prefill)
            : AnimeEditPage(prefill: prefill);
      },
    ),
    GoRoute(
      path: '/anime/edit/:id',
      // `extra: true` asks the page to start the online search on load — how
      // the update-review screen hands off a record it could not match on its own.
      builder: (context, state) {
        final id = state.pathParameters['id'];
        final auto = state.extra == true;
        return AppFlavor.isFull
            ? AnimeMatchPage(animeId: id, autoSearch: auto)
            : AnimeEditPage(animeId: id, autoSearch: auto);
      },
    ),
    GoRoute(
      path: '/metadata-updates',
      // `extra` carries the ids the user was looking at, which is what
      // "update this page" means on the review screen.
      builder: (context, state) => MetadataUpdatesPage(
        currentPageAnimeIds: state.extra is List<String>
            ? state.extra! as List<String>
            : const [],
      ),
    ),
    GoRoute(
      path: '/recommendations',
      builder: (context, state) => const RecommendationsPage(),
    ),
    GoRoute(
      path: '/recommendations/trash',
      // `?anime=<id>` opens that record's own related-list bin (1.6.2);
      // without it, the global bin behind "What to watch next".
      builder: (context, state) =>
          RecommendationTrashPage(animeId: state.uri.queryParameters['anime']),
    ),
    GoRoute(
      path: '/duplicate-check',
      builder: (context, state) => const DuplicateCheckPage(),
    ),
    GoRoute(
      path: '/downloads',
      redirect: (context, state) =>
          DownloadCapability.isSupported ? null : '/home',
      builder: (context, state) => const DownloadTasksPage(),
    ),
    GoRoute(
      path: '/media-library',
      redirect: (context, state) =>
          DownloadCapability.isSupported ? null : '/home',
      builder: (context, state) {
        final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
        return MediaLibraryPage(initialTab: tab);
      },
    ),
  ],
);
