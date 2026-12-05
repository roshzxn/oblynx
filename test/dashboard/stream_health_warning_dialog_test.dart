import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:obs_blade/shared/design/design.dart';
import 'package:obs_blade/stores/views/stream_health_alerter_service.dart';
import 'package:obs_blade/types/classes/api/input_channel.dart';
import 'package:obs_blade/types/classes/stream/events/input_volume_meters.dart';
import 'package:obs_blade/views/dashboard/widgets/dashboard_content/scene_preview/preview_warning_dialog.dart';
import 'package:obs_blade/views/dashboard/widgets/stream_health/stream_health_warning_pill.dart';

import '../persistence/support/hive_test_harness.dart';

void main() {
  late Directory tempDir;
  late HiveTestHarness harness;
  late StreamHealthAlerterService alerterService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('stream_health_warning');
    harness = HiveTestHarness(tempDir);
    await harness.init();
    await harness.openAllBoxes();
    alerterService = StreamHealthAlerterService();
    GetIt.instance.registerSingleton<StreamHealthAlerterService>(
      alerterService,
    );
  });

  tearDown(() async {
    await GetIt.instance.reset();
    await harness.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  testWidgets('tapping StreamHealthWarningPill opens StreamHealthDialog '
      'without Material errors, overflow, or HTML entities on narrow phones', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    alerterService.checkAudioLevels([
      InputLevel(
        inputName: 'Mic/Aux with a very long source name',
        inputLevelsMul: [
          InputChannel(current: 1.0, average: 0.99, potential: 1.0),
        ],
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          brightness: Brightness.dark,
          cupertinoOverrideTheme: const CupertinoThemeData(),
          extensions: const [AppStatusColors.standard, AppTextColors.standard],
        ),
        home: const Scaffold(
          body: Center(child: StreamHealthWarningPill(compact: false)),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Audio Clipping'), findsOneWidget);

    await tester.tap(find.byType(StreamHealthWarningPill));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('Stream Health Guard'), findsOneWidget);
    expect(find.textContaining('&ge;'), findsNothing);
    expect(find.textContaining('≥ 0 dB'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(CupertinoIcons.xmark_circle_fill));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Stream Health Guard'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PreviewWarningDialog scrolls cleanly in compact landscape '
      'viewports without vertical overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 300);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          brightness: Brightness.dark,
          cupertinoOverrideTheme: const CupertinoThemeData(),
          extensions: const [AppStatusColors.standard, AppTextColors.standard],
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showAdaptiveDialog<void>(
                  context: context,
                  builder: (_) => PreviewWarningDialog(onOk: (_) {}),
                ),
                child: const Text('Open Warning'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Warning'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('Warning on scene preview'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
