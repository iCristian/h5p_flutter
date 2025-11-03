import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:h5p_flutter/h5p_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const H5PDemoApp());
}

class H5PDemoApp extends StatelessWidget {
  const H5PDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'H5P Flutter Demo',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const H5PDemoScreen(),
    );
  }
}

class H5PDemoScreen extends StatefulWidget {
  const H5PDemoScreen({super.key});

  @override
  State<H5PDemoScreen> createState() => _H5PDemoScreenState();
}

class _H5PDemoScreenState extends State<H5PDemoScreen> {
  late final H5PController _controller;
  StreamSubscription<H5PEvent>? _eventSubscription;
  Object? _lastError;
  bool _hasAttemptedLoad = false;
  final List<String> _eventLog = <String>[];

  @override
  void initState() {
    super.initState();
    _controller = H5PController(
      package: H5PPackage.fromAsset('assets/h5p/sample.h5p'),
    );
    _eventSubscription = _controller.events.listen(_onEvent);
  }

  Future<void> _loadDemoPackage() async {
    setState(() {
      _lastError = null;
      _hasAttemptedLoad = true;
    });
    try {
      await _controller.reload();
    } catch (error) {
      setState(() {
        _lastError = error;
      });
    }
  }

  @override
  void dispose() {
    unawaited(_eventSubscription?.cancel());
    unawaited(_controller.dispose());
    super.dispose();
  }

  void _onEvent(H5PEvent event) {
    final description = _describeEvent(event);
    setState(() {
      _eventLog.insert(0, description);
      if (_eventLog.length > 6) {
        _eventLog.removeLast();
      }
    });
  }

  String _describeEvent(H5PEvent event) {
    final formattedTime = TimeOfDay.fromDateTime(event.timestamp).format(context);
    if (event is H5PxAPIEvent) {
      final verb = event.statement['verb'];
      String? verbLabel;
      if (verb is Map) {
        final display = verb['display'];
        if (display is Map) {
          final normalized = display.map((key, value) => MapEntry(key.toString(), value));
          for (final key in const ['en-US', 'en', 'es']) {
            final value = normalized[key];
            if (value is String && value.isNotEmpty) {
              verbLabel = value;
              break;
            }
          }
          if (verbLabel == null) {
            for (final value in normalized.values) {
              if (value is String && value.isNotEmpty) {
                verbLabel = value;
                break;
              }
            }
          }
        }
        verbLabel ??= verb['id']?.toString();
      }
      verbLabel ??= 'xAPI statement';
      return '[$formattedTime] $verbLabel';
    }
    if (event is H5PResultEvent) {
      final percent = (event.progress * 100).toStringAsFixed(0);
      return '[$formattedTime] Score ${event.score}/${event.maxScore} ($percent%)';
    }
    return '[$formattedTime] ${event.type}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('H5P Flutter'),
        actions: [
          IconButton(
            onPressed: _loadDemoPackage,
            icon: const Icon(Icons.play_arrow_rounded),
            tooltip: 'Load demo package',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: const BoxDecoration(color: Colors.black12),
              child: H5PView(
                controller: _controller,
                loadingBuilder: (context) => const Center(
                  child: Text('Preparing H5P package…'),
                ),
                errorBuilder: (context, error) {
                  return _ExampleErrorPanel(
                    error: error,
                    attemptedLoad: _hasAttemptedLoad,
                  );
                },
              ),
            ),
          ),
          const Divider(height: 1),
          _ExampleInstructions(
            attemptedLoad: _hasAttemptedLoad,
            error: _lastError,
            eventLog: _eventLog,
          ),
        ],
      ),
      floatingActionButton: kIsWeb
          ? null
          : FloatingActionButton.extended(
              onPressed: _loadDemoPackage,
              icon: const Icon(Icons.cloud_download_outlined),
              label: const Text('Load .h5p asset'),
            ),
    );
  }
}

class _ExampleErrorPanel extends StatelessWidget {
  const _ExampleErrorPanel({
    required this.error,
    required this.attemptedLoad,
  });

  final Object? error;
  final bool attemptedLoad;

  @override
  Widget build(BuildContext context) {
    if (!attemptedLoad) {
      return const Center(child: Text('Tap the play button to load the demo H5P package.'));
    }
    if (error == null) {
      return const SizedBox.shrink();
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Could not load the H5P demo package.\n$error',
          style: Theme.of(context).textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _ExampleInstructions extends StatelessWidget {
  const _ExampleInstructions({
    required this.attemptedLoad,
    required this.error,
    required this.eventLog,
  });

  final bool attemptedLoad;
  final Object? error;
  final List<String> eventLog;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Setup instructions',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('1. Place a .h5p file at assets/h5p/sample.h5p.'),
          const Text('2. Update pubspec.yaml to include the asset.'),
          const Text('3. Press the play button to load the package.'),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Last error: $error',
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          if (kIsWeb)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Web support is under construction. Rendering will fall back to the native browser implementation soon.',
              ),
            ),
          if (eventLog.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Recent events',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            for (final entry in eventLog.take(5)) Text(entry),
          ],
        ],
      ),
    );
  }
}
