import 'dart:async';
import 'package:flutter/services.dart';
import 'package:hive_ce/hive.dart';
import 'package:mobx/mobx.dart';
import '../../types/classes/stream/events/input_volume_meters.dart';
import '../../types/enums/hive_keys.dart';
import '../../types/enums/settings_keys.dart';

enum IncidentType { audioClipping, networkCongestion, encoderLag, lowDiskSpace }

enum IncidentSeverity { warning, critical }

class StreamHealthIncident {
  final String id;
  final IncidentType type;
  final IncidentSeverity severity;
  final String title;
  final String message;
  final String recommendation;
  final DateTime timestamp;

  StreamHealthIncident({
    required this.id,
    required this.type,
    required this.severity,
    required this.title,
    required this.message,
    required this.recommendation,
    required this.timestamp,
  });
}

class StreamHealthAlerterService {
  final ObservableList<StreamHealthIncident> activeIncidents =
      ObservableList<StreamHealthIncident>();

  final Map<IncidentType, DateTime> _lastAlertTimes = {};

  int _lastRenderSkippedFrames = -1;
  int _lastOutputSkippedFrames = -1;
  int _lastStreamSkippedFrames = -1;

  static const Duration _cooldownDuration = Duration(seconds: 8);

  bool get hasActiveAlerts => activeIncidents.isNotEmpty;

  IncidentSeverity get highestSeverity {
    if (activeIncidents.any((i) => i.severity == IncidentSeverity.critical)) {
      return IncidentSeverity.critical;
    }
    return IncidentSeverity.warning;
  }

  // --- Settings Getters & Setters ---

  bool get audioClippingEnabled {
    final box = Hive.box(HiveKeys.Settings.name);
    return box.get(
          SettingsKeys.StreamAlertAudioClipping.name,
          defaultValue: true,
        )
        as bool;
  }

  set audioClippingEnabled(bool val) {
    Hive.box(
      HiveKeys.Settings.name,
    ).put(SettingsKeys.StreamAlertAudioClipping.name, val);
  }

  bool get networkCongestionEnabled {
    final box = Hive.box(HiveKeys.Settings.name);
    return box.get(
          SettingsKeys.StreamAlertNetworkCongestion.name,
          defaultValue: true,
        )
        as bool;
  }

  set networkCongestionEnabled(bool val) {
    Hive.box(
      HiveKeys.Settings.name,
    ).put(SettingsKeys.StreamAlertNetworkCongestion.name, val);
  }

  bool get encoderLagEnabled {
    final box = Hive.box(HiveKeys.Settings.name);
    return box.get(SettingsKeys.StreamAlertEncoderLag.name, defaultValue: true)
        as bool;
  }

  set encoderLagEnabled(bool val) {
    Hive.box(
      HiveKeys.Settings.name,
    ).put(SettingsKeys.StreamAlertEncoderLag.name, val);
  }

  bool get lowDiskSpaceEnabled {
    final box = Hive.box(HiveKeys.Settings.name);
    return box.get(
          SettingsKeys.StreamAlertLowDiskSpace.name,
          defaultValue: true,
        )
        as bool;
  }

  set lowDiskSpaceEnabled(bool val) {
    Hive.box(
      HiveKeys.Settings.name,
    ).put(SettingsKeys.StreamAlertLowDiskSpace.name, val);
  }

  bool get hapticsEnabled {
    final box = Hive.box(HiveKeys.Settings.name);
    return box.get(SettingsKeys.StreamAlertHaptics.name, defaultValue: true)
        as bool;
  }

  set hapticsEnabled(bool val) {
    Hive.box(
      HiveKeys.Settings.name,
    ).put(SettingsKeys.StreamAlertHaptics.name, val);
  }

  // --- Checkers ---

  void checkAudioLevels(List<InputLevel> inputs) {
    if (!audioClippingEnabled) return;

    for (final input in inputs) {
      if (input.inputLevelsMul == null || input.inputLevelsMul!.isEmpty)
        continue;

      bool isClipping = false;
      for (final channel in input.inputLevelsMul!) {
        // Multiplier >= 0.98 is ~0 dB / clipping zone
        if ((channel.current ?? 0) >= 0.98 || (channel.average ?? 0) >= 0.96) {
          isClipping = true;
          break;
        }
      }

      if (isClipping) {
        final name = input.inputName ?? 'Audio Source';
        _fireIncident(
          StreamHealthIncident(
            id: 'audio_${DateTime.now().millisecondsSinceEpoch}',
            type: IncidentType.audioClipping,
            severity: IncidentSeverity.warning,
            title: 'Audio Clipping',
            message: '$name is peaking into distortion (&ge; 0 dB)',
            recommendation:
                'Lower the volume slider or turn down your microphone gain in OBS.',
            timestamp: DateTime.now(),
          ),
        );
        break; // Alert once per cycle across audio inputs
      }
    }
  }

  void checkStats({
    required double availableDiskSpaceMB,
    required int renderSkippedFrames,
    required int outputSkippedFrames,
    int? streamSkippedFrames,
    double? outputCongestion,
    required bool isLive,
    required bool isRecording,
  }) {
    // 1. Network Congestion & Dropped Frames (While Live)
    if (networkCongestionEnabled && isLive) {
      bool networkAlert = false;
      String netMsg = '';

      if (outputCongestion != null && outputCongestion > 0.08) {
        networkAlert = true;
        netMsg = 'Output congestion is ${(outputCongestion * 100).toInt()}%!';
      }

      if (streamSkippedFrames != null && _lastStreamSkippedFrames != -1) {
        final delta = streamSkippedFrames - _lastStreamSkippedFrames;
        if (delta > 3) {
          networkAlert = true;
          netMsg = 'Dropped $delta frames due to upstream network congestion.';
        }
      }
      if (streamSkippedFrames != null) {
        _lastStreamSkippedFrames = streamSkippedFrames;
      }

      if (networkAlert) {
        _fireIncident(
          StreamHealthIncident(
            id: 'net_${DateTime.now().millisecondsSinceEpoch}',
            type: IncidentType.networkCongestion,
            severity: IncidentSeverity.critical,
            title: 'Network Dropping Frames',
            message: netMsg,
            recommendation:
                'Lower your streaming bitrate or check your internet connection.',
            timestamp: DateTime.now(),
          ),
        );
      }
    }

    // 2. Encoder / GPU Rendering Lag
    if (encoderLagEnabled) {
      if (_lastRenderSkippedFrames != -1 && _lastOutputSkippedFrames != -1) {
        final renderDelta = renderSkippedFrames - _lastRenderSkippedFrames;
        final outputDelta = outputSkippedFrames - _lastOutputSkippedFrames;

        if (renderDelta >= 10) {
          _fireIncident(
            StreamHealthIncident(
              id: 'gpu_${DateTime.now().millisecondsSinceEpoch}',
              type: IncidentType.encoderLag,
              severity: IncidentSeverity.warning,
              title: 'GPU Rendering Lag',
              message: 'GPU skipped $renderDelta frames rendering scenes.',
              recommendation:
                  'Cap game frame rate or lower canvas resolution / GPU intensive filters.',
              timestamp: DateTime.now(),
            ),
          );
        } else if (outputDelta >= 10) {
          _fireIncident(
            StreamHealthIncident(
              id: 'enc_${DateTime.now().millisecondsSinceEpoch}',
              type: IncidentType.encoderLag,
              severity: IncidentSeverity.warning,
              title: 'Encoder Overload',
              message:
                  'Video encoder skipped $outputDelta frames encoding video.',
              recommendation:
                  'Switch to a faster NVENC/CPU encoder preset or reduce output resolution.',
              timestamp: DateTime.now(),
            ),
          );
        }
      }
      _lastRenderSkippedFrames = renderSkippedFrames;
      _lastOutputSkippedFrames = outputSkippedFrames;
    }

    // 3. Low Storage Space (While Recording)
    if (lowDiskSpaceEnabled && isRecording) {
      // Alert when available disk space is under 2048 MB (2 GB)
      if (availableDiskSpaceMB < 2048.0) {
        final freeGB = (availableDiskSpaceMB / 1024.0).toStringAsFixed(1);
        _fireIncident(
          StreamHealthIncident(
            id: 'disk_${DateTime.now().millisecondsSinceEpoch}',
            type: IncidentType.lowDiskSpace,
            severity: IncidentSeverity.critical,
            title: 'Low Recording Storage',
            message: 'Only $freeGB GB remaining on the recording drive!',
            recommendation:
                'Free up disk space on the recording drive or split the recording file.',
            timestamp: DateTime.now(),
          ),
        );
      }
    }
  }

  // --- Alert Firing & Haptics ---

  void _fireIncident(StreamHealthIncident incident) {
    final now = DateTime.now();
    final lastTime = _lastAlertTimes[incident.type];

    if (lastTime != null && now.difference(lastTime) < _cooldownDuration) {
      return; // Suppress alert during cooldown
    }

    _lastAlertTimes[incident.type] = now;

    // Update or add incident in the list (replace older incident of same type)
    activeIncidents.removeWhere((i) => i.type == incident.type);
    activeIncidents.insert(0, incident);

    // Keep max 10 recent incidents
    if (activeIncidents.length > 10) {
      activeIncidents.removeRange(10, activeIncidents.length);
    }

    // Trigger distinctive haptic patterns
    if (hapticsEnabled) {
      _playHapticPattern(incident.type, incident.severity);
    }
  }

  void _playHapticPattern(IncidentType type, IncidentSeverity severity) {
    switch (type) {
      case IncidentType.audioClipping:
        // Double-tap alert
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 100), () {
          HapticFeedback.mediumImpact();
        });
        break;

      case IncidentType.networkCongestion:
        // Rapid triple pulse for critical dropped frames
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 100), () {
          HapticFeedback.heavyImpact();
          Future.delayed(const Duration(milliseconds: 100), () {
            HapticFeedback.heavyImpact();
          });
        });
        break;

      case IncidentType.encoderLag:
        // Heavy buzz
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 150), () {
          HapticFeedback.heavyImpact();
        });
        break;

      case IncidentType.lowDiskSpace:
        // Warning double pulse
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 120), () {
          HapticFeedback.heavyImpact();
        });
        break;
    }
  }

  void testHapticPattern(IncidentType type) {
    _playHapticPattern(type, IncidentSeverity.warning);
  }

  void dismissIncident(String id) {
    activeIncidents.removeWhere((i) => i.id == id);
  }

  void clearAll() {
    activeIncidents.clear();
  }
}
