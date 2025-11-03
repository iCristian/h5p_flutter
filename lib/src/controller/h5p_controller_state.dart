import 'dart:core';

/// Represents the lifecycle status for an [H5PController].
enum H5PControllerStatus {
  idle,
  loading,
  ready,
  error,
  disposed,
  unsupported,
}

/// Snapshot of the controller state shared with the view layer.
class H5PControllerSnapshot {
  const H5PControllerSnapshot._({
    required this.status,
    this.bootstrapUri,
    this.error,
  });

  /// Current status of the controller.
  final H5PControllerStatus status;

  /// Local entrypoint used to boot the H5P runtime inside a WebView.
  final Uri? bootstrapUri;

  /// Error emitted during the last operation (if any).
  final Object? error;

  /// Convenience getter to indicate a ready state with a valid URI.
  bool get isReady =>
      status == H5PControllerStatus.ready && bootstrapUri != null;

  /// Snapshot when no work has started yet.
  factory H5PControllerSnapshot.idle() =>
      const H5PControllerSnapshot._(status: H5PControllerStatus.idle);

  /// Snapshot emitted while the controller prepares resources.
  factory H5PControllerSnapshot.loading() =>
      const H5PControllerSnapshot._(status: H5PControllerStatus.loading);

  /// Snapshot emitted once the bootstrap HTML has been generated.
  factory H5PControllerSnapshot.ready(Uri uri) =>
      H5PControllerSnapshot._(
        status: H5PControllerStatus.ready,
        bootstrapUri: uri,
      );

  /// Snapshot emitted when the controller hits a recoverable error.
  factory H5PControllerSnapshot.error(Object error) =>
      H5PControllerSnapshot._(
        status: H5PControllerStatus.error,
        error: error,
      );

  /// Snapshot emitted when the platform lacks support for IO operations.
  factory H5PControllerSnapshot.unsupported([Object? reason]) =>
      H5PControllerSnapshot._(
        status: H5PControllerStatus.unsupported,
        error: reason,
      );

  /// Snapshot emitted after calling dispose on the controller.
  factory H5PControllerSnapshot.disposed() =>
      const H5PControllerSnapshot._(status: H5PControllerStatus.disposed);
}
