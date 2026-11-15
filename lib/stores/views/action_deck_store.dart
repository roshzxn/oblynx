import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';
import 'package:mobx/mobx.dart';
import '../../models/macro_action.dart';
import '../../types/enums/hive_keys.dart';
import '../../types/enums/settings_keys.dart';
import 'dashboard.dart';

class ActionDeckStore {
  final ObservableList<MacroAction> actions = ObservableList<MacroAction>();

  ActionDeckStore() {
    loadActions();
  }

  void loadActions() {
    final box = Hive.box(HiveKeys.Settings.name);
    final rawList = box.get(
      SettingsKeys.CustomMacroActions.name,
      defaultValue: <dynamic>[],
    ) as List;

    actions.clear();

    if (rawList.isEmpty) {
      final defaults = [
        MacroAction(
          id: 'def_1',
          title: 'Screenshot',
          iconKey: 'camera',
          colorValue: 0xFF2196F3, // Blue
          type: MacroType.screenshot,
        ),
        MacroAction(
          id: 'def_2',
          title: 'Highlight',
          iconKey: 'bookmark',
          colorValue: 0xFFFFB300, // Amber
          type: MacroType.marker,
          payload: {'tag': 'Highlight'},
        ),
        MacroAction(
          id: 'def_3',
          title: 'Studio Mode',
          iconKey: 'layers',
          colorValue: 0xFF9C27B0, // Purple
          type: MacroType.studioMode,
        ),
        MacroAction(
          id: 'def_4',
          title: 'Mute Mic',
          iconKey: 'mic',
          colorValue: 0xFFF44336, // Red
          type: MacroType.hotkey,
          payload: {'hotkeyName': 'OBSBasic.MuteMic'},
        ),
        MacroAction(
          id: 'def_5',
          title: 'Play Music',
          iconKey: 'music',
          colorValue: 0xFF4CAF50, // Green
          type: MacroType.media,
          payload: {
            'inputName': 'Music',
            'mediaAction': 'OBS_WEBSOCKET_MEDIA_INPUT_ACTION_RESTART',
          },
        ),
        MacroAction(
          id: 'def_6',
          title: 'Funny Clip',
          iconKey: 'star',
          colorValue: 0xFFFF9800, // Orange
          type: MacroType.marker,
          payload: {'tag': 'Funny'},
        ),
      ];
      actions.addAll(defaults);
      saveActions();
    } else {
      for (final item in rawList) {
        try {
          if (item is String) {
            actions.add(MacroAction.fromJson(item));
          } else if (item is Map) {
            actions.add(MacroAction.fromMap(Map<String, dynamic>.from(item)));
          }
        } catch (_) {}
      }
    }
  }

  Future<void> saveActions() async {
    final box = Hive.box(HiveKeys.Settings.name);
    final list = actions.map((a) => a.toJson()).toList();
    await box.put(SettingsKeys.CustomMacroActions.name, list);
  }

  Future<void> addAction(MacroAction action) async {
    actions.add(action);
    await saveActions();
  }

  Future<void> removeAction(String id) async {
    actions.removeWhere((a) => a.id == id);
    await saveActions();
  }

  Future<void> triggerAction(MacroAction action) async {
    final dashboardStore = GetIt.instance<DashboardStore>();
    await action.execute(dashboardStore);
  }
}
