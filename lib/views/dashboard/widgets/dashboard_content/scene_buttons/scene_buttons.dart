import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';
import 'package:obs_blade/shared/design/design.dart';

import '../../../../../models/hidden_scene.dart';
import '../../../../../shared/general/hive_builder.dart';
import '../../../../../stores/shared/network.dart';
import '../../../../../stores/views/canvas_view.dart';
import '../../../../../stores/views/dashboard.dart';
import '../../../../../stores/views/scene_thumbnail_service.dart';
import '../../../../../types/classes/api/scene.dart';
import '../../../../../types/enums/hive_keys.dart';
import '../../../../../types/enums/settings_keys.dart';
import '../../../../../utils/scene_customization_helper.dart';
import '../../action_deck/action_deck_view.dart';
import '../canvas/canvas_scene_buttons.dart';
import '../../stream_health/stream_health_warning_pill.dart';
import 'scene_reorder_sheet.dart';
import 'stream_deck_scene_button.dart';

enum SceneButtonsMode { wrap, horizontalScroll }

class SceneButtons extends StatelessWidget {
  final double size;
  final SceneButtonsMode mode;

  const SceneButtons({
    super.key,
    this.size = 100,
    this.mode = SceneButtonsMode.wrap,
  });

  void _openReorderSheet(BuildContext context, List<String> scenes) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SceneReorderSheet(scenes: scenes),
    );
  }

  void _showColumnsPicker(BuildContext context, Box<dynamic> settingsBox) {
    final current = SceneCustomizationHelper.getGridColumns();
    showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Grid Columns'),
        message: const Text('Select how many scene buttons appear per row'),
        actions: [
          CupertinoActionSheetAction(
            isDefaultAction: current == 0,
            onPressed: () {
              settingsBox.put(SettingsKeys.SceneGridColumns.name, 0);
              Navigator.pop(context);
            },
            child: const Text('Auto-fit'),
          ),
          for (int cols = 2; cols <= 5; cols++)
            CupertinoActionSheetAction(
              isDefaultAction: current == cols,
              onPressed: () {
                settingsBox.put(SettingsKeys.SceneGridColumns.name, cols);
                Navigator.pop(context);
              },
              child: Text('$cols Columns'),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    DashboardStore dashboardStore = GetIt.instance<DashboardStore>();
    NetworkStore networkStore = GetIt.instance<NetworkStore>();

    return HiveBuilder<dynamic>(
      hiveKey: HiveKeys.Settings,
      rebuildKeys: const [
        SettingsKeys.SceneGridColumns,
        SettingsKeys.SceneCustomOrder,
        SettingsKeys.SceneCustomizations,
        SettingsKeys.SceneSwitchProtection,
        SettingsKeys.SceneThumbnailsEnabled,
      ],
      builder: (context, settingsBox, child) => HiveBuilder<HiddenScene>(
        hiveKey: HiveKeys.HiddenScene,
        builder: (context, hiddenScenesBox, child) => Observer(
          builder: (context) {
            /// Another OBS canvas is viewed: its scenes instead
            final CanvasViewStore? canvasStore = canvasViewStoreOrNull();
            if (canvasStore != null && canvasStore.isViewingOtherCanvas) {
              return CanvasSceneButtons(
                canvasStore: canvasStore,
                size: this.size,
                mode: this.mode,
              );
            }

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
              return const SceneButtonsPlaceholder(text: 'No Scenes available');
            }

            // Apply custom scene ordering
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

            // Update live thumbnail service with visible scenes
            final sceneNames = sortedScenes.map((s) => s.sceneName).toList();
            if (GetIt.instance.isRegistered<SceneThumbnailService>()) {
              final thumbService = GetIt.instance<SceneThumbnailService>();
              if (!thumbService.isRunning) {
                thumbService.start(sceneNames);
              } else {
                thumbService.updateScenes(sceneNames);
              }
            }

            final configuredColumns = SceneCustomizationHelper.getGridColumns();

            return LayoutBuilder(
              builder: (context, constraints) {
                double buttonWidth;
                double buttonHeight;

                if (configuredColumns > 0) {
                  final spacing = AppSpacing.md;
                  final availableWidth =
                      constraints.maxWidth -
                      (spacing * (configuredColumns - 1));
                  buttonWidth = ((availableWidth - 0.5) / configuredColumns)
                      .floorToDouble();
                  buttonHeight = buttonWidth * 0.82; // Stream Deck 16:13 ratio
                } else {
                  // Auto-fit responsive: 3 columns on phone, more on wider displays
                  final cols = constraints.maxWidth > 600
                      ? (constraints.maxWidth / 140).floor()
                      : 3;
                  final spacing = AppSpacing.md;
                  final availableWidth =
                      constraints.maxWidth - (spacing * (cols - 1));
                  buttonWidth = ((availableWidth - 0.5) / cols).floorToDouble();
                  buttonHeight = buttonWidth * 0.82;
                }

                // Minimum button height clamp
                if (buttonHeight < 75.0) buttonHeight = 75.0;

                final sceneButtons = sortedScenes.indexed.map((entry) {
                  final int index = entry.$1;
                  final Scene scene = entry.$2;

                  HiddenScene? hiddenScene;
                  try {
                    hiddenScene = hiddenScenes.firstWhere(
                      (element) => element.sceneName == scene.sceneName,
                    );
                  } catch (_) {}

                  return StaggeredEntrance(
                    index: index,
                    scaleFrom: 0.985,
                    child: StreamDeckSceneButton(
                      scene: scene,
                      height: buttonHeight,
                      width: buttonWidth,
                      visible: hiddenScene == null,
                      onVisibilityTap: () {
                        if (hiddenScene != null) {
                          hiddenScene.delete();
                        } else {
                          final newHidden = HiddenScene(
                            scene.sceneName,
                            networkStore.activeSession!.connection.name,
                            networkStore.activeSession!.connection.host,
                          );
                          Hive.box<HiddenScene>(
                            HiveKeys.HiddenScene.name,
                          ).add(newHidden);
                        }
                      },
                    ),
                  );
                }).toList();

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Toolbar for Stream Health, Reorder and Columns
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const StreamHealthWarningPill(compact: true),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Action Deck Button
                              CupertinoButton(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                onPressed: () {
                                  showModalBottomSheet(
                                    context: context,
                                    useRootNavigator: true,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (sheetCtx) => Container(
                                      height:
                                          MediaQuery.sizeOf(context).height *
                                          0.75,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF1E1E22),
                                        borderRadius: BorderRadius.vertical(
                                          top: Radius.circular(24),
                                        ),
                                      ),
                                      child: Column(
                                        children: [
                                          Center(
                                            child: Container(
                                              width: 36,
                                              height: 4,
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 12,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.white24,
                                                borderRadius:
                                                    BorderRadius.circular(2),
                                              ),
                                            ),
                                          ),
                                          const Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 16.0,
                                              vertical: 4.0,
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  CupertinoIcons.bolt_fill,
                                                  size: 18,
                                                  color: Colors.amber,
                                                ),
                                                SizedBox(width: 8),
                                                Text(
                                                  'Stream Deck Action Pad',
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Expanded(child: ActionDeckView()),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      CupertinoIcons.bolt_fill,
                                      size: 14,
                                      color: Colors.amber,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Action Deck',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.amber,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Reorder Button
                              CupertinoButton(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                onPressed: () =>
                                    _openReorderSheet(context, sceneNames),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.swap_vert_rounded, size: 16),
                                    SizedBox(width: 4),
                                    Text(
                                      'Reorder',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Columns Selector Button
                              CupertinoButton(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                onPressed: () =>
                                    _showColumnsPicker(context, settingsBox),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      CupertinoIcons.square_grid_2x2,
                                      size: 15,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      configuredColumns == 0
                                          ? 'Auto'
                                          : '${configuredColumns}x',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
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
                    // Buttons grid
                    Wrap(
                      runSpacing: AppSpacing.md,
                      spacing: AppSpacing.md,
                      children: sceneButtons,
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Wrap / horizontal-scroll arrangement shared by canvas scene buttons
Widget sceneButtonsLayout(
  SceneButtonsMode mode,
  double rowSize,
  List<Widget> sceneButtons,
) => switch (mode) {
  SceneButtonsMode.wrap => Wrap(
    runSpacing: AppSpacing.md,
    spacing: AppSpacing.md,
    children: sceneButtons,
  ),
  SceneButtonsMode.horizontalScroll => Builder(
    builder: (context) => SizedBox(
      height: rowSize + 24.0,
      child: MediaQuery.removePadding(
        removeBottom: true,
        context: context,
        child: Scrollbar(
          scrollbarOrientation: ScrollbarOrientation.bottom,
          thumbVisibility: true,
          trackVisibility: true,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12.0),
            itemCount: sceneButtons.length,
            itemBuilder: (context, index) => sceneButtons[index],
            separatorBuilder: (context, index) => const SizedBox(width: 12.0),
          ),
        ),
      ),
    ),
  ),
};

/// Empty state of the scene buttons area
class SceneButtonsPlaceholder extends StatelessWidget {
  final String text;

  const SceneButtonsPlaceholder({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final AppTextColors textColors = Theme.of(
      context,
    ).extension<AppTextColors>()!;
    return StaggeredEntrance(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.photo_on_rectangle,
              size: 28.0,
              color: textColors.textOrnament,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              this.text,
              style: Theme.of(
                context,
              ).textTheme.bodySmall!.copyWith(color: textColors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
