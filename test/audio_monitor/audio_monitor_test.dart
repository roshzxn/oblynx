import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:obs_blade/shared/design/design.dart';
import 'package:obs_blade/stores/views/audio_monitor_store.dart';
import 'package:obs_blade/utils/audio_monitor/audio_stream_player.dart';
import 'package:obs_blade/views/dashboard/widgets/audio_monitor/audio_monitor_button.dart';
import 'package:obs_blade/views/dashboard/widgets/audio_monitor/audio_monitor_card.dart';

class MockTestAudioPlayer implements AudioStreamPlayer {
  String? playedUrl;
  double lastVolume = 1.0;
  bool isPlaying = false;
  int stopCallCount = 0;

  @override
  Future<void> play(String streamUrl, {double volume = 1.0}) async {
    playedUrl = streamUrl;
    lastVolume = volume;
    isPlaying = true;
  }

  @override
  Future<void> setVolume(double volume) async {
    lastVolume = volume;
  }

  @override
  Future<void> stop() async {
    isPlaying = false;
    stopCallCount++;
  }

  @override
  void dispose() {
    isPlaying = false;
  }
}

Widget wrapWithTheme(Widget child) => MaterialApp(
  theme: ThemeData(
    brightness: Brightness.dark,
    cupertinoOverrideTheme: const CupertinoThemeData(),
    extensions: const [AppStatusColors.standard, AppTextColors.standard],
  ),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockTestAudioPlayer mockPlayer;
  late AudioMonitorStore store;

  setUp(() {
    mockPlayer = MockTestAudioPlayer();
    store = AudioMonitorStore(player: mockPlayer);
    if (GetIt.instance.isRegistered<AudioMonitorStore>()) {
      GetIt.instance.unregister<AudioMonitorStore>();
    }
    GetIt.instance.registerSingleton<AudioMonitorStore>(store);
  });

  tearDown(() async {
    await store.stopMonitoring();
    store.dispose();
    if (GetIt.instance.isRegistered<AudioMonitorStore>()) {
      GetIt.instance.unregister<AudioMonitorStore>();
    }
  });

  group('AudioMonitorStore unit tests', () {
    test('initial state is correct', () {
      expect(store.isMonitoring, isFalse);
      expect(store.isConnecting, isFalse);
      expect(store.isMuted, isFalse);
      expect(store.volume, 1.0);
      expect(store.customHostUrl, isNull);
      expect(store.effectiveHost, '127.0.0.1');
      expect(store.streamUrl, 'http://127.0.0.1:4456/stream');
      expect(store.statusUrl, 'http://127.0.0.1:4456/status');
    });

    test('customHostUrl updates streamUrl and statusUrl properly', () async {
      await store.setCustomHostUrl('http://192.168.1.55:4456/stream');
      expect(store.customHostUrl, 'http://192.168.1.55:4456/stream');
      expect(store.streamUrl, 'http://192.168.1.55:4456/stream');
      expect(store.statusUrl, 'http://192.168.1.55:4456/status');

      // Reset
      await store.setCustomHostUrl(null);
      expect(store.customHostUrl, isNull);
      expect(store.streamUrl, 'http://127.0.0.1:4456/stream');
    });

    test('volume clamping and setting works', () async {
      await store.setVolume(0.65);
      expect(store.volume, 0.65);

      // Clamp upper bound
      await store.setVolume(1.8);
      expect(store.volume, 1.0);

      // Clamp lower bound
      await store.setVolume(-0.5);
      expect(store.volume, 0.0);
    });

    test('toggleMute updates state and audio volume', () async {
      await store.setVolume(0.8);
      expect(store.isMuted, isFalse);

      await store.toggleMute();
      expect(store.isMuted, isTrue);

      await store.toggleMute();
      expect(store.isMuted, isFalse);
    });

    test('startMonitoring and stopMonitoring trigger audio player', () async {
      expect(mockPlayer.isPlaying, isFalse);

      await store.startMonitoring();
      expect(store.isMonitoring, isTrue);
      expect(mockPlayer.isPlaying, isTrue);
      expect(mockPlayer.playedUrl, store.streamUrl);

      await store.stopMonitoring();
      expect(store.isMonitoring, isFalse);
      expect(mockPlayer.isPlaying, isFalse);
      expect(mockPlayer.stopCallCount, 1);
    });

    test('toggleMonitoring alternates playback state', () async {
      expect(store.isMonitoring, isFalse);

      await store.toggleMonitoring();
      expect(store.isMonitoring, isTrue);
      expect(mockPlayer.isPlaying, isTrue);

      await store.toggleMonitoring();
      expect(store.isMonitoring, isFalse);
      expect(mockPlayer.isPlaying, isFalse);
    });

    test('muted state passes 0.0 volume to player on start', () async {
      await store.setVolume(0.75);
      await store.toggleMute();
      expect(store.isMuted, isTrue);

      await store.startMonitoring();
      expect(store.isMonitoring, isTrue);
      expect(mockPlayer.lastVolume, 0.0);

      // Unmuting restores volume
      await store.toggleMute();
      expect(store.isMuted, isFalse);
      expect(mockPlayer.lastVolume, 0.75);
    });
  });

  group('AudioMonitorButton widget tests', () {
    testWidgets('renders inactive monitor button', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(const AudioMonitorButton(compact: false)),
      );
      await tester.pump();

      expect(find.text('Monitor'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.headphones), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders compact button without text', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(const AudioMonitorButton(compact: true)),
      );
      await tester.pump();

      expect(find.text('Monitor'), findsNothing);
      expect(find.byIcon(CupertinoIcons.headphones), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap toggles monitoring to active state', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(const AudioMonitorButton(compact: false)),
      );
      await tester.pump();

      await tester.tap(find.byType(AudioMonitorButton));
      await tester.pump();

      expect(store.isMonitoring, isTrue);
      expect(find.text('Monitor Live'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await store.stopMonitoring();
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('shows mute icon when muted during playback', (tester) async {
      await store.startMonitoring();
      await store.toggleMute();

      await tester.pumpWidget(
        wrapWithTheme(const AudioMonitorButton(compact: false)),
      );
      await tester.pump();

      expect(find.text('Muted'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.volume_off), findsOneWidget);
      expect(tester.takeException(), isNull);

      await store.stopMonitoring();
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('AudioMonitorCard widget tests', () {
    testWidgets(
      'renders card with Live Monitor title and Ready/Listen action',
      (tester) async {
        await tester.pumpWidget(wrapWithTheme(const AudioMonitorCard()));
        await tester.pump();

        expect(find.text('Live Monitor'), findsOneWidget);
        expect(find.text('Listen'), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.headphones), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.slider_horizontal_3), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('tap Listen toggles monitoring and shows volume controls', (
      tester,
    ) async {
      await tester.pumpWidget(wrapWithTheme(const AudioMonitorCard()));
      await tester.pump();

      // Tap Listen button
      await tester.tap(find.text('Listen'));
      await tester.pump();

      expect(store.isMonitoring, isTrue);
      expect(find.text('Stop'), findsOneWidget);
      expect(find.text('LIVE'), findsOneWidget);
      // Volume slider should now be visible
      expect(find.byType(Slider), findsOneWidget);
      expect(tester.takeException(), isNull);

      await store.stopMonitoring();
      await tester.pumpWidget(const SizedBox());
    });
  });
}
