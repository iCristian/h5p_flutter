import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:h5p_flutter/h5p_flutter.dart';
import 'package:h5p_flutter/h5p_flutter_method_channel.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _FakePathProviderPlatform extends PathProviderPlatform {
  _FakePathProviderPlatform()
      : _tempDirectory = Directory.systemTemp.createTempSync('h5p_test_');

  final Directory _tempDirectory;

  @override
  Future<String?> getTemporaryPath() async => _tempDirectory.path;

  Future<void> dispose() async {
    if (await _tempDirectory.exists()) {
      await _tempDirectory.delete(recursive: true);
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fakePathProvider = _FakePathProviderPlatform();

  setUpAll(() {
    PathProviderPlatform.instance = fakePathProvider;
  });

  tearDownAll(() async {
    await fakePathProvider.dispose();
  });

  test('$MethodChannelH5pFlutter is the default platform implementation', () {
    expect(H5pFlutterPlatform.instance, isA<MethodChannelH5pFlutter>());
  });

  group('H5PController', () {
    test('starts idle before loading', () async {
      final controller = H5PController(
        package: H5PPackage.fromBytes(Uint8List(0)),
      );

      expect(controller.snapshot.status, H5PControllerStatus.idle);
      await controller.dispose();
    });

    test('emits error snapshot when archive is invalid', () async {
      final controller = H5PController(
        package: H5PPackage.fromBytes(Uint8List.fromList(<int>[1, 2, 3])),
      );
      await controller.load();

      expect(controller.snapshot.status, H5PControllerStatus.error);
      expect(controller.snapshot.error, isNotNull);

      await controller.dispose();
    });

    test('handleBridgeMessage emits xAPI event', () async {
      final controller = H5PController(
        package: H5PPackage.fromBytes(Uint8List(0)),
      );

      final expectation = expectLater(
        controller.events,
        emits(isA<H5PxAPIEvent>()),
      );

      controller.handleBridgeMessage(
        '{"type":"xapi","statement":{"id":"test-id"}}',
      );

      await expectation;
      await controller.dispose();
    });

    test('handleBridgeMessage emits result event', () async {
      final controller = H5PController(
        package: H5PPackage.fromBytes(Uint8List(0)),
      );

      final expectation = expectLater(
        controller.events,
        emits(
          isA<H5PResultEvent>()
              .having((event) => event.score, 'score', 7)
              .having((event) => event.maxScore, 'maxScore', 10),
        ),
      );

      controller.handleBridgeMessage(
        '{"type":"result","score":7,"maxScore":10,"success":true}',
      );

      await expectation;
      await controller.dispose();
    });
  });
}
