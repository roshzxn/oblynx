import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import '../../../../models/hidden_scene.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/general/hive_builder.dart';
import '../../../../stores/shared/network.dart';
import '../../../../stores/views/dashboard.dart';
import '../../../../stores/views/scene_thumbnail_service.dart';
import '../../../../types/classes/api/scene.dart';
import '../../../../types/enums/hive_keys.dart';
import '../../../../types/enums/request_type.dart';
import '../../../../types/enums/settings_keys.dart';
import '../../../../utils/scene_customization_helper.dart';
import '../../../../utils/stream_marker_helper.dart';
import '../action_deck/action_deck_view.dart';
import '../dashboard_content/scene_buttons/stream_deck_scene_button.dart';
import '../stream_markers/stream_marker_dialog.dart';
import '../stream_health/stream_health_warning_pill.dart';
import '../transitions/t_bar_slider.dart';

class LandscapeMultiView extends StatefulWidget {
  const LandscapeMultiView({super.key});

  @override
  State<LandscapeMultiView> createState() => _LandscapeMultiViewState();
}

class _LandscapeMultiViewState extends State<LandscapeMultiView> {
  bool _showActionDeck = false;
  bool _showTBar = false;

  @override
  Widget build(BuildContext context) {
    final dashboardStore = GetIt.instance<DashboardStore>();
    final networkStore = GetIt.instance<NetworkStore>();
    final theme = Theme.of(context);
    final statusColors = theme.extension<AppStatusColors>()!;
    final textColors = theme.extension<AppTextColors>()!;

    return HiveBuilder<dynamic>(
      hiveKey: HiveKeys.Settings,
      rebuildKeys: const [
        SettingsKeys.SceneCustomOrder,
        SettingsKeys.SceneCustomizations,
        SettingsKeys.SceneSwitchProtection,
        SettingsKeys.SceneThumbnailsEnabled,
        SettingsKeys.ExposeStudioControls,
      ],
      builder: (context, settingsBox, child) => HiveBuilder<HiddenScene>(
        hiveKey: HiveKeys.HiddenScene,
        builder: (context, hiddenScenesBox, child) => Observer(
          builder: (context) {
            Iterable<Scene>? rawScenes = dashboardStore.scenes;
            List<HiddenScene> hiddenScenes = [];

            if (networkStore.activeSession != null && rawScenes != null) {
              for (final scene in rawScenes) {
                hiddenScenes.addAll(
                  hiddenScenesBox.values.where(
                    (hiddenSceneInBox) => hiddenSceneInBox.isScene(
                      scene.sceneName,
                      networkStore.activeSession?.connection.name,
                      networkStore.activeSession?.connection.host,
                    ),
                  ),
                );
              }
            }

            if (!dashboardStore.editSceneVisibility && rawScenes != null) {
              rawScenes = rawScenes.where(
                (scene) => hiddenScenes.every(
                  (hiddenScene) => scene.sceneName != hiddenScene.sceneName,
                ),
              );
            }

            if (rawScenes == null || rawScenes.isEmpty) {
              return const Center(
                child: Text(
                  'No Scenes Available',
                  style: TextStyle(color: Colors.white70),
                ),
              );
            }

            // Apply custom ordering
            final customOrder = SceneCustomizationHelper.getCustomOrder();
            final List<Scene> sortedScenes = List.from(rawScenes);
            if (customOrder.isNotEmpty) {
              sortedScenes.sort((a, b) {
                final indexA = customOrder.indexOf(a.sceneName);
                final indexB = customOrder.indexOf(b.sceneName);
                if (indexA == -1 && indexB == -1) return 0;
                if (indexA == -1) return 1;
                if (indexB == -1) return -1;
                return indexA.compareTo(indexB);
              });
            }

            // Ensure live thumbnail polling
            final sceneNames = sortedScenes.map((s) => s.sceneName).toList();
            if (GetIt.instance.isRegistered<SceneThumbnailService>()) {
              final thumbService = GetIt.instance<SceneThumbnailService>();
              if (!thumbService.isRunning) {
                thumbService.start(sceneNames);
              } else {
                thumbService.updateScenes(sceneNames);
              }
            }

            final bool studioMode = dashboardStore.studioMode;

            return SafeArea(
              child: Stack(
                children: [
                  Column(
                    children: [
                      // Top Broadcast Ribbon
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 6.0,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Left cluster: LIVE + REC + View Mode Switcher
                            Row(
                              children: [
                                // LIVE badge
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: dashboardStore.isLive
                                        ? statusColors.live
                                        : Colors.white12,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: dashboardStore.isLive
                                              ? Colors.white
                                              : Colors.grey,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'LIVE',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: dashboardStore.isLive
                                              ? Colors.white
                                              : Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // REC badge
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: dashboardStore.isRecording
                                        ? statusColors.program
                                        : Colors.white12,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: dashboardStore.isRecording
                                              ? Colors.white
                                              : Colors.grey,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'REC',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: dashboardStore.isRecording
                                              ? Colors.white
                                              : Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // Stream Health Warning Pill
                                const StreamHealthWarningPill(compact: true),
                                const SizedBox(width: 14),

                                // Segmented Mode Switcher: [ Scenes | Action Deck ]
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(8.0),
                                  ),
                                  padding: const EdgeInsets.all(2.0),
                                  child: Row(
                                    children: [
                                      GestureDetector(
                                        onTap: () {
                                          HapticFeedback.lightImpact();
                                          setState(
                                            () => _showActionDeck = false,
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10.0,
                                            vertical: 4.0,
                                          ),
                                          decoration: BoxDecoration(
                                            color: !_showActionDeck
                                                ? textColors.accentText
                                                      .withOpacity(0.25)
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              6.0,
                                            ),
                                          ),
                                          child: Text(
                                            'Scenes',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: !_showActionDeck
                                                  ? FontWeight.bold
                                                  : FontWeight.normal,
                                              color: !_showActionDeck
                                                  ? Colors.white
                                                  : Colors.white60,
                                            ),
                                          ),
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () {
                                          HapticFeedback.lightImpact();
                                          setState(
                                            () => _showActionDeck = true,
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10.0,
                                            vertical: 4.0,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _showActionDeck
                                                ? textColors.accentText
                                                      .withOpacity(0.25)
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              6.0,
                                            ),
                                          ),
                                          child: Text(
                                            'Action Deck',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: _showActionDeck
                                                  ? FontWeight.bold
                                                  : FontWeight.normal,
                                              color: _showActionDeck
                                                  ? Colors.white
                                                  : Colors.white60,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            // Right cluster: Stream Marker + T-Bar toggle + Studio Transition
                            Row(
                              children: [
                                // Stream Marker Button (1-tap: drop marker, long-press: dialog)
                                GestureDetector(
                                  onTap: () {
                                    StreamMarkerHelper.dropMarker(
                                      tag: 'Highlight',
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Marker created: Highlight',
                                        ),
                                        duration: Duration(seconds: 1),
                                      ),
                                    );
                                  },
                                  onLongPress: () {
                                    HapticFeedback.mediumImpact();
                                    StreamMarkerDialog.show(context);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.amber.withOpacity(0.20),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.amber.withOpacity(0.40),
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          CupertinoIcons.bookmark_fill,
                                          size: 12,
                                          color: Colors.amber,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'MARK',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.amber,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // T-Bar Toggle Button
                                GestureDetector(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    setState(() => _showTBar = !_showTBar);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _showTBar
                                          ? textColors.accentText.withOpacity(
                                              0.30,
                                            )
                                          : Colors.white12,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: _showTBar
                                            ? textColors.accentText
                                            : Colors.white24,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          CupertinoIcons.slider_horizontal_3,
                                          size: 13,
                                          color: _showTBar
                                              ? textColors.accentText
                                              : Colors.white70,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'T-BAR',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: _showTBar
                                                ? textColors.accentText
                                                : Colors.white70,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // Studio Mode Transition Button
                                if (studioMode)
                                  CupertinoButton(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 6,
                                    ),
                                    color: statusColors.program,
                                    borderRadius: BorderRadius.circular(8),
                                    minimumSize: const Size(0, 32),
                                    onPressed: () {
                                      dashboardStore.sendMutation(
                                        RequestType.TriggerStudioModeTransition,
                                        label: 'Transition',
                                      );
                                    },
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          CupertinoIcons.play_arrow_solid,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'TRANSITION',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Main Viewport (Scenes Grid OR Action Deck)
                      Expanded(
                        child: _showActionDeck
                            ? const ActionDeckView(isLandscape: true)
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  final width = constraints.maxWidth;
                                  final count = sortedScenes.length;

                                  int columns;
                                  if (width > 900) {
                                    columns = count <= 6
                                        ? 3
                                        : (count <= 8 ? 4 : 5);
                                  } else if (width > 600) {
                                    columns = count <= 4
                                        ? 2
                                        : (count <= 6 ? 3 : 4);
                                  } else {
                                    columns = count <= 4 ? 2 : 3;
                                  }

                                  return GridView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                      16.0,
                                      4.0,
                                      16.0,
                                      64.0,
                                    ),
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: columns,
                                          crossAxisSpacing: 12.0,
                                          mainAxisSpacing: 12.0,
                                          childAspectRatio: 16 / 10,
                                        ),
                                    itemCount: sortedScenes.length,
                                    itemBuilder: (context, index) {
                                      final scene = sortedScenes[index];
                                      return StreamDeckSceneButton(
                                        scene: scene,
                                        visible: true,
                                        isLandscape: true,
                                        height: double.infinity,
                                        width: double.infinity,
                                        onVisibilityTap: () {},
                                      );
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),

                  // Overlay T-Bar Drawer on the right side if toggled
                  if (_showTBar)
                    Positioned(
                      top: 48,
                      right: 16,
                      bottom: 48,
                      child: Container(
                        padding: const EdgeInsets.all(10.0),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E22).withOpacity(0.92),
                          borderRadius: BorderRadius.circular(16.0),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.18),
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.4),
                              blurRadius: 16.0,
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'T-BAR',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: textColors.accentText,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _showTBar = false),
                                  child: const Icon(
                                    CupertinoIcons.xmark_circle_fill,
                                    size: 16,
                                    color: Colors.white54,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Expanded(
                              child: TBarSlider(isVertical: true, width: 68.0),
                            ),
                            const SizedBox(height: 8),
                            // CUT Button
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              color: Colors.red.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(6),
                              minimumSize: Size.zero,
                              onPressed: () {
                                dashboardStore.sendMutation(
                                  RequestType.SetCurrentSceneTransition,
                                  fields: {'transitionName': 'Cut'},
                                  label: 'Cut',
                                );
                                dashboardStore.sendMutation(
                                  RequestType.TriggerStudioModeTransition,
                                  label: 'Cut Transition',
                                );
                              },
                              child: const Text(
                                'CUT',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
