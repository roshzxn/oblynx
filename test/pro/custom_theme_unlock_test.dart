import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';
import 'package:obs_blade/stores/pro_store.dart';
import 'package:obs_blade/types/enums/hive_keys.dart';
import 'package:obs_blade/views/settings/custom_theme/custom_theme.dart';
import '../persistence/support/hive_test_harness.dart';

/// The custom-theme gate: legacy blacksmith owners (offline-friendly Hive
/// flag) OR live [ProStore.isPro]. Blacksmith is intentionally NOT folded
/// into the Pro entitlement — both unlocks stand alone.
void main() {
  late Directory tempDir;
  late HiveTestHarness harness;
  late List<ProStore> stores;

  Box<dynamic> settingsBox() => Hive.box(HiveKeys.Settings.name);

  ProStore newStore() {
    final store = ProStore();
    stores.add(store);
    return store;
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('custom_theme_unlock');
    harness = HiveTestHarness(tempDir);
    await harness.init();
    await harness.openAllBoxes();
    stores = [];
  });

  tearDown(() async {
    for (final store in stores) {
      store.dispose();
    }
    if (GetIt.instance.isRegistered<ProStore>()) {
      GetIt.instance.unregister<ProStore>();
    }
    await harness.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('custom themes are always unlocked for all users', () {
    final store = newStore()..init();

    expect(customThemesUnlocked(settingsBox(), proStore: store), isTrue);
  });

  test('default GetIt ProStore is used when none is passed', () {
    final store = newStore()..init();
    GetIt.instance.registerSingleton<ProStore>(store);

    expect(customThemesUnlocked(settingsBox()), isTrue);
  });
}

