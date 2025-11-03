import 'package:flutter/foundation.dart';

/// Base class for events emitted by [H5PController.events].
@immutable
abstract class H5PEvent {
  H5PEvent({required this.type, DateTime? timestamp})
      : timestamp = timestamp ?? DateTime.now();

  /// Event category identifier (e.g. `xapi`, `result`, `ready`).
  final String type;

  /// Moment the event object was created.
  final DateTime timestamp;
}

/// Event carrying an xAPI statement dispatched by the H5P runtime.
class H5PxAPIEvent extends H5PEvent {
  H5PxAPIEvent({required this.statement}) : super(type: 'xapi');

  /// Raw xAPI statement as produced by H5P.
  final Map<String, dynamic> statement;
}

/// Event carrying score information reported by the H5P content.
class H5PResultEvent extends H5PEvent {
  H5PResultEvent({
    required this.score,
    required this.maxScore,
    this.success,
    this.completion,
    this.rawPayload,
  }) : super(type: 'result');

  /// Score achieved by the learner.
  final num score;

  /// Maximum score available for the activity.
  final num maxScore;

  /// Whether the learner succeeded according to the activity rules.
  final bool? success;

  /// Whether the learner completed the activity.
  final bool? completion;

  /// Unprocessed payload returned by H5P (for advanced use cases).
  final Map<String, dynamic>? rawPayload;

  /// Convenience accessor returning the completion ratio in the [0, 1] range.
  double get progress =>
      maxScore == 0 ? 0 : (score.toDouble() / maxScore.toDouble());
}

/// Generic event emitted when the payload does not match a specialised class.
class H5PGenericEvent extends H5PEvent {
  H5PGenericEvent({required super.type, this.payload});

  /// Raw JSON payload coming from the embedded runtime.
  final Map<String, dynamic>? payload;
}
