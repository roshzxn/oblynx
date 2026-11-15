import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import '../stores/views/dashboard.dart';
import '../types/enums/request_type.dart';
import '../utils/stream_marker_helper.dart';
import 'scene_customization.dart';

enum MacroType {
  hotkey,
  media,
  sourceVisibility,
  screenshot,
  studioMode,
  marker,
}

class MacroAction {
  final String id;
  final String title;
  final String iconKey;
  final int colorValue;
  final MacroType type;
  final Map<String, dynamic> payload;

  MacroAction({
    required this.id,
    required this.title,
    required this.iconKey,
    required this.colorValue,
    required this.type,
    this.payload = const {},
  });

  IconData get iconData => sceneIconFromName(iconKey) ?? CupertinoIcons.bolt_fill;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'iconKey': iconKey,
      'colorValue': colorValue,
      'type': type.name,
      'payload': payload,
    };
  }

  factory MacroAction.fromMap(Map<String, dynamic> map) {
    return MacroAction(
      id: map['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: map['title'] as String? ?? 'Action',
      iconKey: map['iconKey'] as String? ?? 'star',
      colorValue: map['colorValue'] as int? ?? 0xFF2196F3,
      type: MacroType.values.firstWhere(
        (t) => t.name == map['type'],
        orElse: () => MacroType.hotkey,
      ),
      payload: map['payload'] != null ? Map<String, dynamic>.from(map['payload'] as Map) : {},
    );
  }

  String toJson() => jsonEncode(toMap());
  factory MacroAction.fromJson(String source) => MacroAction.fromMap(jsonDecode(source) as Map<String, dynamic>);

  Future<void> execute(DashboardStore dashboardStore) async {
    HapticFeedback.mediumImpact();
    switch (type) {
      case MacroType.hotkey:
        final hotkeyName = payload['hotkeyName'] as String?;
        if (hotkeyName != null && hotkeyName.isNotEmpty) {
          dashboardStore.sendMutation(
            RequestType.TriggerHotkeyByName,
            fields: {'hotkeyName': hotkeyName},
            label: 'Hotkey: $title',
          );
        }
        break;

      case MacroType.media:
        final inputName = payload['inputName'] as String?;
        final mediaAction = payload['mediaAction'] as String? ?? 'OBS_WEBSOCKET_MEDIA_INPUT_ACTION_RESTART';
        if (inputName != null && inputName.isNotEmpty) {
          dashboardStore.sendMutation(
            RequestType.TriggerMediaInputAction,
            fields: {
              'inputName': inputName,
              'mediaAction': mediaAction,
            },
            label: 'Media: $title',
          );
        }
        break;

      case MacroType.sourceVisibility:
        final sceneName = payload['sceneName'] as String? ?? dashboardStore.activeSceneName;
        final sceneItemId = payload['sceneItemId'] as int?;
        final enabled = payload['enabled'] as bool? ?? true;
        if (sceneName != null && sceneItemId != null) {
          dashboardStore.sendMutation(
            RequestType.SetSceneItemEnabled,
            fields: {
              'sceneName': sceneName,
              'sceneItemId': sceneItemId,
              'sceneItemEnabled': enabled,
            },
            label: 'Visibility: $title',
          );
        }
        break;

      case MacroType.screenshot:
        final scene = dashboardStore.activeSceneName;
        if (scene != null) {
          dashboardStore.sendMutation(
            RequestType.SaveSourceScreenshot,
            fields: {
              'sourceName': scene,
              'imageFilePath': dashboardStore.screenshotPath,
              'imageFormat': dashboardStore.previewFileFormat,
              'imageCompressionQuality': -1,
            },
            label: 'Screenshot: $title',
          );
        }
        break;

      case MacroType.studioMode:
        dashboardStore.sendMutation(
          RequestType.SetStudioModeEnabled,
          fields: {'studioModeEnabled': !dashboardStore.studioMode},
          label: 'Toggle Studio Mode',
        );
        break;

      case MacroType.marker:
        final tag = payload['tag'] as String? ?? 'Highlight';
        await StreamMarkerHelper.dropMarker(tag: tag, note: title);
        break;
    }
  }
}
