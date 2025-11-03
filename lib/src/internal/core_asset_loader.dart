import 'dart:convert' as convert;
import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

/// Utility that copies the bundled H5P core assets from the Flutter asset bundle
/// into a temporary working directory so they can be consumed by the runtime.
class H5PCoreAssetLoader {
  H5PCoreAssetLoader({AssetBundle? bundle})
      : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  static const String _packageAssetPrefix = 'packages/h5p_flutter/';
  static const String _coreAssetPrefix =
      '${_packageAssetPrefix}assets/h5p/core/';

  /// Copies the bundled core assets into [destination].
  ///
  /// Returns the relative folder (e.g. `core`) where the assets were written,
  /// or `null` if no bundled assets are available.
  Future<String?> install(io.Directory destination) async {
    try {
      final manifest = await _loadManifest();
      final assetKeys = manifest.keys
          .where((key) => key.startsWith(_coreAssetPrefix))
          .toList();
      if (assetKeys.isEmpty) {
        return null;
      }

      for (final assetKey in assetKeys) {
        final relativeCorePath = assetKey.substring(_coreAssetPrefix.length);
        final file = io.File(
          p.join(destination.path, 'core', relativeCorePath),
        );
        await file.parent.create(recursive: true);
  final data = await _bundle.load(assetKey);
  final Uint8List bytes = data.buffer.asUint8List();
  await file.writeAsBytes(bytes);
      }
      return 'core';
    } catch (error, stackTrace) {
      debugPrint('Failed to install bundled H5P core assets: '
          '$error\n$stackTrace');
      return null;
    }
  }

  Future<Map<String, dynamic>> _loadManifest() async {
    try {
      final manifestContent = await _bundle.loadString('AssetManifest.json');
      final decoded = convert.jsonDecode(manifestContent);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return const <String, dynamic>{};
    } on FlutterError {
      return const <String, dynamic>{};
    }
  }
}
