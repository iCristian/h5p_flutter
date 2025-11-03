import 'package:flutter/widgets.dart';

import '../h5p_controller.dart';

/// Placeholder widget used on unsupported platforms (e.g. Flutter web for now).
class H5PView extends StatelessWidget {
  const H5PView({
    super.key,
    required this.controller,
    this.loadingBuilder,
    this.errorBuilder,
    this.overlay,
  });

  /// Controller that holds the prepared bootstrap HTML.
  final H5PController controller;

  /// Builder for the loading state (unused in this stub).
  final WidgetBuilder? loadingBuilder;

  /// Builder for error states.
  final Widget Function(BuildContext context, Object? error)? errorBuilder;

  /// Optional widget layered on top of the content.
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
  final error = controller.snapshot.error ??
    UnsupportedError('H5PView is not available on this platform');
    return errorBuilder?.call(context, error) ??
        Center(child: Text(error.toString()));
  }
}
