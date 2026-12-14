import 'package:flutter/services.dart';

/// Selected macOS directory along with its persisted security-scoped bookmark.
typedef MacOsDirectoryBookmark = ({String path, String bookmark});

/// Restored macOS bookmark result after relaunch.
typedef MacOsBookmarkRestoreResult = ({
  String path,
  bool granted,
  String? refreshedBookmark,
});

/// MethodChannel bridge for macOS sandbox security-scoped bookmarks and Finder reveal.
class MacOsDownloadsBridge {
  static const _channel = MethodChannel('com.yuanzhe.my_anime/downloads_macos');

  /// Purpose: Open `NSOpenPanel` and capture a persisted security-scoped bookmark for the selected directory.
  /// Inputs: None.
  /// Returns: `{path, bookmark}` or null if canceled.
  /// Side effects: Starts accessing the chosen folder's security-scoped resource.
  /// Notes: Requires `com.apple.security.files.user-selected.read-write` and `bookmarks.app-scope` entitlements.
  static Future<MacOsDirectoryBookmark?> pickDirectoryWithBookmark() async {
    final res = await _channel.invokeMapMethod<String, dynamic>(
      'pickDirectoryWithBookmark',
    );
    if (res == null) return null;
    final path = res['path'] as String?;
    final bookmark = res['bookmark'] as String?;
    if (path == null || path.isEmpty || bookmark == null || bookmark.isEmpty) {
      return null;
    }
    return (path: path, bookmark: bookmark);
  }

  /// Purpose: Resolve a saved macOS security-scoped bookmark on startup and resume sandbox access.
  /// Inputs: Base64-encoded `bookmark`.
  /// Returns: Restored path, grant flag and optional refreshed bookmark if macOS marked it stale.
  /// Side effects: Calls `startAccessingSecurityScopedResource` in `AppDelegate`.
  /// Notes: Returns null if the folder was moved/deleted or permission was revoked.
  static Future<MacOsBookmarkRestoreResult?> restoreBookmark(
    String bookmark,
  ) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'restoreBookmark',
        {'bookmark': bookmark},
      );
      if (res == null) return null;
      final path = res['path'] as String?;
      if (path == null || path.isEmpty) return null;
      return (
        path: path,
        granted: res['granted'] == true,
        refreshedBookmark: res['refreshedBookmark'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  /// Purpose: Highlight a local file or folder in macOS Finder.
  /// Inputs: Absolute file `path`.
  /// Returns: Completion.
  /// Side effects: Activates Finder selecting `path`.
  /// Notes: None.
  static Future<void> revealInFinder(String path) async {
    try {
      await _channel.invokeMethod<void>('revealInFinder', {'path': path});
    } catch (_) {}
  }

  /// Purpose: Mount an SMB share via macOS NetFS and return its mounted `/Volumes/...` path.
  /// Inputs: `host`, `port`, `share`, optional `username` and session-only `password`.
  /// Returns: Mounted filesystem directory path, or null on failure.
  /// Side effects: Mounts the SMB share through macOS NetFS.
  /// Notes: Credentials are never persisted in Swift.
  static Future<String?> mountSmbShare({
    required String host,
    int port = 445,
    required String share,
    String? username,
    String? password,
  }) async {
    return _channel.invokeMethod<String>('mountSmbShare', {
      'host': host,
      'port': port,
      'share': share,
      if (username != null && username.isNotEmpty) 'username': username,
      if (password != null && password.isNotEmpty) 'password': password,
    });
  }
}
