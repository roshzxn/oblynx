import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import '../../../stores/views/dashboard.dart';
import '../../../types/enums/request_type.dart';

/// Human label of an OBS hotkey name (`OBSBasic.StartStreaming` ->
/// `StartStreaming`) - same split the hotkey list shows as the title
String hotkeyDisplayName(String hotkeyName) => hotkeyName.contains('.')
    ? hotkeyName.split('.').sublist(1).join()
    : hotkeyName;

/// Fires an OBS hotkey right away with tactile feedback.
/// Instant execution without intrusive popup overlays.
Future<void> triggerHotkey(BuildContext context, String hotkeyName) async {
  HapticFeedback.lightImpact();

  await GetIt.instance<DashboardStore>().sendMutation(
    RequestType.TriggerHotkeyByName,
    fields: {'hotkeyName': hotkeyName},
    label: 'Hotkey "${hotkeyDisplayName(hotkeyName)}"',
  );
}
