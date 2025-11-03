import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'h5p_flutter_platform_interface.dart';

/// An implementation of [H5pFlutterPlatform] that uses method channels.
class MethodChannelH5pFlutter extends H5pFlutterPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('h5p_flutter');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>('getPlatformVersion');
    return version;
  }
}
