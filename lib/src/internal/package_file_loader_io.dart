import 'dart:io';
import 'dart:typed_data';

Future<Uint8List> loadPackageBytesFromPath(String path) async {
  final file = File(path);
  if (!await file.exists()) {
    throw FileSystemException('H5P package not found at path', path);
  }
  return file.readAsBytes();
}
