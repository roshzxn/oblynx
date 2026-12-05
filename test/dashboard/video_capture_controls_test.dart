import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mobx/mobx.dart';
import 'package:obs_blade/shared/design/design.dart';
import 'package:obs_blade/stores/shared/network.dart';
import 'package:obs_blade/stores/views/dashboard.dart';
import 'package:obs_blade/types/classes/api/scene_item.dart';
import 'package:obs_blade/types/enums/web_socket_codes/request_status.dart';
import 'package:obs_blade/types/enums/web_socket_codes/web_socket_close_code.dart';
import 'package:obs_blade/views/dashboard/widgets/dashboard_content/scene_content/scene_items/scene_items.dart';

import '../persistence/support/hive_test_harness.dart';
import '../websocket/support/fake_obs_peer.dart';

SceneItem _sceneItem(int id, String name, String inputKind) => SceneItem(
  inputKind: inputKind,
  isGroup: false,
  sceneItemBlendMode: null,
  sceneItemEnabled: true,
  sceneItemId: id,
  sceneItemIndex: id,
  sceneItemLocked: false,
  sceneItemTransform: null,
  sourceName: name,
  sourceType: 'OBS_SOURCE_TYPE_INPUT',
);

void main() {
  late Directory tempDir;
  late HiveTestHarness harness;
  late FakeObsPeer peer;
  late NetworkStore networkStore;
  late DashboardStore dashboardStore;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('video_capture_controls');
    harness = HiveTestHarness(tempDir);
    await harness.init();
    await harness.openAllBoxes();
    peer = await FakeObsPeer.start();
    networkStore = NetworkStore();
    dashboardStore = DashboardStore();
    GetIt.instance.registerSingleton<NetworkStore>(networkStore);
    GetIt.instance.registerSingleton<DashboardStore>(dashboardStore);

    peer.responseDataFor = (request) {
      if (request['requestType'] == 'GetInputSettings') {
        final name = request['requestData']?['inputName'] as String?;
        if (name == 'Webcam') {
          return {
            'inputKind': 'dshow_input',
            'inputSettings': {'active': false},
          };
        }
        if (name == 'LinuxCam') {
          return {
            'inputKind': 'v4l2_input',
            'inputSettings': {'active': true},
          };
        }
      }
      return null;
    };

    expect(
      await networkStore.setOBSWebSocket(peer.connection),
      WebSocketCloseCode.DontClose,
    );
    dashboardStore.handleStream();
  });

  tearDown(() async {
    dashboardStore.disposeListeners();
    networkStore.closeSession();
    await peer.close();
    await GetIt.instance.reset();
    await harness.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  Future<void> pumpSceneItems(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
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
        onGenerateRoute: (settings) => MaterialPageRoute(
          settings: RouteSettings(arguments: ScrollController()),
          builder: (_) => const Scaffold(body: SceneItems()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> waitForPeer(
    WidgetTester tester,
    bool Function() condition,
  ) async {
    for (var i = 0; i < 200; i++) {
      if (condition()) return;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    fail('Timed out waiting for peer condition');
  }

  testWidgets(
    'video capture rows show activate/deactivate button, press OBS activate '
    'button, and fall back to SetInputSettings when unsupported',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {

      runInAction(() {
        dashboardStore.activeSceneName = 'Main';
        dashboardStore.sceneItemsSceneName = 'Main';
        dashboardStore.currentSceneItems = ObservableList.of([
          _sceneItem(1, 'Webcam', 'dshow_input'),
          _sceneItem(2, 'LinuxCam', 'v4l2_input'),
          _sceneItem(3, 'Overlay', 'image_source'),
        ]);
      });

      await pumpSceneItems(tester);

      await waitForPeer(
        tester,
        () => dashboardStore.videoCaptureActive['Webcam'] == false,
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.bySemanticsLabel('Activate Webcam'), findsOneWidget);
      expect(find.bySemanticsLabel('Deactivate LinuxCam'), findsOneWidget);
      expect(find.bySemanticsLabel('Activate Overlay'), findsNothing);
      expect(find.bySemanticsLabel('Deactivate Overlay'), findsNothing);
      expect(tester.takeException(), isNull);

      // Update mock GetInputSettings so confirmation read reflects active: true
      peer.responseDataFor = (request) {
        if (request['requestType'] == 'GetInputSettings') {
          final name = request['requestData']?['inputName'] as String?;
          if (name == 'Webcam') {
            return {
              'inputKind': 'dshow_input',
              'inputSettings': {'active': true},
            };
          }
        }
        return null;
      };

      await tester.tap(find.bySemanticsLabel('Activate Webcam'));
      await waitForPeer(
        tester,
        () => peer.requests.any(
          (r) =>
              r['requestType'] == 'PressInputPropertiesButton' &&
              r['requestData']?['inputName'] == 'Webcam',
        ),
      );
      await tester.pump();

      final press = peer.requests.lastWhere(
        (r) => r['requestType'] == 'PressInputPropertiesButton',
      );
      expect(press['requestData'], {
        'inputName': 'Webcam',
        'propertyName': 'activate',
      });
      expect(find.bySemanticsLabel('Deactivate Webcam'), findsOneWidget);

      // When PressInputPropertiesButton returns ResourceNotFound (e.g. v4l2),
      // it falls back to SetInputSettings with active: false and no failure toast.
      peer.rejections['PressInputPropertiesButton'] =
          RequestStatus.ResourceNotFound.identifier;
      peer.responseDataFor = (request) {
        if (request['requestType'] == 'GetInputSettings' &&
            request['requestData']?['inputName'] == 'LinuxCam') {
          return {
            'inputKind': 'v4l2_input',
            'inputSettings': {'active': false},
          };
        }
        return null;
      };

      await tester.tap(find.bySemanticsLabel('Deactivate LinuxCam'));
      await waitForPeer(
        tester,
        () => peer.requests.any(
          (r) =>
              r['requestType'] == 'SetInputSettings' &&
              r['requestData']?['inputName'] == 'LinuxCam',
        ),
      );
      await tester.pump();

      final setSettings = peer.requests.lastWhere(
        (r) => r['requestType'] == 'SetInputSettings',
      );
      expect(setSettings['requestData'], {
        'inputName': 'LinuxCam',
        'inputSettings': {'active': false},
        'overlay': true,
      });
      expect(dashboardStore.commandFailureNotice, isNull);
      expect(find.bySemanticsLabel('Activate LinuxCam'), findsOneWidget);

      // Let the post-mutation GetInputSettings confirmation settle before
      // pushing an external InputSettingsChanged event.
      await waitForPeer(
        tester,
        () =>
            peer.requests
                .where((r) => r['requestType'] == 'GetInputSettings')
                .length >=
            4,
      );

      // Live InputSettingsChanged event updates the button state immediately.
      for (final socket in peer.sockets) {
        socket.add(
          jsonEncode({
            'op': 5,
            'd': {
              'eventType': 'InputSettingsChanged',
              'eventIntent': 1,
              'eventData': {
                'inputName': 'LinuxCam',
                'inputSettings': {'active': true},
              },
            },
          }),
        );
      }
      await waitForPeer(
        tester,
        () => dashboardStore.videoCaptureActive['LinuxCam'] == true,
      );
      expect(find.bySemanticsLabel('Deactivate LinuxCam'), findsOneWidget);
      expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );
}
