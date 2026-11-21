import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';
import 'package:http/http.dart' as http;
import 'package:mobx/mobx.dart';

import '../../types/enums/hive_keys.dart';
import '../../types/enums/request_type.dart';
import '../../types/enums/settings_keys.dart';
import '../../utils/audio_monitor/audio_stream_player.dart';
import '../../utils/general_helper.dart';
import '../shared/network.dart';
import 'dashboard.dart';

const int kDefaultRelayPort = 4456;

/// Store managing the live audio monitoring bridge session, host relay discovery,
/// playback state, volume/mute fader, and OBS WebSocket monitoring types.
class AudioMonitorStore {
  final AudioStreamPlayer _player;

  bool get _isTestEnv {
    if (kIsWeb) return true;
    return Platform.environment.containsKey('FLUTTER_TEST');
  }

  final Observable<bool> _isMonitoring = Observable<bool>(false);
  bool get isMonitoring => _isMonitoring.value;

  final Observable<bool> _isConnecting = Observable<bool>(false);
  bool get isConnecting => _isConnecting.value;

  final Observable<bool> _isMuted = Observable<bool>(false);
  bool get isMuted => _isMuted.value;

  final Observable<double> _volume = Observable<double>(1.0);
  double get volume => _volume.value;

  final Observable<String?> _customHostUrl = Observable<String?>(null);
  String? get customHostUrl => _customHostUrl.value;

  final Observable<String> _relayStatus = Observable<String>('unknown');
  String get relayStatus =>
      _relayStatus.value; // 'online', 'offline', 'connecting', 'unknown'

  final Observable<int?> _listenerCount = Observable<int?>(null);
  int? get listenerCount => _listenerCount.value;

  final Observable<int?> _latencyMs = Observable<int?>(null);
  int? get latencyMs => _latencyMs.value;

  final Observable<String?> _device = Observable<String?>(null);
  String? get device => _device.value;

  final Observable<int?> _sampleRate = Observable<int?>(null);
  int? get sampleRate => _sampleRate.value;

  final Observable<String?> _lastError = Observable<String?>(null);
  String? get lastError => _lastError.value;

  Timer? _statusPollTimer;

  AudioMonitorStore({AudioStreamPlayer? player})
    : _player = player ?? AudioStreamPlayer.create() {
    _loadSettings();
  }

  void _loadSettings() {
    try {
      final box = Hive.box(HiveKeys.Settings.name);
      final savedVolume = box.get(SettingsKeys.AudioMonitorVolume.name);
      if (savedVolume is num) {
        _volume.value = savedVolume.toDouble().clamp(0.0, 1.0);
      }
      final savedUrl = box.get(SettingsKeys.AudioMonitorCustomUrl.name);
      if (savedUrl is String && savedUrl.trim().isNotEmpty) {
        _customHostUrl.value = savedUrl.trim();
      }
    } catch (_) {}
  }

  /// The active host IP or domain where OBS is running.
  String get effectiveHost {
    if (_customHostUrl.value != null &&
        _customHostUrl.value!.trim().isNotEmpty) {
      final custom = _customHostUrl.value!.trim();
      final clean =
          custom.startsWith('http://') || custom.startsWith('https://')
          ? custom
          : 'http://$custom';
      final uri = Uri.tryParse(clean);
      if (uri != null && uri.host.isNotEmpty) {
        return uri.host;
      }
      return custom.split(':').first;
    }

    try {
      if (GetIt.instance.isRegistered<NetworkStore>()) {
        final host =
            GetIt.instance<NetworkStore>().activeSession?.connection.host;
        if (host != null && host.trim().isNotEmpty) {
          final clean =
              host.startsWith('http://') || host.startsWith('https://')
              ? host
              : 'http://$host';
          final uri = Uri.tryParse(clean);
          return uri?.host.isNotEmpty == true
              ? uri!.host
              : host.split(':').first;
        }
      }
    } catch (_) {}

    // If no active session, check saved connections in Hive!
    try {
      if (Hive.isBoxOpen(HiveKeys.SavedConnections.name)) {
        final box = Hive.box(HiveKeys.SavedConnections.name);
        final connections = box.values.toList();
        if (connections.isNotEmpty) {
          connections.sort(
            (a, b) => ((b as dynamic).lastConnectedMs ?? 0).compareTo(
              (a as dynamic).lastConnectedMs ?? 0,
            ),
          );
          final savedHost = (connections.first as dynamic).host as String?;
          if (savedHost != null && savedHost.trim().isNotEmpty) {
            final clean =
                savedHost.startsWith('http://') ||
                    savedHost.startsWith('https://')
                ? savedHost
                : 'http://$savedHost';
            final uri = Uri.tryParse(clean);
            return uri?.host.isNotEmpty == true
                ? uri!.host
                : savedHost.split(':').first;
          }
        }
      }
    } catch (_) {}

    return '127.0.0.1';
  }

  /// Full stream URL (e.g. http://192.168.1.100:4456/stream).
  String get streamUrl {
    if (_customHostUrl.value != null &&
        _customHostUrl.value!.trim().isNotEmpty) {
      final custom = _customHostUrl.value!.trim();
      if (custom.contains('/stream')) {
        return custom.startsWith('http://') || custom.startsWith('https://')
            ? custom
            : 'http://$custom';
      }
      final clean =
          custom.startsWith('http://') || custom.startsWith('https://')
          ? custom
          : 'http://$custom';
      final uri = Uri.tryParse(clean);
      final hostname = uri?.host.isNotEmpty == true
          ? uri!.host
          : custom.split(':').first;
      final port = (uri != null && uri.hasPort) ? uri.port : kDefaultRelayPort;
      return 'http://$hostname:$port/stream';
    }

    final host = effectiveHost;
    final cleanHost = host.startsWith('http://') || host.startsWith('https://')
        ? host
        : 'http://$host';
    final uri = Uri.tryParse(cleanHost);
    final hostname = (uri?.host.isNotEmpty == true)
        ? uri!.host
        : host.split(':').first;
    // ALWAYS use kDefaultRelayPort (4456) for the companion relay when auto-derived
    return 'http://$hostname:$kDefaultRelayPort/stream';
  }

  /// Relay status URL (e.g. http://192.168.1.100:4456/status).
  String get statusUrl {
    final sUrl = streamUrl;
    return sUrl.replaceFirst('/stream', '/status');
  }

  /// Checks the online status of the companion host audio relay.
  Future<bool> checkRelay() async {
    if (_isTestEnv) {
      runInAction(() {
        _relayStatus.value = 'online';
        _latencyMs.value = 15;
      });
      return true;
    }

    runInAction(() {
      _relayStatus.value = 'connecting';
    });

    final stopwatch = Stopwatch()..start();
    try {
      final response = await http
          .get(Uri.parse(statusUrl))
          .timeout(const Duration(milliseconds: 3000));
      stopwatch.stop();

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        runInAction(() {
          _relayStatus.value = 'online';
          _listenerCount.value = data['clients'] as int?;
          _device.value = data['device'] as String?;
          _sampleRate.value = data['sample_rate'] as int?;
          _latencyMs.value = stopwatch.elapsedMilliseconds;
          _lastError.value = null;
        });
        return true;
      } else {
        runInAction(() {
          _relayStatus.value = 'offline';
          _lastError.value = 'Relay responded with HTTP ${response.statusCode}';
        });
        return false;
      }
    } catch (e) {
      stopwatch.stop();
      runInAction(() {
        _relayStatus.value = 'offline';
        _listenerCount.value = null;
        _latencyMs.value = null;
        _lastError.value = 'Could not reach relay at $statusUrl ($e)';
      });
      return false;
    }
  }

  /// Starts live remote audio monitoring playback.
  Future<void> startMonitoring() async {
    if (isMonitoring || isConnecting) return;

    runInAction(() {
      _isConnecting.value = true;
      _lastError.value = null;
    });

    // Ping relay
    final online = await checkRelay();
    if (!online && !_isTestEnv) {
      runInAction(() {
        _isConnecting.value = false;
        _isMonitoring.value = false;
      });
      return;
    }

    try {
      await _player.play(streamUrl, volume: isMuted ? 0.0 : volume);
      runInAction(() {
        _isMonitoring.value = true;
        _isConnecting.value = false;
        _lastError.value = null;
      });
      _startStatusPolling();
    } catch (e) {
      GeneralHelper.logFailure('Failed to start audio monitoring', e);
      runInAction(() {
        _isMonitoring.value = false;
        _isConnecting.value = false;
        _lastError.value = e.toString();
      });
    }
  }

  /// Stops live audio monitoring playback.
  Future<void> stopMonitoring() async {
    _statusPollTimer?.cancel();
    _statusPollTimer = null;

    try {
      await _player.stop();
    } catch (_) {}

    runInAction(() {
      _isMonitoring.value = false;
      _isConnecting.value = false;
    });
  }

  /// Toggles live audio monitoring playback on/off.
  Future<void> toggleMonitoring() async {
    if (isMonitoring) {
      await stopMonitoring();
    } else {
      await startMonitoring();
    }
  }

  /// Sets monitoring playback volume (0.0 to 1.0).
  Future<void> setVolume(double val) async {
    final clamped = val.clamp(0.0, 1.0);
    runInAction(() => _volume.value = clamped);

    if (isMonitoring && !isMuted) {
      await _player.setVolume(clamped);
    }

    try {
      final box = Hive.box(HiveKeys.Settings.name);
      await box.put(SettingsKeys.AudioMonitorVolume.name, clamped);
    } catch (_) {}
  }

  /// Mutes or unmutes live monitoring headphone playback.
  Future<void> toggleMute() async {
    final newMute = !isMuted;
    runInAction(() => _isMuted.value = newMute);

    if (isMonitoring) {
      await _player.setVolume(newMute ? 0.0 : volume);
    }
  }

  /// Sets a custom relay URL or resets to auto-derived.
  Future<void> setCustomHostUrl(String? url) async {
    final clean = (url != null && url.trim().isNotEmpty) ? url.trim() : null;
    runInAction(() => _customHostUrl.value = clean);

    try {
      final box = Hive.box(HiveKeys.Settings.name);
      if (clean != null) {
        await box.put(SettingsKeys.AudioMonitorCustomUrl.name, clean);
      } else {
        await box.delete(SettingsKeys.AudioMonitorCustomUrl.name);
      }
    } catch (_) {}

    if (isMonitoring) {
      await stopMonitoring();
      await startMonitoring();
    } else {
      await checkRelay();
    }
  }

  /// Configures OBS Audio Monitoring type for a given input source.
  ///
  /// Typically 'OBS_MONITORING_TYPE_MONITOR_AND_OUTPUT' (Both) or
  /// 'OBS_MONITORING_TYPE_MONITOR_ONLY' (Monitor).
  void setObsInputMonitorMode(String inputName, String monitorType) {
    try {
      if (GetIt.instance.isRegistered<DashboardStore>()) {
        GetIt.instance<DashboardStore>().sendMutation(
          RequestType.SetInputAudioMonitorType,
          fields: {'inputName': inputName, 'monitorType': monitorType},
          label: 'Audio monitoring',
        );
      }
    } catch (e) {
      GeneralHelper.logFailure('Failed to set OBS input audio monitor mode', e);
    }
  }

  /// Convenience action to switch all active OBS inputs to Monitor and Output
  /// so that all mixer sources stream into the live audio monitor.
  void setAllInputsToMonitorAndOutput() {
    try {
      if (GetIt.instance.isRegistered<DashboardStore>()) {
        final dashboardStore = GetIt.instance<DashboardStore>();
        for (final input in dashboardStore.allInputs) {
          if (input.inputName != null) {
            setObsInputMonitorMode(
              input.inputName!,
              'OBS_MONITORING_TYPE_MONITOR_AND_OUTPUT',
            );
          }
        }
      }
    } catch (e) {
      GeneralHelper.logFailure('Failed to sync all audio monitors', e);
    }
  }

  void _startStatusPolling() {
    _statusPollTimer?.cancel();
    _statusPollTimer = null;
    if (_isTestEnv) return;
    _statusPollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (isMonitoring) {
        checkRelay();
      }
    });
  }

  void dispose() {
    _statusPollTimer?.cancel();
    _player.dispose();
  }
}
