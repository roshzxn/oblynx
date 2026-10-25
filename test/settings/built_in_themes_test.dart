import 'package:flutter_test/flutter_test.dart';
import 'package:obs_blade/utils/built_in_themes.dart';

void main() {
  test('BuiltInThemes includes all curated themes with valid properties', () {
    final themes = BuiltInThemes.themes.toList();

    expect(themes.length, greaterThanOrEqualTo(6));
    expect(themes.any((t) => t.name == 'Midnight OLED'), isTrue);
    expect(themes.any((t) => t.name == 'Cyberpunk Neon'), isTrue);

    final uuids = <String>{};
    for (final theme in themes) {
      expect(theme.name, isNotEmpty);
      expect(theme.uuid, isNotEmpty);
      expect(uuids.add(theme.uuid), isTrue, reason: 'Duplicate UUID: ${theme.uuid}');
      expect(theme.cardColorHex, isNotEmpty);
      expect(theme.appBarColorHex, isNotEmpty);
      expect(theme.tabBarColorHex, isNotEmpty);
      expect(theme.accentColorHex, isNotEmpty);
      expect(theme.highlightColorHex, isNotEmpty);
      expect(theme.backgroundColorHex, isNotEmpty);
    }
  });
}
