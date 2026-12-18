import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:media_kit_video/media_kit_video_controls/media_kit_video_controls.dart'
    as mkc;

import '../services/anime_media_service.dart';

/// Fullscreen switch for the video the controls sit on (1.6.5).
///
/// Kept separate from media_kit so the controls overlay can be driven in
/// widget tests without a decoder.
abstract interface class AnimeFullscreenHost {
  /// Purpose: Report whether the video currently fills the screen.
  /// Inputs: None.
  /// Returns: `bool`.
  /// Side effects: None.
  /// Notes: None.
  bool get isFullscreen;

  /// Purpose: Enter or leave fullscreen.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Pushes or pops the fullscreen route; on phones also hides
  /// the system bars and locks landscape.
  /// Notes: None.
  Future<void> toggle();

  /// Purpose: Leave fullscreen when in it.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Pops the fullscreen route.
  /// Notes: No-op when not fullscreen.
  Future<void> exit();
}

/// Selectable subtitle track — either embedded in the container (MKV/MP4 ASS/SRT/PGS)
/// or loaded from an external `.ass`/`.ssa`/`.srt`/`.vtt` file or URI.
class AnimeSubtitleTrack {
  /// Stable track identifier (`'no'` off, `'auto'` decoder default, embedded track ID, or external URI).
  final String id;

  /// Optional human-readable track title.
  final String? title;

  /// Optional ISO language tag reported by the container or file name.
  final String? language;

  /// Whether this track came from an external sidecar file/URI rather than the container.
  final bool isExternal;

  /// Purpose: Represent one selectable subtitle track independent of media_kit types.
  /// Inputs: `id`, optional `title`, `language` and `isExternal` flag.
  /// Returns: Immutable subtitle track descriptor.
  /// Side effects: None.
  /// Notes: Safe for widget tests using `FakeAnimePlayer`.
  const AnimeSubtitleTrack({
    required this.id,
    this.title,
    this.language,
    this.isExternal = false,
  });

  /// Sentinel disabling subtitle rendering.
  static const off = AnimeSubtitleTrack(id: 'no');

  /// Sentinel letting the decoder choose its default subtitle track.
  static const auto = AnimeSubtitleTrack(id: 'auto');

  /// Whether subtitles are explicitly turned off.
  bool get isOff => id == 'no';

  /// Whether the decoder chooses the subtitle automatically.
  bool get isAuto => id == 'auto';

  /// Purpose: Build a compact user-facing track label.
  /// Inputs: None.
  /// Returns: Display string combining title and language when available.
  /// Side effects: None.
  /// Notes: Falls back to track ID when both title and language are empty.
  String get displayLabel {
    final t = title?.trim() ?? '';
    final l = language?.trim() ?? '';
    if (t.isNotEmpty &&
        l.isNotEmpty &&
        !t.toLowerCase().contains(l.toLowerCase())) {
      return '$t ($l)';
    }
    if (t.isNotEmpty) return t;
    if (l.isNotEmpty) return l;
    return id;
  }

  @override
  bool operator ==(Object other) =>
      other is AnimeSubtitleTrack &&
      other.id == id &&
      other.isExternal == isExternal;

  @override
  int get hashCode => Object.hash(id, isExternal);
}

/// Builds the controls drawn over the video; `host` is null where no
/// fullscreen switch exists.
typedef AnimePlayerControlsBuilder = Widget Function(AnimeFullscreenHost? host);

/// Small platform boundary that also allows deterministic playback lifecycle tests.
abstract interface class AnimeNativePlayer {
  /// Purpose: Expose decoder failures without logging sensitive media addresses.
  /// Inputs: None.
  /// Returns: Error event stream.
  /// Side effects: None.
  /// Notes: Consumers use only the occurrence, never display the raw error.
  Stream<String> get errors;

  /// Purpose: Expose playback progress.
  /// Inputs: None.
  /// Returns: Position event stream.
  /// Side effects: None.
  /// Notes: Drives the startup timeout, the controls and, since 1.6.5, the
  /// synced resume point.
  Stream<Duration> get positions;

  /// Purpose: Expose the media duration once known.
  /// Inputs: None.
  /// Returns: Duration event stream.
  /// Side effects: None.
  /// Notes: Zero until the decoder has read the media header.
  Stream<Duration> get durations;

  /// Purpose: Expose play/pause state changes.
  /// Inputs: None.
  /// Returns: `Stream<bool>` — true while playing.
  /// Side effects: None.
  /// Notes: None.
  Stream<bool> get playing;

  /// Purpose: Expose playback-rate changes.
  /// Inputs: None.
  /// Returns: `Stream<double>`.
  /// Side effects: None.
  /// Notes: None.
  Stream<double> get rates;

  /// Purpose: Return the current position.
  /// Inputs: None.
  /// Returns: `Duration`.
  /// Side effects: None.
  /// Notes: None.
  Duration get position;

  /// Purpose: Return the current duration.
  /// Inputs: None.
  /// Returns: `Duration` — zero while unknown.
  /// Side effects: None.
  /// Notes: None.
  Duration get duration;

  /// Purpose: Return whether playback is running.
  /// Inputs: None.
  /// Returns: `bool`.
  /// Side effects: None.
  /// Notes: None.
  bool get isPlaying;

  /// Purpose: Return the current playback rate.
  /// Inputs: None.
  /// Returns: `double` — 1.0 is normal speed.
  /// Side effects: None.
  /// Notes: None.
  double get rate;

  /// Purpose: Jump to a position.
  /// Inputs: `position` — callers clamp it to the duration.
  /// Returns: Completion.
  /// Side effects: Seeks the decoder.
  /// Notes: None.
  Future<void> seek(Duration position);

  /// Purpose: Start or resume playback.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Playback.
  /// Notes: None.
  Future<void> play();

  /// Purpose: Pause playback.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Playback.
  /// Notes: None.
  Future<void> pause();

  /// Purpose: Toggle between playing and paused.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Playback.
  /// Notes: None.
  Future<void> playOrPause();

  /// Purpose: Change the playback speed.
  /// Inputs: `rate` — 1.0 is normal speed.
  /// Returns: Completion.
  /// Side effects: Playback.
  /// Notes: The app offers 0.25 to 3.0.
  Future<void> setRate(double rate);

  /// Purpose: Expose available embedded and external subtitle tracks as media loads.
  /// Inputs: None.
  /// Returns: Track-list event stream.
  /// Side effects: None.
  /// Notes: Excludes `no` and `auto` sentinels, which controls render explicitly.
  Stream<List<AnimeSubtitleTrack>> get subtitleTracks;

  /// Purpose: Expose active subtitle track changes.
  /// Inputs: None.
  /// Returns: Active track event stream.
  /// Side effects: None.
  /// Notes: Emits `AnimeSubtitleTrack.off` when disabled.
  Stream<AnimeSubtitleTrack> get activeSubtitleTrack;

  /// Purpose: Return the currently known selectable subtitle tracks.
  /// Inputs: None.
  /// Returns: Embedded and external subtitle tracks.
  /// Side effects: None.
  /// Notes: None.
  List<AnimeSubtitleTrack> get currentSubtitleTracks;

  /// Purpose: Return the currently active subtitle track.
  /// Inputs: None.
  /// Returns: Active `AnimeSubtitleTrack`.
  /// Side effects: None.
  /// Notes: None.
  AnimeSubtitleTrack get currentSubtitleTrack;

  /// Purpose: Select an embedded, external, auto or off subtitle track.
  /// Inputs: Target `AnimeSubtitleTrack`.
  /// Returns: Completion.
  /// Side effects: Updates decoder subtitle rendering.
  /// Notes: None.
  Future<void> setSubtitleTrack(AnimeSubtitleTrack track);

  /// Purpose: Load and activate an external subtitle file or URI (`.ass`, `.ssa`, `.srt`, `.vtt`).
  /// Inputs: Subtitle path/URI, optional display title and language tag.
  /// Returns: Completion.
  /// Side effects: Loads subtitle into decoder and appends it to session tracks.
  /// Notes: Session-only; never written to synced data.
  Future<void> loadExternalSubtitle(
    String uri, {
    String? title,
    String? language,
  });

  /// Purpose: Render the video with the app's own controls on top.
  /// Inputs: `controls` — builds the overlay for a fullscreen host.
  /// Returns: Video widget.
  /// Side effects: None.
  /// Notes: The same builder is used again inside the fullscreen route.
  Widget buildVideo(AnimePlayerControlsBuilder controls);

  /// Purpose: Report whether `open(source, start: ...)` honors an initial start offset natively inside the decoder before decoding frame 0.
  /// Inputs: None.
  /// Returns: `true` when `open` applies `start` natively (e.g. `libmpv` `start=` option), `false` otherwise.
  /// Side effects: None.
  /// Notes: Lets `AnimePlayerPage` avoid sending a redundant immediate `seek()` while the decoder is already opening at the resume offset.
  bool get supportsNativeStart;

  /// Purpose: Begin one temporary media source, optionally opening directly at `start`.
  /// Inputs: Source and headers, plus optional `start` playback offset.
  /// Returns: Completion of opening.
  /// Side effects: Network and playback.
  /// Notes: No playlist auto-advance.
  Future<void> open(AnimeMediaSource source, {Duration? start});

  /// Purpose: Stop playback and release decoder resources.
  /// Inputs: None.
  /// Returns: Disposal completion.
  /// Side effects: Releases native resources.
  /// Notes: Called once by the owning route.
  Future<void> dispose();
}

/// Fullscreen host backed by media_kit's context-based fullscreen helpers.
class _ContextFullscreenHost implements AnimeFullscreenHost {
  final BuildContext _context;

  /// Purpose: Wrap the build context the controls are drawn in.
  /// Inputs: `context` — below media_kit's video state.
  /// Returns: A new host.
  /// Side effects: None.
  /// Notes: The context differs inside the fullscreen route, which is how
  /// media_kit tells the two apart.
  _ContextFullscreenHost(this._context);

  /// Purpose: Report fullscreen state.
  /// Inputs: None.
  /// Returns: `bool`.
  /// Side effects: None.
  /// Notes: None.
  @override
  bool get isFullscreen => mkc.isFullscreen(_context);

  /// Purpose: Toggle fullscreen.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: See [AnimeFullscreenHost.toggle].
  /// Notes: None.
  @override
  Future<void> toggle() => mkc.toggleFullscreen(_context);

  /// Purpose: Leave fullscreen.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: See [AnimeFullscreenHost.exit].
  /// Notes: None.
  @override
  Future<void> exit() => mkc.exitFullscreen(_context);
}

class MediaKitAnimePlayer implements AnimeNativePlayer {
  late final Player _player;
  late final VideoController _controller;
  final _externalSubtitles = <AnimeSubtitleTrack>[];
  final _subtitleTracksCtrl =
      StreamController<List<AnimeSubtitleTrack>>.broadcast();
  StreamSubscription<Tracks>? _tracksSub;

  /// Purpose: Initialize the supported native player on demand.
  /// Inputs: None.
  /// Returns: Platform adapter.
  /// Side effects: Loads native libraries and creates a decoder.
  /// Notes: Initialization errors release the decoder and propagate to the website fallback.
  MediaKitAnimePlayer() {
    MediaKit.ensureInitialized();
    _player = Player(
      configuration: const PlayerConfiguration(logLevel: MPVLogLevel.error),
    );
    try {
      _controller = VideoController(_player);
      _tracksSub = _player.stream.tracks.listen((_) => _emitSubtitleTracks());
    } catch (_) {
      unawaited(_tracksSub?.cancel());
      unawaited(_subtitleTracksCtrl.close());
      unawaited(_player.dispose().catchError((Object _) {}));
      rethrow;
    }
  }

  /// Purpose: Convert media_kit subtitle tracks into app-owned descriptors.
  /// Inputs: Raw media_kit subtitle track list.
  /// Returns: Selectable embedded tracks combined with session external tracks.
  /// Side effects: None.
  /// Notes: Filters out media_kit's `auto` and `no` sentinels.
  List<AnimeSubtitleTrack> _mergeSubtitleTracks(List<SubtitleTrack> raw) {
    final out = <AnimeSubtitleTrack>[];
    final seen = <String>{};
    for (final t in raw) {
      if (t.id == 'no' || t.id == 'auto') continue;
      if (!seen.add(t.id)) continue;
      out.add(
        AnimeSubtitleTrack(
          id: t.id,
          title: t.title,
          language: t.language,
          isExternal: t.uri,
        ),
      );
    }
    for (final ext in _externalSubtitles) {
      if (seen.add(ext.id)) out.add(ext);
    }
    return out;
  }

  /// Purpose: Convert one active media_kit subtitle track into an app descriptor.
  /// Inputs: Active media_kit track.
  /// Returns: Matching `AnimeSubtitleTrack`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  AnimeSubtitleTrack _mapActiveSubtitle(SubtitleTrack t) {
    if (t.id == 'no') return AnimeSubtitleTrack.off;
    if (t.id == 'auto') return AnimeSubtitleTrack.auto;
    return AnimeSubtitleTrack(
      id: t.id,
      title: t.title,
      language: t.language,
      isExternal: t.uri,
    );
  }

  /// Purpose: Broadcast the merged embedded + external subtitle list.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Emits onto `_subtitleTracksCtrl`.
  /// Notes: Internal helper used within this file only.
  void _emitSubtitleTracks() {
    if (!_subtitleTracksCtrl.isClosed) {
      _subtitleTracksCtrl.add(currentSubtitleTracks);
    }
  }

  /// Purpose: Forward decoder error events.
  /// Inputs: None.
  /// Returns: Stream.
  /// Side effects: None.
  /// Notes: Do not log event contents.
  @override
  Stream<String> get errors => _player.stream.error;

  /// Purpose: Forward playback progress.
  /// Inputs: None.
  /// Returns: Stream.
  /// Side effects: None.
  /// Notes: None.
  @override
  Stream<Duration> get positions => _player.stream.position;

  /// Purpose: Forward duration changes.
  /// Inputs: None.
  /// Returns: Stream.
  /// Side effects: None.
  /// Notes: None.
  @override
  Stream<Duration> get durations => _player.stream.duration;

  /// Purpose: Forward play/pause changes.
  /// Inputs: None.
  /// Returns: Stream.
  /// Side effects: None.
  /// Notes: None.
  @override
  Stream<bool> get playing => _player.stream.playing;

  /// Purpose: Forward rate changes.
  /// Inputs: None.
  /// Returns: Stream.
  /// Side effects: None.
  /// Notes: None.
  @override
  Stream<double> get rates => _player.stream.rate;

  /// Purpose: Read the current position.
  /// Inputs: None.
  /// Returns: `Duration`.
  /// Side effects: None.
  /// Notes: None.
  @override
  Duration get position => _player.state.position;

  /// Purpose: Read the current duration.
  /// Inputs: None.
  /// Returns: `Duration`.
  /// Side effects: None.
  /// Notes: None.
  @override
  Duration get duration => _player.state.duration;

  /// Purpose: Read whether playback runs.
  /// Inputs: None.
  /// Returns: `bool`.
  /// Side effects: None.
  /// Notes: None.
  @override
  bool get isPlaying => _player.state.playing;

  /// Purpose: Read the current rate.
  /// Inputs: None.
  /// Returns: `double`.
  /// Side effects: None.
  /// Notes: None.
  @override
  double get rate => _player.state.rate;

  /// Purpose: Seek the decoder.
  /// Inputs: `position`.
  /// Returns: Completion.
  /// Side effects: Seeks.
  /// Notes: None.
  @override
  Future<void> seek(Duration position) => _player.seek(position);

  /// Purpose: Start playback.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Playback.
  /// Notes: None.
  @override
  Future<void> play() => _player.play();

  /// Purpose: Pause playback.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Playback.
  /// Notes: None.
  @override
  Future<void> pause() => _player.pause();

  /// Purpose: Toggle playback.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Playback.
  /// Notes: None.
  @override
  Future<void> playOrPause() => _player.playOrPause();

  /// Purpose: Change speed.
  /// Inputs: `rate`.
  /// Returns: Completion.
  /// Side effects: Playback.
  /// Notes: None.
  @override
  Future<void> setRate(double rate) => _player.setRate(rate);

  /// Purpose: Forward embedded and external subtitle track updates.
  /// Inputs: None.
  /// Returns: Track-list stream.
  /// Side effects: None.
  /// Notes: None.
  @override
  Stream<List<AnimeSubtitleTrack>> get subtitleTracks =>
      _subtitleTracksCtrl.stream;

  /// Purpose: Forward active subtitle track updates.
  /// Inputs: None.
  /// Returns: Active track stream.
  /// Side effects: None.
  /// Notes: None.
  @override
  Stream<AnimeSubtitleTrack> get activeSubtitleTrack =>
      _player.stream.track.map((t) => _mapActiveSubtitle(t.subtitle));

  /// Purpose: Read currently known embedded and external subtitle tracks.
  /// Inputs: None.
  /// Returns: Selectable subtitle tracks.
  /// Side effects: None.
  /// Notes: None.
  @override
  List<AnimeSubtitleTrack> get currentSubtitleTracks =>
      _mergeSubtitleTracks(_player.state.tracks.subtitle);

  /// Purpose: Read the active subtitle track.
  /// Inputs: None.
  /// Returns: Active `AnimeSubtitleTrack`.
  /// Side effects: None.
  /// Notes: None.
  @override
  AnimeSubtitleTrack get currentSubtitleTrack =>
      _mapActiveSubtitle(_player.state.track.subtitle);

  /// Purpose: Switch decoder subtitle track.
  /// Inputs: Target `AnimeSubtitleTrack`.
  /// Returns: Completion.
  /// Side effects: Updates libass/mpv subtitle track.
  /// Notes: Supports off, auto, embedded container tracks and external URIs.
  @override
  Future<void> setSubtitleTrack(AnimeSubtitleTrack track) {
    if (track.isOff) return _player.setSubtitleTrack(SubtitleTrack.no());
    if (track.isAuto) return _player.setSubtitleTrack(SubtitleTrack.auto());
    if (track.isExternal) {
      return _player.setSubtitleTrack(
        SubtitleTrack.uri(
          track.id,
          title: track.title,
          language: track.language,
        ),
      );
    }
    final match = _player.state.tracks.subtitle
        .where((t) => t.id == track.id)
        .firstOrNull;
    return _player.setSubtitleTrack(match ?? SubtitleTrack.auto());
  }

  /// Purpose: Load an external subtitle file or URI into the active session.
  /// Inputs: Path/URI and optional display metadata.
  /// Returns: Completion.
  /// Side effects: Activates external subtitle and updates session track list.
  /// Notes: None.
  @override
  Future<void> loadExternalSubtitle(
    String uri, {
    String? title,
    String? language,
  }) async {
    final track = AnimeSubtitleTrack(
      id: uri,
      title: title,
      language: language,
      isExternal: true,
    );
    _externalSubtitles.removeWhere((e) => e.id == uri);
    _externalSubtitles.add(track);
    _emitSubtitleTracks();
    await _player.setSubtitleTrack(
      SubtitleTrack.uri(uri, title: title, language: language),
    );
  }

  /// Purpose: Render the video with the app's controls.
  /// Inputs: `controls`.
  /// Returns: Native video widget.
  /// Side effects: None.
  /// Notes: media_kit's own controls are replaced; its wakelock and
  /// pause-in-background defaults are kept. A `Builder` supplies the context
  /// media_kit reads fullscreen state from, including inside its fullscreen
  /// route.
  @override
  Widget buildVideo(AnimePlayerControlsBuilder controls) => Video(
    controller: _controller,
    controls: (_) => Builder(
      builder: (context) => controls(_ContextFullscreenHost(context)),
    ),
  );

  /// Purpose: Report that `MediaKitAnimePlayer.open` passes `start` directly to `Media`.
  /// Inputs: None.
  /// Returns: `true`.
  /// Side effects: None.
  /// Notes: `libmpv` applies `start` in its `on_load` hook before decoding frame 0.
  @override
  bool get supportsNativeStart => true;

  /// Purpose: Open a session-only source with its request headers, optional native start offset, and optional sidecar subtitles.
  /// Inputs: Media source and optional `start` offset applied inside `libmpv`'s `on_load` hook.
  /// Returns: Completion of opening.
  /// Side effects: Begins playback and registers external sidecar subtitles when present.
  /// Notes: Passing `start` to `Media` avoids early post-open `seek()` races on slow or remote streams.
  @override
  Future<void> open(AnimeMediaSource source, {Duration? start}) async {
    _externalSubtitles
      ..clear()
      ..addAll([
        for (final sub in source.externalSubtitles)
          AnimeSubtitleTrack(
            id: sub.uri,
            title: sub.title,
            language: sub.language,
            isExternal: true,
          ),
      ]);
    await _player.open(
      Media(
        source.url,
        httpHeaders: source.headers,
        start: (start != null && start > Duration.zero) ? start : null,
      ),
    );
    _emitSubtitleTracks();
    if (source.externalSubtitles.isNotEmpty) {
      final first = source.externalSubtitles.first;
      await _player.setSubtitleTrack(
        SubtitleTrack.uri(
          first.uri,
          title: first.title,
          language: first.language,
        ),
      );
    }
  }

  /// Purpose: Stop and free the player.
  /// Inputs: None.
  /// Returns: Completion.
  /// Side effects: Stops audio and video and releases subtitle listeners.
  /// Notes: None.
  @override
  Future<void> dispose() async {
    await _tracksSub?.cancel();
    await _subtitleTracksCtrl.close();
    await _player.dispose();
  }
}
