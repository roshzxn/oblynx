import 'package:flutter/cupertino.dart';

/// Available curated colors for scene tagging
class SceneColorOption {
  final String label;
  final int colorValue;

  const SceneColorOption(this.label, this.colorValue);

  Color get color => Color(this.colorValue);
}

const List<SceneColorOption> kSceneColorPalette = [
  SceneColorOption('Crimson', 0xFFE53935),
  SceneColorOption('Ruby', 0xFFD81B60),
  SceneColorOption('Purple', 0xFF8E24AA),
  SceneColorOption('Violet', 0xFF5E35B1),
  SceneColorOption('Indigo', 0xFF3949AB),
  SceneColorOption('Blue', 0xFF1E88E5),
  SceneColorOption('Cyan', 0xFF00ACC1),
  SceneColorOption('Teal', 0xFF00897B),
  SceneColorOption('Emerald', 0xFF43A047),
  SceneColorOption('Amber', 0xFFFFB300),
  SceneColorOption('Orange', 0xFFFB8C00),
  SceneColorOption('Rust', 0xFFF4511E),
  SceneColorOption('Slate', 0xFF546E7A),
];

/// Curated icons for streaming & broadcasting scenes
class SceneIconOption {
  final String key;
  final String label;
  final IconData icon;

  const SceneIconOption(this.key, this.label, this.icon);
}

const List<SceneIconOption> kSceneIconList = [
  SceneIconOption('gamepad', 'Gaming', CupertinoIcons.gamecontroller),
  SceneIconOption('camera', 'Webcam', CupertinoIcons.video_camera),
  SceneIconOption('screen', 'Display', CupertinoIcons.desktopcomputer),
  SceneIconOption('mic', 'Just Chatting / Mic', CupertinoIcons.mic),
  SceneIconOption('chat', 'Chat', CupertinoIcons.chat_bubble_2),
  SceneIconOption('music', 'Music', CupertinoIcons.music_note),
  SceneIconOption('brb', 'Be Right Back / Pause', CupertinoIcons.pause_circle),
  SceneIconOption('trophy', 'Highlight / Win', CupertinoIcons.rosette),
  SceneIconOption('star', 'Special', CupertinoIcons.star),
  SceneIconOption(
    'alert',
    'Notice / Alert',
    CupertinoIcons.exclamationmark_triangle,
  ),
  SceneIconOption(
    'code',
    'Development',
    CupertinoIcons.chevron_left_slash_chevron_right,
  ),
  SceneIconOption('flag', 'Intro / Outro', CupertinoIcons.flag),
  SceneIconOption('person', 'Solo', CupertinoIcons.person),
  SceneIconOption('tv', 'Media / Video', CupertinoIcons.tv),
  SceneIconOption('record', 'Record', CupertinoIcons.circle_fill),
  SceneIconOption(
    'broadcast',
    'Broadcast / Stream',
    CupertinoIcons.antenna_radiowaves_left_right,
  ),
  SceneIconOption('play', 'Play / Transition', CupertinoIcons.play_fill),
  SceneIconOption(
    'bookmark',
    'Marker / Bookmark',
    CupertinoIcons.bookmark_fill,
  ),
  SceneIconOption('bolt', 'Macro / Hotkey', CupertinoIcons.bolt_fill),
];

IconData? sceneIconFromName(String? iconKey) {
  if (iconKey == null) return null;
  for (final option in kSceneIconList) {
    if (option.key == iconKey) return option.icon;
  }
  switch (iconKey) {
    case 'record':
      return CupertinoIcons.circle_fill;
    case 'broadcast':
      return CupertinoIcons.antenna_radiowaves_left_right;
    case 'play':
      return CupertinoIcons.play_fill;
    case 'bookmark':
      return CupertinoIcons.bookmark_fill;
    case 'bolt':
      return CupertinoIcons.bolt_fill;
    default:
      return null;
  }
}

/// User customization options for a single OBS scene
class SceneCustomization {
  final String sceneName;
  final int? colorValue;
  final String? iconName;
  final String? customAlias;

  const SceneCustomization({
    required this.sceneName,
    this.colorValue,
    this.iconName,
    this.customAlias,
  });

  Color? get color => this.colorValue != null ? Color(this.colorValue!) : null;
  IconData? get icon => sceneIconFromName(this.iconName);

  SceneCustomization copyWith({
    String? sceneName,
    int? colorValue,
    String? iconName,
    String? customAlias,
    bool clearColor = false,
    bool clearIcon = false,
    bool clearAlias = false,
  }) {
    return SceneCustomization(
      sceneName: sceneName ?? this.sceneName,
      colorValue: clearColor ? null : (colorValue ?? this.colorValue),
      iconName: clearIcon ? null : (iconName ?? this.iconName),
      customAlias: clearAlias ? null : (customAlias ?? this.customAlias),
    );
  }

  Map<String, dynamic> toJson() => {
    'sceneName': this.sceneName,
    if (this.colorValue != null) 'colorValue': this.colorValue,
    if (this.iconName != null) 'iconName': this.iconName,
    if (this.customAlias != null && this.customAlias!.trim().isNotEmpty)
      'customAlias': this.customAlias!.trim(),
  };

  factory SceneCustomization.fromJson(Map<dynamic, dynamic> json) {
    return SceneCustomization(
      sceneName: json['sceneName'] as String? ?? '',
      colorValue: json['colorValue'] as int?,
      iconName: json['iconName'] as String?,
      customAlias: json['customAlias'] as String?,
    );
  }
}
