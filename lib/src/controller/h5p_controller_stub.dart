import 'dart:async';

import 'package:flutter/foundation.dart';

import '../events/h5p_event.dart';
import '../h5p_package.dart';
import 'h5p_controller_state.dart';

/// Fallback controller used on platforms without a filesystem (e.g. web).
class H5PController {
  H5PController({
    required this.package,
    this.cdnBaseUrl = defaultH5PCdnBaseUrl,
  }) : _snapshotNotifier = ValueNotifier(
          H5PControllerSnapshot.unsupported(
            UnsupportedError('H5P playback is not yet implemented for web.'),
          ),
        );

  /// H5P package source selected by the host application.
  final H5PPackage package;

  /// Base URL for the CDN hosting the H5P runtime assets.
  final String cdnBaseUrl;

  final ValueNotifier<H5PControllerSnapshot> _snapshotNotifier;
  final StreamController<H5PEvent> _eventController =
      StreamController<H5PEvent>.broadcast();

  /// Observe controller state transitions.
  ValueNotifier<H5PControllerSnapshot> get snapshotNotifier =>
      _snapshotNotifier;

  /// Latest snapshot.
  H5PControllerSnapshot get snapshot => _snapshotNotifier.value;

  /// Broadcasts events produced by the embedded runtime.
  Stream<H5PEvent> get events => _eventController.stream;

  /// Notifies listeners that this platform is unsupported.
  Future<void> load() async {}

  /// Alias of [load].
  Future<void> reload() => load();

  /// Receives bridge messages from the runtime. No-op on unsupported targets.
  void handleBridgeMessage(String message) {}

  /// Releases notifier resources.
  Future<void> dispose() async {
    _snapshotNotifier.value = H5PControllerSnapshot.disposed();
    _snapshotNotifier.dispose();
    await _eventController.close();
  }
}

/// Default CDN bundle hosting the standalone H5P runtime.
const String defaultH5PCdnBaseUrl =
    'https://cdn.jsdelivr.net/npm/h5p-standalone@1.3.5/dist';
