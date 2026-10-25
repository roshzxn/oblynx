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
  int _roundRobinIndex = 0;
  int _tickCount = 0;

  bool get isRunning => _pollingTimer != null && _pollingTimer!.isActive;

  /// Start or restart thumbnail polling for the provided list of scenes
  void start(List<String> scenes) {
    _sceneNames = List.from(scenes);
    if (!isRunning) {
      // Poll every 300ms round-robin
      _pollingTimer = Timer.periodic(
        const Duration(milliseconds: 300),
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
  }

  /// Clear all cached thumbnails
  void clear() {
    stop();
    thumbnails.clear();
  }

  Future<void> _tick() async {
    if (_inFlight || _sceneNames.isEmpty) return;

    if (!SceneCustomizationHelper.areThumbnailsEnabled()) {
      return;
    }

    final networkStore = GetIt.instance<NetworkStore>();
    final socket = networkStore.activeSession?.socket;
    if (socket == null) return;

    final dashboardStore = GetIt.instance<DashboardStore>();

    // Determine target scene:
    // Every 4th tick (~1.2s), refresh the active program scene (or preview scene in studio mode)
    String targetScene;
    _tickCount++;

    final activeScene = dashboardStore.activeSceneName;
    final studioPreview = dashboardStore.studioModePreviewSceneName;

    if (_tickCount % 4 == 0 && activeScene != null && _sceneNames.contains(activeScene)) {
      targetScene = activeScene;
    } else if (_tickCount % 4 == 2 &&
        dashboardStore.studioMode &&
        studioPreview != null &&
        _sceneNames.contains(studioPreview)) {
      targetScene = studioPreview;
    } else {
      if (_roundRobinIndex >= _sceneNames.length) {
        _roundRobinIndex = 0;
      }
      targetScene = _sceneNames[_roundRobinIndex];
      _roundRobinIndex = (_roundRobinIndex + 1) % _sceneNames.length;
    }

    _inFlight = true;
    try {
      final ack = await NetworkHelper.makeScopedRequest(
        socket,
        RequestType.GetSourceScreenshot,
        {
          'sourceName': targetScene,
          'imageFormat': 'jpeg',
          'imageWidth': 320,
          'imageHeight': 180,
          'imageCompressionQuality': 35,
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
    }
  }
}
