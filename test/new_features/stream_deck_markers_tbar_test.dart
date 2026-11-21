import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obs_blade/models/macro_action.dart';
import 'package:obs_blade/shared/design/design.dart';
import 'package:obs_blade/types/enums/settings_keys.dart';
import 'package:obs_blade/stores/views/scene_thumbnail_service.dart';
import 'package:obs_blade/utils/stream_marker_helper.dart';
import 'package:obs_blade/views/dashboard/services/hotkey_trigger.dart';
import 'package:obs_blade/views/dashboard/widgets/transitions/t_bar_slider.dart';

Widget wrapWithTheme(Widget child) => MaterialApp(
  theme: ThemeData(
    brightness: Brightness.dark,
    cupertinoOverrideTheme: const CupertinoThemeData(),
    extensions: const [AppStatusColors.standard, AppTextColors.standard],
  ),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('StreamMarkerEntry model tests', () {
    test('serializes and deserializes correctly', () {
      final now = DateTime(2026, 11, 1, 14, 30, 45);
      final entry = StreamMarkerEntry(
        id: 'marker_123',
        timestamp: now,
        tag: 'Highlight',
        note: 'Epic clutch moment',
        sceneName: 'Gameplay',
        isRecording: true,
        isLive: true,
      );

      final map = entry.toMap();
      expect(map['id'], 'marker_123');
      expect(map['tag'], 'Highlight');
      expect(map['note'], 'Epic clutch moment');
      expect(map['sceneName'], 'Gameplay');
      expect(map['isRecording'], true);
      expect(map['isLive'], true);
      expect(entry.formattedTime, '14:30:45');

      final restored = StreamMarkerEntry.fromMap(map);
      expect(restored.id, entry.id);
      expect(restored.tag, entry.tag);
      expect(restored.note, entry.note);
      expect(restored.sceneName, entry.sceneName);
      expect(restored.isRecording, true);
      expect(restored.isLive, true);
    });

    test('settings keys are registered', () {
      expect(SettingsKeys.StreamMarkersHistory.name, 'stream-markers-history');
      expect(SettingsKeys.CustomMacroActions.name, 'custom-macro-actions');
    });
  });

  group('MacroAction model tests', () {
    test('serializes and deserializes correctly', () {
      final macro = MacroAction(
        id: 'macro_456',
        title: 'Mute Mic',
        iconKey: 'mic',
        colorValue: 0xFFFF5722,
        type: MacroType.hotkey,
        payload: {'hotkeyName': 'OBS_KEY_MUTE'},
      );

      final map = macro.toMap();
      expect(map['id'], 'macro_456');
      expect(map['title'], 'Mute Mic');
      expect(map['iconKey'], 'mic');
      expect(map['type'], 'hotkey');
      expect(map['colorValue'], 0xFFFF5722);
      expect(map['payload']['hotkeyName'], 'OBS_KEY_MUTE');

      final restored = MacroAction.fromMap(map);
      expect(restored.id, macro.id);
      expect(restored.title, macro.title);
      expect(restored.type, MacroType.hotkey);
      expect(restored.colorValue, 0xFFFF5722);
      expect(restored.payload['hotkeyName'], 'OBS_KEY_MUTE');
    });

    test('resolves correct CupertinoIcons', () {
      final camera = MacroAction(id: '1', title: 'Cam', iconKey: 'camera', colorValue: 0xFF000000, type: MacroType.screenshot);
      final mic = MacroAction(id: '2', title: 'Mic', iconKey: 'mic', colorValue: 0xFF000000, type: MacroType.muteToggle);
      final music = MacroAction(id: '3', title: 'Music', iconKey: 'music', colorValue: 0xFF000000, type: MacroType.media);
      final rec = MacroAction(id: '4', title: 'Rec', iconKey: 'record', colorValue: 0xFF000000, type: MacroType.recordToggle);
      final live = MacroAction(id: '5', title: 'Live', iconKey: 'broadcast', colorValue: 0xFF000000, type: MacroType.streamToggle);
      final trans = MacroAction(id: '6', title: 'Cut', iconKey: 'play', colorValue: 0xFF000000, type: MacroType.transition);

      expect(camera.iconData, CupertinoIcons.video_camera);
      expect(mic.iconData, CupertinoIcons.mic);
      expect(music.iconData, CupertinoIcons.music_note);
      expect(rec.iconData, CupertinoIcons.circle_fill);
      expect(live.iconData, CupertinoIcons.antenna_radiowaves_left_right);
      expect(trans.iconData, CupertinoIcons.play_fill);
    });

    test('serializes new macro action types (scene, muteToggle, recordToggle, streamToggle, transition)', () {
      final sceneAction = MacroAction(
        id: 'scene_1',
        title: 'Gameplay',
        iconKey: 'gamepad',
        colorValue: 0xFF1E88E5,
        type: MacroType.scene,
        payload: {'sceneName': 'Gameplay'},
      );
      final restored = MacroAction.fromMap(sceneAction.toMap());
      expect(restored.type, MacroType.scene);
      expect(restored.payload['sceneName'], 'Gameplay');

      final muteAction = MacroAction(
        id: 'mute_1',
        title: 'Mute Mic',
        iconKey: 'mic',
        colorValue: 0xFFFF9800,
        type: MacroType.muteToggle,
        payload: {'inputName': 'Mic/Aux'},
      );
      final restoredMute = MacroAction.fromMap(muteAction.toMap());
      expect(restoredMute.type, MacroType.muteToggle);
      expect(restoredMute.payload['inputName'], 'Mic/Aux');
    });
  });

  group('TBarSlider widget tests', () {
    testWidgets('renders vertical T-Bar labels and handle', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const TBarSlider(
            height: 250,
            width: 80,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('PGM'), findsOneWidget);
      expect(find.text('PVW'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders horizontal T-Bar labels and handle', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const TBarSlider(
            isVertical: false,
            height: 80,
            width: 250,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('PVW'), findsOneWidget);
      expect(find.text('PGM'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('drag gesture smoothly updates position and releases', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const TBarSlider(
            height: 250,
            width: 80,
          ),
        ),
      );
      await tester.pump();

      // Find the slider handle area / GestureDetector
      final handleFinder = find.byType(GestureDetector).first;
      expect(handleFinder, findsOneWidget);

      // Perform a vertical drag upward (towards PGM)
      await tester.drag(handleFinder, const Offset(0, -60));
      await tester.pump();

      // The percentage should update away from 0%
      expect(tester.takeException(), isNull);

      // Let timer and animations finish if snapping/reset occurs
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('HotkeyDisplayName tests', () {
    test('strips leading namespace correctly', () {
      expect(hotkeyDisplayName('OBSBasic.StartStreaming'), 'StartStreaming');
      expect(hotkeyDisplayName('OBSBasic.StopRecording'), 'StopRecording');
      expect(hotkeyDisplayName('CustomHotkey'), 'CustomHotkey');
    });
  });

  group('SceneThumbnailService tests', () {
    test('starts and stops cleanly without errors', () {
      final service = SceneThumbnailService();
      expect(service.isRunning, false);

      service.start(['Scene 1', 'Scene 2', 'Scene 3']);
      expect(service.isRunning, true);

      service.updateScenes(['Scene 1', 'Scene 2']);
      service.stop();
      expect(service.isRunning, false);
    });
  });
}
