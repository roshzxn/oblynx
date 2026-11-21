import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';
import 'package:obs_blade/utils/routing_helper.dart';

import '../../../shared/design/design.dart';
import '../../../shared/general/base/adaptive_switch.dart';
import '../../../shared/general/hive_builder.dart';
import '../../../shared/general/transculent_cupertino_navbar_wrapper.dart';
import '../../../stores/views/canvas_view.dart';
import '../../../types/enums/hive_keys.dart';
import '../../../types/enums/settings_keys.dart';
import '../../../utils/display_helper.dart';
import '../widgets/action_block.dart/action_block.dart';
import '../widgets/action_block.dart/block_entry.dart';

class DashboardCustomisationView extends StatelessWidget {
  const DashboardCustomisationView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HiveBuilder<dynamic>(
        hiveKey: HiveKeys.Settings,
        builder: (context, settingsBox, child) => TransculentCupertinoNavBarWrapper(
          previousTitle: 'Settings',
          title: 'Customisation',
          listViewChildren: [
            const StaggeredEntrance(
              scaleFrom: 0.985,
              index: 0,
              child: ActionBlock(
                dense: true,
                description:
                    'Change the order of the elements on the Dashboard.',
                blockEntries: [
                  BlockEntry(
                    leading: CupertinoIcons.rectangle_3_offgrid_fill,
                    leadingSize: 28.0,
                    title: 'Elements Order',
                    navigateTo:
                        SettingsTabRoutingKeys.DashboardCustomisationOrder,
                  ),
                ],
              ),
            ),
            StaggeredEntrance(
              scaleFrom: 0.985,
              index: 1,
              child: ActionBlock(
                title: 'Features',
                blockEntries: [
                  BlockEntry(
                    leading: CupertinoIcons.profile_circled,
                    leadingSize: 30.0,
                    title: 'Profiles',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.ExposeProfile.name,
                        defaultValue: false,
                      ),
                      onChanged: (exposeProfile) {
                        settingsBox.put(
                          SettingsKeys.ExposeProfile.name,
                          exposeProfile,
                        );
                      },
                    ),
                  ),
                  BlockEntry(
                    leading: CupertinoIcons.collections_solid,
                    leadingSize: 26.0,
                    title: 'Scene Collections',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.ExposeSceneCollection.name,
                        defaultValue: false,
                      ),
                      onChanged: (exposeSceneCollection) {
                        settingsBox.put(
                          SettingsKeys.ExposeSceneCollection.name,
                          exposeSceneCollection,
                        );
                      },
                    ),
                  ),
                  BlockEntry(
                    leading: CupertinoIcons.rectangle_on_rectangle,
                    leadingSize: 26.0,
                    title: 'Canvases',
                    help:
                        'Shows a canvas picker above the scenes when OBS has more than one canvas (e.g. a vertical one from Aitum Vertical, OBS 32.1 or newer). Picking another canvas shows its scenes, preview and scene items. With the Aitum Vertical plugin you can also switch its live scene and start its stream, recording and backtrack - otherwise it is view only and the live scene is set in OBS.',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.ExposeCanvasSwitcher.name,
                        defaultValue: true,
                      ),
                      onChanged: (exposeCanvasSwitcher) {
                        settingsBox.put(
                          SettingsKeys.ExposeCanvasSwitcher.name,
                          exposeCanvasSwitcher,
                        );

                        /// Hidden picker = no way back from another
                        /// canvas, so return to the main one
                        final getIt = GetIt.instance;
                        if (!exposeCanvasSwitcher &&
                            getIt.isRegistered<CanvasViewStore>() &&
                            getIt
                                .checkLazySingletonInstanceExists<
                                  CanvasViewStore
                                >()) {
                          getIt<CanvasViewStore>().viewCanvas(null);
                        }
                      },
                    ),
                  ),
                  BlockEntry(
                    leading: CupertinoIcons.music_note_list,
                    leadingSize: 28.0,
                    title: 'Media Hub',
                    help:
                        'Adds a Media tab next to Scene Items and Audio (a card below them on tablets): every media source as a soundboard pad - tap to play from the start - plus a list with full playback controls. While active, scene item rows leave media playback to the hub.',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.ExposeMediaHub.name,
                        defaultValue: true,
                      ),
                      onChanged: (exposeMediaHub) {
                        settingsBox.put(
                          SettingsKeys.ExposeMediaHub.name,
                          exposeMediaHub,
                        );
                      },
                    ),
                  ),
                  BlockEntry(
                    leading: Icons.live_tv_rounded,
                    leadingSize: 28.0,
                    title: 'Streaming Controls',
                    help:
                        'If active, the streaming actions (start/stop) will be exposed in the dashboard view rather than in the action menu of the app bar. Makes it more accessible.',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.ExposeStreamingControls.name,
                        defaultValue: false,
                      ),
                      onChanged: (exposeStreamingControls) {
                        settingsBox.put(
                          SettingsKeys.ExposeStreamingControls.name,
                          exposeStreamingControls,
                        );
                      },
                    ),
                  ),
                  BlockEntry(
                    leading: CupertinoIcons.recordingtape,
                    leadingSize: 30.0,
                    title: 'Recording Controls',
                    help:
                        'If active, the recording actions (start/stop/pause) will be exposed in the dashboard view rather than in the action menu of the app bar. Makes it more accessible.',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.ExposeRecordingControls.name,
                        defaultValue: false,
                      ),
                      onChanged: (exposeRecordingControls) {
                        settingsBox.put(
                          SettingsKeys.ExposeRecordingControls.name,
                          exposeRecordingControls,
                        );
                      },
                    ),
                  ),
                  BlockEntry(
                    leading: CupertinoIcons.reply_thick_solid,
                    leadingSize: 28.0,
                    title: 'Replay Controls',
                    help:
                        'If active, the replay buffer actions (start/stop/save) will be exposed in the dashboard view rather than in the action menu of the app bar. Makes it more accessible.',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.ExposeReplayBufferControls.name,
                        defaultValue: false,
                      ),
                      onChanged: (exposeReplayBufferControls) {
                        settingsBox.put(
                          SettingsKeys.ExposeReplayBufferControls.name,
                          exposeReplayBufferControls,
                        );
                      },
                    ),
                  ),
                  BlockEntry(
                    leading: CupertinoIcons.square_grid_3x2_fill,
                    leadingSize: 28.0,
                    title: 'Hotkeys',
                    help:
                        'If active, the hotkey button will be added to the dashboard which enables you to list all available OBS hotkeys and trigger them. Enables more precise interaction with OBS, usually only needed for power users.',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.ExposeHotkeys.name,
                        defaultValue: false,
                      ),
                      onChanged: (exposeHotkeys) {
                        settingsBox.put(
                          SettingsKeys.ExposeHotkeys.name,
                          exposeHotkeys,
                        );
                      },
                    ),
                  ),
                  BlockEntry(
                    leading: CupertinoIcons.person_2_square_stack,
                    leadingSize: 30.0,
                    title: 'Scene Preview',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.ExposeScenePreview.name,
                        defaultValue: true,
                      ),
                      onChanged: (exposeScenePreview) {
                        settingsBox.put(
                          SettingsKeys.ExposeScenePreview.name,
                          exposeScenePreview,
                        );
                      },
                    ),
                  ),
                  BlockEntry(
                    leading: CupertinoIcons.memories,
                    leadingSize: 30.0,
                    title: 'Input Sync',
                    help:
                        'In the advanced settings section for an audio input in OBS, you can adjust "Sync Offset" to align potential delays of other elements with your audio input so they get in sync again.\n\nTurning this on will expose this value for each audio input which also enables it to adjust these in the app.',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.ExposeInputAudioSyncOffset.name,
                        defaultValue: false,
                      ),
                      onChanged: (exposeInputAudioSyncOffset) {
                        settingsBox.put(
                          SettingsKeys.ExposeInputAudioSyncOffset.name,
                          exposeInputAudioSyncOffset,
                        );
                      },
                    ),
                  ),
                  BlockEntry(
                    leading: CupertinoIcons.speedometer,
                    leadingSize: 28.0,
                    title: 'OBS Stats on Dashboard',
                    help:
                        'Embeds the live OBS Stats card directly on the Home dashboard. When disabled, live stats are monitored in the dedicated OBS Stats tab.',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.ExposeDashboardStats.name,
                        defaultValue: false,
                      ),
                      onChanged: (exposeStats) {
                        settingsBox.put(
                          SettingsKeys.ExposeDashboardStats.name,
                          exposeStats,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            StaggeredEntrance(
              scaleFrom: 0.985,
              index: 2,
              child: ActionBlock(
                title: 'Scene Switcher & Stream Deck',
                blockEntries: [
                  BlockEntry(
                    leading: CupertinoIcons.photo_on_rectangle,
                    leadingSize: 26.0,
                    title: 'Live Thumbnails',
                    help:
                        'Displays live visual screenshot snapshots from OBS directly on scene buttons.',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.SceneThumbnailsEnabled.name,
                        defaultValue: true,
                      ),
                      onChanged: (val) {
                        settingsBox.put(
                          SettingsKeys.SceneThumbnailsEnabled.name,
                          val,
                        );
                      },
                    ),
                  ),
                  BlockEntry(
                    leading: CupertinoIcons.rectangle_split_3x1,
                    leadingSize: 26.0,
                    title: 'Landscape Multi-View',
                    help:
                        'Automatically hides navigation controls and headers in landscape mode to display a full-screen Multi-View switcher with live previews and a floating blur navigation bar.',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.SceneLandscapeMultiView.name,
                        defaultValue: true,
                      ),
                      onChanged: (val) {
                        settingsBox.put(
                          SettingsKeys.SceneLandscapeMultiView.name,
                          val,
                        );
                      },
                    ),
                  ),
                  BlockEntry(
                    leading: CupertinoIcons.shield_fill,
                    leadingSize: 26.0,
                    title: 'Switch Protection',
                    help:
                        'Require single-tap, double-tap, long-press, or a confirmation dialog before switching the live program scene.',
                    trailing: CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      onPressed: () =>
                          _showProtectionPicker(context, settingsBox),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _protectionLabel(
                              settingsBox.get(
                                SettingsKeys.SceneSwitchProtection.name,
                                defaultValue: 'singleTap',
                              ),
                            ),
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).extension<AppTextColors>()!.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            CupertinoIcons.chevron_right,
                            size: 14,
                            color: Theme.of(
                              context,
                            ).extension<AppTextColors>()!.textTertiary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  BlockEntry(
                    leading: CupertinoIcons.square_grid_2x2,
                    leadingSize: 26.0,
                    title: 'Grid Columns',
                    help:
                        'Number of columns for scene buttons on the dashboard (Auto, 2, 3, 4, 5).',
                    trailing: CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      onPressed: () => _showColumnsPicker(context, settingsBox),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            settingsBox.get(
                                      SettingsKeys.SceneGridColumns.name,
                                      defaultValue: 0,
                                    ) ==
                                    0
                                ? 'Auto-fit'
                                : '${settingsBox.get(SettingsKeys.SceneGridColumns.name)} Columns',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).extension<AppTextColors>()!.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            CupertinoIcons.chevron_right,
                            size: 14,
                            color: Theme.of(
                              context,
                            ).extension<AppTextColors>()!.textTertiary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            StaggeredEntrance(
              scaleFrom: 0.985,
              index: 3,
              child: ActionBlock(
                title: 'Performance & Display',
                blockEntries: [
                  BlockEntry(
                    leading: CupertinoIcons.bolt_horizontal_circle_fill,
                    leadingSize: 28.0,
                    title: 'High Refresh Rate (90Hz / 120Hz)',
                    help:
                        'Requests the display to run at its highest native refresh rate (90Hz, 120Hz ProMotion, or 144Hz) for ultra-smooth scrolling and animations.',
                    trailing: BaseAdaptiveSwitch(
                      value: settingsBox.get(
                        SettingsKeys.HighRefreshRateEnabled.name,
                        defaultValue: true,
                      ),
                      onChanged: (val) {
                        settingsBox.put(
                          SettingsKeys.HighRefreshRateEnabled.name,
                          val,
                        );
                        DisplayHelper.setHighRefreshRate(val);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _protectionLabel(dynamic val) => switch (val) {
    'doubleTap' => 'Double Tap',
    'longPress' => 'Long Press',
    'confirm' => 'Confirmation',
    _ => 'Single Tap',
  };

  void _showProtectionPicker(BuildContext context, Box<dynamic> settingsBox) {
    final current =
        settingsBox.get(
              SettingsKeys.SceneSwitchProtection.name,
              defaultValue: 'singleTap',
            )
            as String;

    showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Accidental Switch Protection'),
        message: const Text('Choose gesture required to switch live scenes'),
        actions: [
          CupertinoActionSheetAction(
            isDefaultAction: current == 'singleTap',
            onPressed: () {
              settingsBox.put(
                SettingsKeys.SceneSwitchProtection.name,
                'singleTap',
              );
              Navigator.pop(context);
            },
            child: const Text('Single Tap (Immediate)'),
          ),
          CupertinoActionSheetAction(
            isDefaultAction: current == 'doubleTap',
            onPressed: () {
              settingsBox.put(
                SettingsKeys.SceneSwitchProtection.name,
                'doubleTap',
              );
              Navigator.pop(context);
            },
            child: const Text('Double Tap (Safety Tap)'),
          ),
          CupertinoActionSheetAction(
            isDefaultAction: current == 'longPress',
            onPressed: () {
              settingsBox.put(
                SettingsKeys.SceneSwitchProtection.name,
                'longPress',
              );
              Navigator.pop(context);
            },
            child: const Text('Long Press (Hold 500ms)'),
          ),
          CupertinoActionSheetAction(
            isDefaultAction: current == 'confirm',
            onPressed: () {
              settingsBox.put(
                SettingsKeys.SceneSwitchProtection.name,
                'confirm',
              );
              Navigator.pop(context);
            },
            child: const Text('Confirmation Dialog'),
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

  void _showColumnsPicker(BuildContext context, Box<dynamic> settingsBox) {
    final current =
        settingsBox.get(SettingsKeys.SceneGridColumns.name, defaultValue: 0)
            as int;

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
}
