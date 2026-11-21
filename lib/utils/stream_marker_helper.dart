import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';
import '../stores/views/dashboard.dart';
import '../types/enums/hive_keys.dart';
import '../types/enums/request_type.dart';
import '../types/enums/settings_keys.dart';

class StreamMarkerEntry {
  final String id;
  final DateTime timestamp;
  final String tag;
  final String note;
  final String sceneName;
  final bool isRecording;
  final bool isLive;

  StreamMarkerEntry({
    required this.id,
    required this.timestamp,
    required this.tag,
    required this.note,
    required this.sceneName,
    required this.isRecording,
    required this.isLive,
  });

  String get formattedTime {
    final h = timestamp.hour.toString().padLeft(2, '0');
    final m = timestamp.minute.toString().padLeft(2, '0');
    final s = timestamp.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'tag': tag,
      'note': note,
      'sceneName': sceneName,
      'isRecording': isRecording,
      'isLive': isLive,
    };
  }

  factory StreamMarkerEntry.fromMap(Map<String, dynamic> map) {
    return StreamMarkerEntry(
      id:
          map['id'] as String? ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      timestamp:
          DateTime.tryParse(map['timestamp'] as String? ?? '') ??
          DateTime.now(),
      tag: map['tag'] as String? ?? 'Highlight',
      note: map['note'] as String? ?? '',
      sceneName: map['sceneName'] as String? ?? '',
      isRecording: map['isRecording'] as bool? ?? false,
      isLive: map['isLive'] as bool? ?? false,
    );
  }
}

class StreamMarkerHelper {
  static const List<String> defaultTags = [
    'Highlight',
    'Funny',
    'Blooper',
    'Edit Out',
    'Chapter',
  ];

  static Future<bool> dropMarker({
    String tag = 'Highlight',
    String note = '',
  }) async {
    final dashboardStore = GetIt.instance<DashboardStore>();
    final isRecording = dashboardStore.isRecording;
    final isLive = dashboardStore.isLive;
    final sceneName = dashboardStore.activeSceneName ?? '';

    final markerText = note.trim().isEmpty ? tag : '$tag: $note';

    // 1. Send record chapter to OBS if recording
    if (isRecording) {
      dashboardStore.sendMutation(
        RequestType.CreateRecordChapter,
        fields: {'chapterName': markerText},
        label: 'Record Chapter',
      );
    }

    // 3. Save entry locally in Hive
    final entry = StreamMarkerEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      timestamp: DateTime.now(),
      tag: tag,
      note: note.trim(),
      sceneName: sceneName,
      isRecording: isRecording,
      isLive: isLive,
    );

    final box = Hive.box(HiveKeys.Settings.name);
    final rawList =
        box.get(
              SettingsKeys.StreamMarkersHistory.name,
              defaultValue: <dynamic>[],
            )
            as List;
    final updatedList = List<dynamic>.from(rawList)
      ..add(jsonEncode(entry.toMap()));

    // Cap history at 100 markers
    if (updatedList.length > 100) {
      updatedList.removeRange(0, updatedList.length - 100);
    }

    await box.put(SettingsKeys.StreamMarkersHistory.name, updatedList);
    HapticFeedback.heavyImpact();
    return true;
  }

  static List<StreamMarkerEntry> getHistory() {
    final box = Hive.box(HiveKeys.Settings.name);
    final rawList =
        box.get(
              SettingsKeys.StreamMarkersHistory.name,
              defaultValue: <dynamic>[],
            )
            as List;
    final List<StreamMarkerEntry> entries = [];

    for (final item in rawList) {
      try {
        if (item is String) {
          entries.add(
            StreamMarkerEntry.fromMap(jsonDecode(item) as Map<String, dynamic>),
          );
        } else if (item is Map) {
          entries.add(
            StreamMarkerEntry.fromMap(Map<String, dynamic>.from(item)),
          );
        }
      } catch (_) {}
    }

    return entries.reversed.toList();
  }

  static Future<void> clearHistory() async {
    final box = Hive.box(HiveKeys.Settings.name);
    await box.put(SettingsKeys.StreamMarkersHistory.name, <dynamic>[]);
  }

  static String exportFormattedHistory() {
    final entries = getHistory().reversed.toList();
    if (entries.isEmpty) return 'No markers recorded.';

    final buffer = StringBuffer();
    for (final e in entries) {
      final noteStr = e.note.isNotEmpty ? ' - ${e.note}' : '';
      final sceneStr = e.sceneName.isNotEmpty ? ' (Scene: ${e.sceneName})' : '';
      buffer.writeln('${e.formattedTime} [${e.tag}]$noteStr$sceneStr');
    }
    return buffer.toString();
  }
}
