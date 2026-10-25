import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';
import 'package:obs_blade/models/scene_customization.dart';
import 'package:obs_blade/shared/design/design.dart';
import 'package:obs_blade/stores/shared/network.dart';
import 'package:obs_blade/stores/views/dashboard.dart';
import 'package:obs_blade/stores/views/scene_thumbnail_service.dart';
import 'package:obs_blade/types/classes/api/scene.dart';
import 'package:obs_blade/types/enums/hive_keys.dart';
import 'package:obs_blade/types/enums/settings_keys.dart';
import 'package:obs_blade/utils/scene_customization_helper.dart';
import 'package:obs_blade/views/dashboard/widgets/dashboard_content/scene_buttons/stream_deck_scene_button.dart';

import '../persistence/support/hive_test_harness.dart';

void main() {
  group('SceneCustomization Model & Helper Tests', () {
    late Directory tempDir;
    late HiveTestHarness harness;
    late DashboardStore dashboardStore;
    late NetworkStore networkStore;
    late SceneThumbnailService thumbnailService;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('scene_customization_test');
      harness = HiveTestHarness(tempDir);
      await harness.init();
      await harness.openAllBoxes();

      dashboardStore = DashboardStore();
      networkStore = NetworkStore();
      thumbnailService = SceneThumbnailService();

      GetIt.instance.registerSingleton<DashboardStore>(dashboardStore);
      GetIt.instance.registerSingleton<NetworkStore>(networkStore);
      GetIt.instance.registerSingleton<SceneThumbnailService>(thumbnailService);
    });

    tearDown(() async {
      await GetIt.instance.reset();
      await harness.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('SceneCustomization serializes and deserializes correctly', () {
      const customization = SceneCustomization(
        sceneName: 'Gaming',
        colorValue: 0xFFE53935,
        iconName: 'gamepad',
        customAlias: 'Live Gameplay',
      );

      final json = customization.toJson();
      expect(json['sceneName'], 'Gaming');
      expect(json['colorValue'], 0xFFE53935);
      expect(json['iconName'], 'gamepad');
      expect(json['customAlias'], 'Live Gameplay');

      final fromJson = SceneCustomization.fromJson(json);
      expect(fromJson.sceneName, 'Gaming');
      expect(fromJson.colorValue, 0xFFE53935);
      expect(fromJson.iconName, 'gamepad');
      expect(fromJson.customAlias, 'Live Gameplay');
      expect(fromJson.color, const Color(0xFFE53935));
      expect(fromJson.icon, CupertinoIcons.gamecontroller);
    });

    test('SceneCustomizationHelper saves and retrieves customizations', () async {
      expect(SceneCustomizationHelper.getCustomizations().isEmpty, isTrue);

      const custom1 = SceneCustomization(
        sceneName: 'Scene1',
        customAlias: 'Alias 1',
        colorValue: 0xFF1E88E5,
        iconName: 'camera',
      );

      await SceneCustomizationHelper.saveCustomization(custom1);

      final loaded = SceneCustomizationHelper.getCustomization('Scene1');
      expect(loaded, isNotNull);
      expect(loaded!.customAlias, 'Alias 1');
      expect(loaded.colorValue, 0xFF1E88E5);
      expect(loaded.iconName, 'camera');

      await SceneCustomizationHelper.deleteCustomization('Scene1');
      expect(SceneCustomizationHelper.getCustomization('Scene1'), isNull);
    });

    test('SceneCustomizationHelper manages custom scene order', () async {
      expect(SceneCustomizationHelper.getCustomOrder(), isEmpty);

      final customOrder = ['Scene B', 'Scene A', 'Scene C'];
      await SceneCustomizationHelper.saveCustomOrder(customOrder);

      expect(SceneCustomizationHelper.getCustomOrder(), equals(customOrder));

      await SceneCustomizationHelper.clearCustomOrder();
      expect(SceneCustomizationHelper.getCustomOrder(), isEmpty);
    });

    test('SceneCustomizationHelper manages grid columns and protection', () async {
      final box = Hive.box<dynamic>(HiveKeys.Settings.name);

      expect(SceneCustomizationHelper.getGridColumns(), 0);
      await box.put(SettingsKeys.SceneGridColumns.name, 4);
      expect(SceneCustomizationHelper.getGridColumns(), 4);

      expect(SceneCustomizationHelper.getSwitchProtection(), 'singleTap');
      await box.put(SettingsKeys.SceneSwitchProtection.name, 'doubleTap');
      expect(SceneCustomizationHelper.getSwitchProtection(), 'doubleTap');
    });
  });
}
