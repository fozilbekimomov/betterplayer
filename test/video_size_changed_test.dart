import 'package:better_player_plus/src/video_player/video_player.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final TestDefaultBinaryMessenger messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const MethodChannel channel = MethodChannel('better_player_channel');
  const String eventsChannelName = 'better_player_channel/videoEvents0';

  Future<void> sendEvent(Map<String, Object> event) => messenger.handlePlatformMessage(
    eventsChannelName,
    const StandardMethodCodec().encodeSuccessEnvelope(event),
    (ByteData? data) {},
  );

  setUp(() {
    messenger
      ..setMockMethodCallHandler(channel, (MethodCall methodCall) async {
        switch (methodCall.method) {
          case 'create':
            return <String, dynamic>{'textureId': 0};
          case 'setDataSource':
            await sendEvent(<String, Object>{'event': 'initialized', 'duration': 1000, 'width': 1125, 'height': 720});
        }
        return null;
      })
      ..setMockMethodCallHandler(const MethodChannel(eventsChannelName), (MethodCall methodCall) async => null);
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(channel, null)
      ..setMockMethodCallHandler(const MethodChannel(eventsChannelName), null);
  });

  test('videoSizeChanged updates the reported size after another rendition starts', () async {
    final VideoPlayerController controller = VideoPlayerController();
    await controller.setNetworkDataSource('https://example.com/master.m3u8');
    expect(controller.value.size, const Size(1125, 720));

    await sendEvent(<String, Object>{'event': 'videoSizeChanged', 'width': 1920, 'height': 1080});
    await Future<void>.delayed(Duration.zero);
    expect(controller.value.size, const Size(1920, 1080));
    expect(controller.value.aspectRatio, closeTo(16 / 9, 0.001));
  });

  test('videoSizeChanged with an empty size keeps the previous size', () async {
    final VideoPlayerController controller = VideoPlayerController();
    await controller.setNetworkDataSource('https://example.com/master.m3u8');

    await sendEvent(<String, Object>{'event': 'videoSizeChanged', 'width': 0, 'height': 0});
    await Future<void>.delayed(Duration.zero);
    expect(controller.value.size, const Size(1125, 720));
  });
}
