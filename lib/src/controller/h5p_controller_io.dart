import 'dart:async';
import 'dart:convert' as convert;
import 'dart:io' as io;

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../events/h5p_event.dart';
import '../h5p_package.dart';
import '../internal/core_asset_loader.dart';
import 'h5p_controller_state.dart';

/// Controller responsible for unpacking an H5P archive and exposing a local
/// bootstrap file that can be consumed by a WebView.
class H5PController {
  H5PController({
    required this.package,
    this.cdnBaseUrl = defaultH5PCdnBaseUrl,
  }) : _snapshotNotifier =
            ValueNotifier<H5PControllerSnapshot>(
              H5PControllerSnapshot.idle(),
            );

  /// H5P package source selected by the host application.
  final H5PPackage package;

  /// CDN bundle used to load the lightweight H5P runtime.
  final String cdnBaseUrl;

  final ValueNotifier<H5PControllerSnapshot> _snapshotNotifier;
  final StreamController<H5PEvent> _eventController =
      StreamController<H5PEvent>.broadcast();

  io.Directory? _workingDirectory;

  /// Observe controller state transitions.
  ValueNotifier<H5PControllerSnapshot> get snapshotNotifier =>
      _snapshotNotifier;

  /// Latest snapshot.
  H5PControllerSnapshot get snapshot => _snapshotNotifier.value;

  /// Broadcasts events sent by the embedded runtime.
  Stream<H5PEvent> get events => _eventController.stream;

  bool get _isBusy =>
      snapshot.status == H5PControllerStatus.loading ||
      snapshot.status == H5PControllerStatus.disposed;

  /// Starts the extraction pipeline. Re-entrant safe.
  Future<void> load() async {
    if (_isBusy) {
      return;
    }
    _setSnapshot(H5PControllerSnapshot.loading());
    try {
      await _prepareWorkingDirectory();
      final bytes = await package.loadBytes();
      final dir = _workingDirectory!;
      await _extractArchive(bytes, dir);
    final coreAssetSubdir = await H5PCoreAssetLoader().install(dir);
      final bootstrap = await _writeBootstrapHtml(
        dir,
        coreAssetSubdir: coreAssetSubdir,
      );
      _setSnapshot(H5PControllerSnapshot.ready(bootstrap.uri));
    } catch (error, stackTrace) {
      debugPrint('H5PController load error: $error\n$stackTrace');
      await _cleanupWorkingDirectory();
      _setSnapshot(H5PControllerSnapshot.error(error));
    }
  }

  /// Recreates assets from scratch.
  Future<void> reload() async {
    await load();
  }

  /// Tears down temporary directories and disposes the notifier.
  Future<void> dispose() async {
    if (snapshot.status == H5PControllerStatus.disposed) {
      return;
    }
    await _cleanupWorkingDirectory();
    _setSnapshot(H5PControllerSnapshot.disposed());
    _snapshotNotifier.dispose();
    await _eventController.close();
  }

  Future<void> _prepareWorkingDirectory() async {
    await _cleanupWorkingDirectory();
    final baseDir = await getTemporaryDirectory();
    final nameComponents = <String>[
      DateTime.now().millisecondsSinceEpoch.toString(),
      package.label ?? 'h5p',
    ];
    final dirName = nameComponents.join('_');
    final dir = io.Directory(p.join(baseDir.path, 'h5p_flutter', dirName));
    await dir.create(recursive: true);
    _workingDirectory = dir;
  }

  Future<void> _cleanupWorkingDirectory() async {
    final dir = _workingDirectory;
    if (dir == null) {
      return;
    }
    if (await dir.exists()) {
      try {
        await dir.delete(recursive: true);
      } catch (error) {
        debugPrint('Failed to delete temporary H5P directory: $error');
      }
    }
    _workingDirectory = null;
  }

  Future<void> _extractArchive(Uint8List bytes, io.Directory target) async {
    final archive = ZipDecoder().decodeBytes(bytes, verify: true);
    for (final entry in archive) {
      final outPath = p.join(target.path, entry.name);
      if (entry.isFile) {
        final file = io.File(outPath);
        await file.create(recursive: true);
        await file.writeAsBytes(entry.content as List<int>);
      } else {
        final directory = io.Directory(outPath);
        await directory.create(recursive: true);
      }
    }
  }

  Future<io.File> _writeBootstrapHtml(
    io.Directory dir, {
    String? coreAssetSubdir,
  }) async {
    final file = io.File(p.join(dir.path, 'h5p_flutter_bootstrap.html'));
    final frameJs = coreAssetSubdir != null
        ? './$coreAssetSubdir/frame.bundle.js'
        : '$cdnBaseUrl/frame.bundle.js';
    final mainJs = coreAssetSubdir != null
        ? './$coreAssetSubdir/main.bundle.js'
        : '$cdnBaseUrl/main.bundle.js';
    final h5pCss = coreAssetSubdir != null
        ? './$coreAssetSubdir/styles/h5p.css'
        : '$cdnBaseUrl/styles/h5p.css';
    final standaloneCss = coreAssetSubdir != null
        ? './$coreAssetSubdir/styles/h5p-standalone.css'
        : '$cdnBaseUrl/styles/h5p-standalone.css';
    final buffer = StringBuffer()
      ..writeln('<!DOCTYPE html>')
      ..writeln('<html lang="en">')
      ..writeln('<head>')
      ..writeln('  <meta charset="utf-8" />')
      ..writeln(
        '  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />',
      )
  ..writeln('  <link rel="stylesheet" href="$h5pCss" />')
  ..writeln('  <link rel="stylesheet" href="$standaloneCss" />')
      ..writeln('  <style>')
      ..writeln('    html, body { margin: 0; padding: 0; height: 100%; overflow: hidden; }')
      ..writeln('    #h5p-container { height: 100%; width: 100%; }')
      ..writeln('    .h5p-iframe, .h5p-content { height: 100% !important; }')
      ..writeln('    .h5p-actions { position: absolute; bottom: 12px; right: 12px; }')
      ..writeln('  </style>')
      ..writeln('</head>')
      ..writeln('<body>')
      ..writeln('  <div id="h5p-container"></div>')
  ..writeln('  <script src="$mainJs"></script>')
  ..writeln('  <script src="$frameJs"></script>')
      ..writeln('  <script>')
      ..writeln('    document.addEventListener("DOMContentLoaded", function () {')
      ..writeln('      const container = document.getElementById("h5p-container");')
      ..writeln('      const options = {')
      ..writeln('        h5pJsonPath: "./",')
  ..writeln('        frameJs: "$frameJs",')
  ..writeln('        frameCss: "$h5pCss"')
      ..writeln('      };')
      ..writeln('      new H5PStandalone.H5P(container, options);')
      ..writeln('      function emitBridge(payload) {')
      ..writeln('        try {')
      ..writeln('          if (window.H5PBridge && typeof window.H5PBridge.postMessage === "function") {')
      ..writeln('            window.H5PBridge.postMessage(JSON.stringify(payload));')
      ..writeln('          }')
      ..writeln('        } catch (bridgeError) {')
      ..writeln('          console.warn("H5PBridge postMessage failed", bridgeError);')
      ..writeln('        }')
      ..writeln('      }')
      ..writeln('      function attachDispatcher(retry) {')
      ..writeln('        if (retry === undefined) retry = 0;')
      ..writeln('        var dispatcher = window.H5P && window.H5P.externalDispatcher;')
      ..writeln('        if (!dispatcher || typeof dispatcher.on !== "function") {')
      ..writeln('          if (retry < 20) {')
      ..writeln('            window.setTimeout(function () { attachDispatcher(retry + 1); }, 200);')
      ..writeln('          }')
      ..writeln('          return;')
      ..writeln('        }')
      ..writeln('        emitBridge({ type: "ready" });')
      ..writeln('        dispatcher.on("xAPI", function (event) {')
      ..writeln('          if (event && event.data && event.data.statement) {')
      ..writeln('            emitBridge({ type: "xapi", statement: event.data.statement });')
      ..writeln('          }')
      ..writeln('        });')
      ..writeln('        dispatcher.on("result", function (event) {')
      ..writeln('          emitBridge({')
      ..writeln('            type: "result",')
      ..writeln('            score: event && event.score,')
      ..writeln('            maxScore: event && event.maxScore,')
      ..writeln('            success: event && event.success,')
      ..writeln('            completion: event && event.completion')
      ..writeln('          });')
      ..writeln('        });')
      ..writeln('      }')
      ..writeln('      attachDispatcher();')
      ..writeln('    });')
      ..writeln('  </script>')
      ..writeln('</body>')
      ..writeln('</html>');
    await file.writeAsString(buffer.toString(), flush: true);
    return file;
  }

  void _setSnapshot(H5PControllerSnapshot snapshot) {
    _snapshotNotifier.value = snapshot;
  }

  /// Processes messages emitted by the embedded JavaScript bridge.
  void handleBridgeMessage(String message) {
    if (_eventController.isClosed) {
      return;
    }
    try {
  final decoded = convert.jsonDecode(message);
      if (decoded is! Map) {
        return;
      }
      final map = <String, dynamic>{};
      decoded.forEach((key, value) {
        map[key.toString()] = value;
      });
      final typeValue = map['type'];
      if (typeValue is! String) {
        return;
      }
      final type = typeValue.toLowerCase();
      switch (type) {
        case 'xapi':
        case 'x-api':
          final statement = map['statement'];
          if (statement is Map) {
            _eventController.add(
              H5PxAPIEvent(
                statement: _stringKeyedMap(statement),
              ),
            );
          }
          break;
        case 'result':
          final score = map['score'];
          final maxScore = map['maxScore'];
          final normalizedPayload = Map<String, dynamic>.from(map);
          _eventController.add(
            H5PResultEvent(
              score: score is num ? score : 0,
              maxScore: maxScore is num ? maxScore : 0,
              success: normalizedPayload['success'] as bool?,
              completion: normalizedPayload['completion'] as bool?,
              rawPayload: normalizedPayload,
            ),
          );
          break;
        default:
          _eventController.add(
            H5PGenericEvent(
              type: type,
              payload: Map<String, dynamic>.from(map),
            ),
          );
      }
    } catch (error, stackTrace) {
      debugPrint('Failed to process H5P bridge message: $error\n$stackTrace');
    }
  }

  Map<String, dynamic> _stringKeyedMap(Map<dynamic, dynamic> source) {
    final result = <String, dynamic>{};
    source.forEach((key, value) {
      result[key.toString()] = value;
    });
    return result;
  }
}

/// Default CDN bundle hosting the standalone H5P runtime.
const String defaultH5PCdnBaseUrl =
    'https://cdn.jsdelivr.net/npm/h5p-standalone@1.3.5/dist';
