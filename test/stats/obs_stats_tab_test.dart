import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obs_blade/shared/design/design.dart';
import 'package:obs_blade/types/enums/settings_keys.dart';
import 'package:obs_blade/utils/routing_helper.dart';
import 'package:obs_blade/views/stats/obs_stats_view.dart';

Widget wrap(Widget child) => MaterialApp(
  theme: ThemeData(
    cupertinoOverrideTheme: const CupertinoThemeData(),
    appBarTheme: const AppBarTheme(backgroundColor: Colors.black),
    extensions: const [AppStatusColors.standard, AppTextColors.standard],
  ),
  home: child,
);

void main() {
  test('OBS stats tab routing is wired (enum, name, icon, routes)', () {
    expect(Tabs.Stats.name, 'OBS Stats');
    expect(Tabs.Stats.icon, CupertinoIcons.speedometer);
    expect(Tabs.Stats.routes, same(RoutingHelper.statsTabRoutes));
    expect(StatsTabRoutingKeys.Landing.route, '/tabs/stats');
    expect(RoutingHelper.statsTabRoutes.keys, contains('/tabs/stats'));
  });

  testWidgets(
    'renders ObsStatsView without OBS connection (not connected state)',
    (tester) async {
      await tester.pumpWidget(wrap(const ObsStatsView()));
      await tester.pump();

      expect(find.text('OBS Stats'), findsOneWidget);
      expect(find.text('No OBS Session Connected'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'SettingsKeys include new dashboard stats, refresh rate, and stats chart time window keys',
    () {
      expect(SettingsKeys.ExposeDashboardStats.name, 'expose-dashboard-stats');
      expect(
        SettingsKeys.HighRefreshRateEnabled.name,
        'high-refresh-rate-enabled',
      );
      expect(SettingsKeys.StatsChartTimeWindow.name, 'stats-chart-time-window');
    },
  );
}
