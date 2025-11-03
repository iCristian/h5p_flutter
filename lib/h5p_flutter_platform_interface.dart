import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'h5p_flutter_method_channel.dart';

abstract class H5pFlutterPlatform extends PlatformInterface {
  /// Constructs a H5pFlutterPlatform.
  H5pFlutterPlatform() : super(token: _token);

  static final Object _token = Object();

  static H5pFlutterPlatform _instance = MethodChannelH5pFlutter();

  /// The default instance of [H5pFlutterPlatform] to use.
  ///
  /// Defaults to [MethodChannelH5pFlutter].
  static H5pFlutterPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [H5pFlutterPlatform] when
  /// they register themselves.
  static set instance(H5pFlutterPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
