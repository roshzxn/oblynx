import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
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
import '../dashboard_content/scene_buttons/stream_deck_scene_button.dart';

class LandscapeMultiView extends StatelessWidget {
  const LandscapeMultiView({super.key});

  @override
  Widget build(BuildContext context) {
    final dashboardStore = GetIt.instance<DashboardStore>();
    final networkStore = GetIt.instance<NetworkStore>();
    final theme = Theme.of(context);
    final statusColors = theme.extension<AppStatusColors>()!;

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
              child: Column(
                children: [
                  // Minimal Landscape Top Bar (Status & Studio Transition)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Live / Rec Status Badges
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                          ],
                        ),

                        // Studio Mode Transition Button (if Studio Mode active)
                        if (studioMode)
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
                                Icon(CupertinoIcons.play_arrow_solid, size: 14, color: Colors.white),
                                SizedBox(width: 6),
                                Text(
                                  'TRANSITION',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Responsive Multi-View Grid
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final count = sortedScenes.length;

                        // Calculate optimal landscape grid columns
                        int columns;
                        if (width > 900) {
                          columns = count <= 6 ? 3 : (count <= 8 ? 4 : 5);
                        } else if (width > 600) {
                          columns = count <= 4 ? 2 : (count <= 6 ? 3 : 4);
                        } else {
                          columns = count <= 4 ? 2 : 3;
                        }

                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 64.0),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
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
            );
          },
        ),
      ),
    );
  }
}
