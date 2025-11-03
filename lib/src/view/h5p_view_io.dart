import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../h5p_controller.dart';

/// Renders an H5P activity inside a platform WebView.
class H5PView extends StatefulWidget {
  const H5PView({
    super.key,
    required this.controller,
    this.loadingBuilder,
    this.errorBuilder,
    this.overlay,
  });

  /// Controller that holds the prepared bootstrap HTML.
  final H5PController controller;

  /// Builder for the loading state.
  final WidgetBuilder? loadingBuilder;

  /// Builder invoked when an error occurs.
  final Widget Function(BuildContext context, Object? error)? errorBuilder;

  /// Optional widget layered over the WebView (e.g. custom UI chrome).
  final Widget? overlay;

  @override
  State<H5PView> createState() => _H5PViewState();
}

class _H5PViewState extends State<H5PView> {
  late final WebViewController _webViewController;
  late H5PController _activeController;
  Uri? _currentUri;

  @override
  void initState() {
    super.initState();
    _activeController = widget.controller;
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..addJavaScriptChannel(
        'H5PBridge',
        onMessageReceived: (message) {
          _activeController.handleBridgeMessage(message.message);
        },
      );
    _triggerInitialLoadIfNeeded();
  }

  @override
  void didUpdateWidget(covariant H5PView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _activeController = widget.controller;
      _currentUri = null;
      _triggerInitialLoadIfNeeded();
    }
  }

  void _triggerInitialLoadIfNeeded() {
    if (widget.controller.snapshot.status == H5PControllerStatus.idle) {
      scheduleMicrotask(() {
        unawaited(widget.controller.load());
      });
    }
  }

  void _ensureUriLoaded(Uri uri) {
    if (_currentUri == uri) {
      return;
    }
    _currentUri = uri;
    scheduleMicrotask(() {
      unawaited(_webViewController.loadFile(uri.toFilePath()));
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<H5PControllerSnapshot>(
      valueListenable: widget.controller.snapshotNotifier,
      builder: (context, snapshot, _) {
        if (snapshot.status == H5PControllerStatus.ready &&
            snapshot.bootstrapUri != null) {
          _ensureUriLoaded(snapshot.bootstrapUri!);
          return _buildStack(WebViewWidget(controller: _webViewController));
        }

        if (snapshot.status == H5PControllerStatus.error) {
          final errorWidget = widget.errorBuilder?.call(
                context,
                snapshot.error,
              ) ??
              Center(
                child: Text(
                  'Failed to load H5P content: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              );
          return _buildStack(errorWidget);
        }

        if (snapshot.status == H5PControllerStatus.unsupported) {
          final widgetForUnsupported = widget.errorBuilder?.call(
                context,
                snapshot.error,
              ) ??
              Center(
                child: Text(
                  snapshot.error?.toString() ??
                      'H5P playback is not available on this platform.',
                  textAlign: TextAlign.center,
                ),
              );
          return _buildStack(widgetForUnsupported);
        }

        final loadingWidget = widget.loadingBuilder?.call(context) ??
            const Center(child: Text('Loading H5P activity…'));
        return _buildStack(loadingWidget);
      },
    );
  }

  Widget _buildStack(Widget child) {
    if (widget.overlay == null) {
      return child;
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        IgnorePointer(child: widget.overlay!),
      ],
    );
  }
}
