import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Platform helper for managing display refresh rates (e.g. 90Hz / 120Hz / 144Hz).
abstract class DisplayHelper {
  static const MethodChannel _channel = MethodChannel('com.oblynx.app/display');

  /// Requests the device to switch to its highest native refresh rate (if [enabled] is true)
  /// or reset to the standard 60Hz display mode (if [enabled] is false).
  static Future<bool> setHighRefreshRate(bool enabled) async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      final res = await _channel.invokeMethod<bool>('setHighRefreshRate', {
        'enabled': enabled,
      });
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Returns information about the current and supported refresh rates from the platform.
  static Future<Map<String, dynamic>?> getRefreshRateInfo() async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'getRefreshRateInfo',
      );
      return res;
    } catch (_) {
      return null;
    }
  }
}
