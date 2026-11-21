import 'package:hive_ce/hive.dart';
import '../models/scene_customization.dart';
import '../types/enums/hive_keys.dart';
import '../types/enums/settings_keys.dart';

class SceneCustomizationHelper {
  /// Load all customizations as a map keyed by sceneName
  static Map<String, SceneCustomization> getCustomizations() {
    try {
      final box = Hive.box<dynamic>(HiveKeys.Settings.name);
      final rawMap = box.get(SettingsKeys.SceneCustomizations.name);
      if (rawMap is Map) {
        final Map<String, SceneCustomization> result = {};
        rawMap.forEach((key, value) {
          if (value is Map) {
            result[key.toString()] = SceneCustomization.fromJson(value);
          }
        });
        return result;
      }
    } catch (_) {}
    return {};
  }

  /// Get customization for a specific scene
  static SceneCustomization? getCustomization(String sceneName) {
    return getCustomizations()[sceneName];
  }

  /// Save or update a customization for a specific scene
  static Future<void> saveCustomization(
    SceneCustomization customization,
  ) async {
    final box = Hive.box<dynamic>(HiveKeys.Settings.name);
    final current = Map<String, dynamic>.from(
      (box.get(SettingsKeys.SceneCustomizations.name) as Map?) ?? {},
    );
    current[customization.sceneName] = customization.toJson();
    await box.put(SettingsKeys.SceneCustomizations.name, current);
  }

  /// Delete customization for a specific scene
  static Future<void> deleteCustomization(String sceneName) async {
    final box = Hive.box<dynamic>(HiveKeys.Settings.name);
    final current = Map<String, dynamic>.from(
      (box.get(SettingsKeys.SceneCustomizations.name) as Map?) ?? {},
    );
    if (current.containsKey(sceneName)) {
      current.remove(sceneName);
      await box.put(SettingsKeys.SceneCustomizations.name, current);
    }
  }

  /// Get custom order of scene names
  static List<String> getCustomOrder() {
    try {
      final box = Hive.box<dynamic>(HiveKeys.Settings.name);
      final rawList = box.get(SettingsKeys.SceneCustomOrder.name);
      if (rawList is List) {
        return rawList.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return [];
  }

  /// Save custom order of scene names
  static Future<void> saveCustomOrder(List<String> order) async {
    final box = Hive.box<dynamic>(HiveKeys.Settings.name);
    await box.put(SettingsKeys.SceneCustomOrder.name, order);
  }

  /// Clear custom order
  static Future<void> clearCustomOrder() async {
    final box = Hive.box<dynamic>(HiveKeys.Settings.name);
    await box.delete(SettingsKeys.SceneCustomOrder.name);
  }

  /// Get configured columns count (0 = auto)
  static int getGridColumns() {
    final box = Hive.box<dynamic>(HiveKeys.Settings.name);
    return box.get(SettingsKeys.SceneGridColumns.name, defaultValue: 0) as int;
  }

  /// Get switch protection mode ('singleTap', 'doubleTap', 'longPress', 'confirm')
  static String getSwitchProtection() {
    final box = Hive.box<dynamic>(HiveKeys.Settings.name);
    return box.get(
          SettingsKeys.SceneSwitchProtection.name,
          defaultValue: 'singleTap',
        )
        as String;
  }

  /// Whether scene thumbnails are enabled
  static bool areThumbnailsEnabled() {
    final box = Hive.box<dynamic>(HiveKeys.Settings.name);
    return box.get(SettingsKeys.SceneThumbnailsEnabled.name, defaultValue: true)
        as bool;
  }

  /// Whether landscape multi-view is enabled
  static bool isLandscapeMultiViewEnabled() {
    final box = Hive.box<dynamic>(HiveKeys.Settings.name);
    return box.get(
          SettingsKeys.SceneLandscapeMultiView.name,
          defaultValue: true,
        )
        as bool;
  }
}
