import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:get_it/get_it.dart';
import 'package:mobx/mobx.dart';
import '../../types/enums/request_type.dart';
import '../../utils/network_helper.dart';
import '../../utils/scene_customization_helper.dart';
import '../shared/network.dart';
import 'dashboard.dart';

class SceneThumbnailService {
  final ObservableMap<String, Uint8List> thumbnails = ObservableMap();

  List<String> _sceneNames = [];
  Timer? _pollingTimer;
  bool _inFlight = false;
  DateTime? _requestStartTime;
  int _roundRobinIndex = 0;
  int _cycleTick = 0;

  bool get isRunning => _pollingTimer != null && _pollingTimer!.isActive;

  /// Start or restart high-FPS thumbnail polling for the provided list of scenes
  void start(List<String> scenes) {
    _sceneNames = List.from(scenes);
    if (!isRunning) {
      // High-FPS 55ms loop (~18 requests/sec)
      _pollingTimer = Timer.periodic(
        const Duration(milliseconds: 55),
        (_) => _tick(),
      );
    }
  }

  /// Update the active list of visible scenes
  void updateScenes(List<String> scenes) {
    _sceneNames = List.from(scenes);
  }

  /// Stop polling
  void stop() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _inFlight = false;
    _requestStartTime = null;
  }

  /// Clear all cached thumbnails
  void clear() {
    stop();
    thumbnails.clear();
  }

  Future<void> _tick() async {
    // Watchdog: If an in-flight request hangs longer than 250ms, unblock
    if (_inFlight) {
      if (_requestStartTime != null &&
          DateTime.now().difference(_requestStartTime!).inMilliseconds > 250) {
        _inFlight = false;
      } else {
        return;
      }
    }

    if (_sceneNames.isEmpty) return;

    if (!SceneCustomizationHelper.areThumbnailsEnabled()) {
      return;
    }

    final networkStore = GetIt.instance<NetworkStore>();
    final socket = networkStore.activeSession?.socket;
    if (socket == null) return;

    final dashboardStore = GetIt.instance<DashboardStore>();

    final activeScene = dashboardStore.activeSceneName;
    final studioPreview = dashboardStore.studioModePreviewSceneName;
    final isStudioMode =
        dashboardStore.studioMode &&
        studioPreview != null &&
        studioPreview != activeScene;

    // Dual-speed priority scheduling:
    // When in normal mode: 2 out of every 3 frames refresh the live program scene (~12-15 FPS)
    // When in studio mode: alternate Program -> Preview -> Background
    String targetScene;
    _cycleTick = (_cycleTick + 1) % 3;

    if (isStudioMode) {
      if (_cycleTick == 0 &&
          activeScene != null &&
          _sceneNames.contains(activeScene)) {
        targetScene = activeScene;
      } else if (_cycleTick == 1 && _sceneNames.contains(studioPreview)) {
        targetScene = studioPreview;
      } else {
        targetScene = _getNextBackgroundScene(activeScene, studioPreview);
      }
    } else {
      if (_cycleTick != 2 &&
          activeScene != null &&
          _sceneNames.contains(activeScene)) {
        // Ticks 0 and 1 -> Active Program scene
        targetScene = activeScene;
      } else {
        // Tick 2 -> Background scenes round-robin
        targetScene = _getNextBackgroundScene(activeScene, null);
      }
    }

    _inFlight = true;
    _requestStartTime = DateTime.now();

    try {
      // 192x108 @ quality 25 yields ~3.5 KB JPEG payloads that OBS encodes in <1.5ms
      final ack = await NetworkHelper.makeScopedRequest(
        socket,
        RequestType.GetSourceScreenshot,
        {
          'sourceName': targetScene,
          'imageFormat': 'jpeg',
          'imageWidth': 192,
          'imageHeight': 108,
          'imageCompressionQuality': 25,
        },
      );

      if (ack.failureKind == null && ack.responseData != null) {
        final raw = ack.responseData!['imageData'] as String?;
        if (raw != null && raw.isNotEmpty) {
          final base64Part = raw.contains(',') ? raw.split(',')[1] : raw;
          final bytes = base64Decode(base64Part);
          thumbnails[targetScene] = bytes;
        }
      }
    } catch (_) {
      // Silently catch network or decoding failures for thumbnails
    } finally {
      _inFlight = false;
      _requestStartTime = null;
    }
  }

  String _getNextBackgroundScene(String? active, String? preview) {
    if (_sceneNames.isEmpty) return active ?? '';
    if (_roundRobinIndex >= _sceneNames.length) {
      _roundRobinIndex = 0;
    }

    // Try finding next scene that isn't the active or preview scene
    for (int i = 0; i < _sceneNames.length; i++) {
      final candidate = _sceneNames[_roundRobinIndex];
      _roundRobinIndex = (_roundRobinIndex + 1) % _sceneNames.length;
      if (candidate != active && candidate != preview) {
        return candidate;
      }
    }

    return _sceneNames[_roundRobinIndex];
  }
}
