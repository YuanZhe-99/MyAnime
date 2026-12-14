import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../app/flavor.dart';

/// Platform and build-flavor capability gate for Phase 2 downloads and local media organization.
class DownloadCapability {
  /// Test-only override enabling deterministic unit/widget tests across flavors.
  @visibleForTesting
  static bool? debugSupportedOverride;

  /// Purpose: Report whether the download engine and local media organizer are enabled on this build and platform.
  /// Inputs: None.
  /// Returns: `true` only on Windows, macOS, and Android `full` builds; `false` on `store` builds, web, and iOS.
  /// Side effects: None.
  /// Notes: Store builds and iOS never expose download routes, UI, or native download binaries.
  static bool get isSupported {
    if (debugSupportedOverride != null) return debugSupportedOverride!;
    if (!AppFlavor.isFull || kIsWeb) return false;
    return Platform.isWindows || Platform.isMacOS || Platform.isAndroid;
  }

  /// Purpose: Report whether the active runtime can spawn a local `aria2c` executable.
  /// Inputs: None.
  /// Returns: `true` on Windows, macOS, and Android `full` builds.
  /// Side effects: None.
  /// Notes: iOS and web cannot spawn local subprocesses.
  static bool get supportsLocalAria2Process => isSupported;

  /// Purpose: Report whether this platform uses Android SAF (`ACTION_OPEN_DOCUMENT_TREE`) for user-picked folders.
  /// Inputs: None.
  /// Returns: `true` on Android full builds.
  /// Side effects: None.
  /// Notes: None.
  static bool get usesAndroidSaf => isSupported && Platform.isAndroid;

  /// Purpose: Report whether this platform requires macOS security-scoped folder bookmarks.
  /// Inputs: None.
  /// Returns: `true` on macOS full builds.
  /// Side effects: None.
  /// Notes: None.
  static bool get usesMacOsBookmarks => isSupported && Platform.isMacOS;
}
