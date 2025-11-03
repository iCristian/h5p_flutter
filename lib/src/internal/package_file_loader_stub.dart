import 'dart:typed_data';

Future<Uint8List> loadPackageBytesFromPath(String path) async {
  throw UnsupportedError(
    'Reading H5P packages from the local filesystem is not supported on this platform.',
  );
}
