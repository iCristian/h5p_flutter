import 'package:flutter/services.dart';

import 'internal/package_file_loader.dart' as package_loader;

typedef _ByteLoader = Future<Uint8List> Function();

/// Source abstraction for retrieving raw `.h5p` bundles.
class H5PPackage {
  H5PPackage._(this._loader, {this.label});

  final _ByteLoader _loader;
  final String? label;

  /// Reads the underlying bytes.
  Future<Uint8List> loadBytes() => _loader();

  /// Constructs a package from a Flutter asset.
  factory H5PPackage.fromAsset(String assetPath, {AssetBundle? bundle}) {
    return H5PPackage._(
      () async {
        final data = await (bundle ?? rootBundle).load(assetPath);
        return data.buffer.asUint8List();
      },
      label: assetPath,
    );
  }

  /// Constructs a package from an absolute filesystem path.
  ///
  /// Throws [UnsupportedError] on platforms without direct filesystem access.
  factory H5PPackage.fromFilePath(String path) {
    return H5PPackage._(
      () => package_loader.loadPackageBytesFromPath(path),
      label: path,
    );
  }

  /// Constructs a package from an in-memory byte array.
  factory H5PPackage.fromBytes(Uint8List bytes, {String? label}) {
    return H5PPackage._(
      () async => Uint8List.fromList(bytes),
      label: label,
    );
  }
}
