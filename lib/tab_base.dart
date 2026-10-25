import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import 'package:obs_blade/shared/design/design.dart';

import 'stores/shared/tabs.dart';
import 'utils/routing_helper.dart';

class ActiveRouteObserver extends NavigatorObserver {
  final Tabs tab;

  ActiveRouteObserver({required this.tab});

  /// The [Navigator] pushed `route`.
  ///
  /// The route immediately below that one, and thus the previously active
  /// route, is `previousRoute`.
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route.settings.name != null) {
      GetIt.instance<TabsStore>().activeRoutePerNavigator[tab] =
          route.settings.name!;
    }
  }

  /// The [Navigator] popped `route`.
  ///
  /// The route immediately below that one, and thus the newly active
  /// route, is `previousRoute`.
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null && previousRoute.settings.name != null) {
      GetIt.instance<TabsStore>().activeRoutePerNavigator[tab] =
          previousRoute.settings.name!;
    }
  }
}

class TabBase extends StatefulWidget {
  const TabBase({super.key});

  @override
  _TabBaseState createState() => _TabBaseState();
}

class _TabBaseState extends State<TabBase> {
  final Map<Tabs, Navigator> _tabViews = {};
  final Map<Tabs, HeroController> _heroControllers = {};
  final Map<Tabs, ScrollController> _tabScrollController = {};

  Tween<Rect?> _createRectTween(Rect? begin, Rect? end) {
    return MaterialRectArcTween(begin: begin, end: end);
  }

  @override
  void initState() {
    super.initState();

    TabsStore tabsStore = GetIt.instance<TabsStore>();

    for (var tab in Tabs.values) {
      tabsStore.navigatorKeys[tab] = GlobalKey<NavigatorState>(
        debugLabel: tab.name,
      );
      _heroControllers[tab] = HeroController(createRectTween: _createRectTween);
      _tabScrollController[tab] = ScrollController();

      _tabViews[tab] = Navigator(
        key: tabsStore.navigatorKeys[tab],
        initialRoute: tab.routes.keys.first,
        onGenerateInitialRoutes: (state, route) {
          tabsStore.activeRoutePerNavigator[tab] = route;
          return [
            CupertinoPageRoute(
              builder: tab.routes[route]!,
              settings: RouteSettings(
                name: route,
                arguments: _tabScrollController[tab],
              ),
            ),
          ];
        },
        onGenerateRoute: (routeSettings) {
          return CupertinoPageRoute(
            builder: tab.routes[routeSettings.name]!,
            settings: routeSettings,
          );
        },
        observers: [
          _heroControllers[tab]!,
          ActiveRouteObserver(tab: tab),
        ],
      );
    }
  }

  bool _landscapeNavOpen = false;

  void _onTabTapped(Tabs tappedTab) {
    TabsStore tabsStore = GetIt.instance<TabsStore>();
    if (tabsStore.activeTab == tappedTab) {
      tabsStore.setPerformTabClickAction(true);
      if (tabsStore.navigatorKeys[tappedTab]!.currentState!.canPop()) {
        tabsStore.navigatorKeys[tappedTab]!.currentState!.pop();
      } else if (_tabScrollController[tappedTab]!.hasClients &&
          _tabScrollController[tappedTab]!.offset > 0) {
        _tabScrollController[tappedTab]!.animateTo(
          0.0,
          duration: AppMotion.reduce(context)
              ? AppMotion.fast
              : AppMotion.medium,
          curve: AppMotion.standard,
        );
      }
    } else {
      tabsStore.setActiveTab(tappedTab);
    }
  }

  Widget _buildFloatingLandscapeNavBar(BuildContext context, TabsStore tabsStore) {
    final textColors = Theme.of(context).extension<AppTextColors>()!;
    final accentText = textColors.accentText;
    final tertiaryText = textColors.textTertiary;

    return Positioned(
      bottom: MediaQuery.paddingOf(context).bottom + 12,
      left: 0,
      right: 0,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Collapse button 'v'
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() => _landscapeNavOpen = false);
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.40),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.20),
                    width: 1,
                  ),
                ),
                child: const Icon(
                  CupertinoIcons.chevron_down,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),

            // Floating Navigation Bar with BackdropFilter Blur & 20% Opacity
            ClipRRect(
              borderRadius: BorderRadius.circular(24.0),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
                child: Container(
                  height: 52.0,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(24.0),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                      width: 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 16.0,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: Tabs.values.map((tab) {
                      final isSelected = tabsStore.activeTab == tab;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          _onTabTapped(tab);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                tab.icon,
                                size: 20.0,
                                color: isSelected ? accentText : tertiaryText,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tab.name,
                                style: TextStyle(
                                  fontSize: 10.0,
                                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                  color: isSelected ? accentText : tertiaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLandscapeRestoreButton(BuildContext context) {
    return Positioned(
      bottom: MediaQuery.paddingOf(context).bottom + 10,
      left: 0,
      right: 0,
      child: Center(
        child: GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            setState(() => _landscapeNavOpen = true);
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20.0),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 6.0),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(20.0),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.20),
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 10.0,
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.chevron_up,
                      color: Colors.white,
                      size: 16,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Nav',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    TabsStore tabsStore = GetIt.instance<TabsStore>();
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return Scaffold(
      body: Observer(
        builder: (context) {
          final bodyContent = PopScope(
            canPop: false,
            onPopInvoked: (didPop) {
              if (tabsStore.keyForCurrentTab().currentState!.canPop()) {
                tabsStore.keyForCurrentTab().currentState!.pop();
              } else if (tabsStore.activeTab != Tabs.Home) {
                tabsStore.setActiveTab(Tabs.Home);
              }
            },
            child: _TabSwitchTransition(
              activeTab: tabsStore.activeTab,
              child: IndexedStack(
                index: tabsStore.activeTab.index,
                children: _tabViews
                    .map(
                      (tab, tabView) => MapEntry(
                        tab,
                        Offstage(
                          offstage: tab != tabsStore.activeTab,
                          child: tabView,
                        ),
                      ),
                    )
                    .values
                    .toList(),
              ),
            ),
          );

          if (!isLandscape) {
            return bodyContent;
          }

          return Stack(
            fit: StackFit.expand,
            children: [
              bodyContent,
              if (_landscapeNavOpen)
                _buildFloatingLandscapeNavBar(context, tabsStore)
              else
                _buildLandscapeRestoreButton(context),
            ],
          );
        },
      ),
      extendBody: true,
      bottomNavigationBar: isLandscape
          ? null
          : Observer(
              builder: (context) => GlassBar(
                contentEdge: GlassBarEdge.top,
                color: CupertinoTheme.of(context).barBackgroundColor,
                child: CupertinoTabBar(
                  backgroundColor: Colors.transparent,
                  border: const Border(),
                  activeColor: Theme.of(
                    context,
                  ).extension<AppTextColors>()!.accentText,
                  inactiveColor: Theme.of(
                    context,
                  ).extension<AppTextColors>()!.textTertiary,
                  currentIndex: tabsStore.activeTab.index,
                  iconSize: 24.0,
                  onTap: (index) => _onTabTapped(Tabs.values[index]),
                  items: Tabs.values
                      .map(
                        (tab) => BottomNavigationBarItem(
                          icon: Icon(tab.icon),
                          label: tab.name,
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
    );
  }
}

/// "On Air" tab switch transition: medium fade + 12px rise + subtle scale
/// of the tab body whenever the active tab changes (reduced motion:
/// fade-only).
///
/// Implemented as a one-shot entrance animation around the persistent
/// [IndexedStack] rather than an [AnimatedSwitcher] keyed by tab: during a
/// switcher's crossfade both the outgoing and the incoming body would be
/// mounted at the same time, duplicating the per-tab [Navigator]
/// [GlobalKey]s (and tearing down every tab's navigation stack). This way
/// all tab navigators, their scroll positions and pushed routes stay fully
/// alive and untouched.
class _TabSwitchTransition extends StatefulWidget {
  final Tabs activeTab;
  final Widget child;

  const _TabSwitchTransition({required this.activeTab, required this.child});

  @override
  State<_TabSwitchTransition> createState() => _TabSwitchTransitionState();
}

class _TabSwitchTransitionState extends State<_TabSwitchTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.medium,
      value: 1.0,
    );
    _curved = CurvedAnimation(parent: _controller, curve: AppMotion.emphasized);
    _scale = Tween<double>(begin: 0.98, end: 1.0).animate(_curved);
  }

  @override
  void didUpdateWidget(covariant _TabSwitchTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeTab != widget.activeTab) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget current = FadeTransition(opacity: _curved, child: widget.child);
    if (!AppMotion.reduce(context)) {
      current = AnimatedBuilder(
        animation: _curved,
        child: current,
        builder: (context, child) => Transform.translate(
          offset: Offset(0.0, (1.0 - _curved.value) * 12.0),
          child: ScaleTransition(scale: _scale, child: child),
        ),
      );
    }
    return current;
  }
}
