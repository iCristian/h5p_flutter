import 'package:flutter_web_plugins/flutter_web_plugins.dart';

import 'h5p_flutter_platform_interface.dart';

/// A web implementation of the H5pFlutterPlatform of the H5pFlutter plugin.
class H5pFlutterWeb extends H5pFlutterPlatform {
  /// Constructs a H5pFlutterWeb
  H5pFlutterWeb();

  static void registerWith(Registrar registrar) {
    H5pFlutterPlatform.instance = H5pFlutterWeb();
  }

  /// Returns a [String] containing the version of the platform.
  @override
  Future<String?> getPlatformVersion() async => 'web';
}
