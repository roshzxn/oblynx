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
    final rawList =
        box.get(SettingsKeys.CustomMacroActions.name, defaultValue: <dynamic>[])
            as List;

    actions.clear();

    if (rawList.isEmpty) {
      final defaults = [
        MacroAction(
          id: 'def_rec',
          title: 'Record',
          iconKey: 'record',
          colorValue: 0xFFE53935, // Red
          type: MacroType.recordToggle,
        ),
        MacroAction(
          id: 'def_stream',
          title: 'Stream',
          iconKey: 'broadcast',
          colorValue: 0xFF43A047, // Green
          type: MacroType.streamToggle,
        ),
        MacroAction(
          id: 'def_mute',
          title: 'Mute Mic',
          iconKey: 'mic',
          colorValue: 0xFFFF9800, // Orange
          type: MacroType.muteToggle,
        ),
        MacroAction(
          id: 'def_trans',
          title: 'Transition',
          iconKey: 'play',
          colorValue: 0xFF8E24AA, // Purple
          type: MacroType.transition,
        ),
        MacroAction(
          id: 'def_snap',
          title: 'Screenshot',
          iconKey: 'camera',
          colorValue: 0xFF1E88E5, // Blue
          type: MacroType.screenshot,
        ),
        MacroAction(
          id: 'def_marker',
          title: 'Highlight',
          iconKey: 'bookmark',
          colorValue: 0xFFFFB300, // Amber
          type: MacroType.marker,
          payload: {'tag': 'Highlight'},
        ),
      ];
      actions.addAll(defaults);
      saveActions();
    } else {
      for (final item in rawList) {
        try {
          MacroAction? action;
          if (item is String) {
            action = MacroAction.fromJson(item);
          } else if (item is Map) {
            action = MacroAction.fromMap(Map<String, dynamic>.from(item));
          }
          if (action != null) {
            // Auto-heal legacy non-functional hotkey to native muteToggle
            if (action.type == MacroType.hotkey &&
                action.payload['hotkeyName'] == 'OBSBasic.MuteMic') {
              action = MacroAction(
                id: action.id,
                title: action.title,
                iconKey: 'mic',
                colorValue: action.colorValue,
                type: MacroType.muteToggle,
              );
            }
            actions.add(action);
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
