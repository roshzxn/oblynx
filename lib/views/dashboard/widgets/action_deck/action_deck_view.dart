import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import '../../../../models/macro_action.dart';
import '../../../../models/scene_customization.dart';
import '../../../../shared/design/design.dart';
import '../../../../stores/views/action_deck_store.dart';
import '../../../../stores/views/dashboard.dart';

class ActionDeckView extends StatelessWidget {
  final bool isLandscape;

  const ActionDeckView({super.key, this.isLandscape = false});

  @override
  Widget build(BuildContext context) {
    final actionDeckStore = GetIt.instance<ActionDeckStore>();
    final theme = Theme.of(context);
    final textColors = theme.extension<AppTextColors>()!;

    return Observer(
      builder: (context) {
        final actions = actionDeckStore.actions;

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            int columns;
            if (width > 900) {
              columns = 6;
            } else if (width > 600) {
              columns = 4;
            } else if (width > 360) {
              columns = 3;
            } else {
              columns = 2;
            }

            return GridView.builder(
              padding: EdgeInsets.fromLTRB(
                16.0,
                8.0,
                16.0,
                isLandscape ? 64.0 : 80.0,
              ),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 12.0,
                mainAxisSpacing: 12.0,
                childAspectRatio: 1.0,
              ),
              itemCount: actions.length + 1,
              itemBuilder: (context, index) {
                if (index == actions.length) {
                  // Add new Action button
                  return _buildAddButton(context, actionDeckStore, textColors);
                }

                final action = actions[index];
                return _ActionDeckTile(action: action);
              },
            );
          },
        );
      },
    );
  }

  Widget _buildAddButton(
    BuildContext context,
    ActionDeckStore store,
    AppTextColors textColors,
  ) {
    return GestureDetector(
      onTap: () => _showAddActionDialog(context, store),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.15),
            style: BorderStyle.solid,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.plus_circle_fill,
              size: 28,
              color: textColors.accentText.withValues(alpha: 0.8),
            ),
            const SizedBox(height: 6),
            Text(
              'Add Action',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddActionDialog(BuildContext context, ActionDeckStore store) {
    final dashboardStore = GetIt.instance<DashboardStore>();
    final scenes = dashboardStore.scenes;
    final inputs = dashboardStore.allInputs;

    MacroType selectedType = MacroType.scene;
    String selectedSceneName = scenes != null && scenes.isNotEmpty
        ? scenes.first.sceneName
        : '';
    String selectedInputName = inputs.isNotEmpty
        ? (inputs.first.inputName ?? 'Mic/Aux')
        : 'Mic/Aux';
    final titleController = TextEditingController(
      text: selectedSceneName.isNotEmpty ? selectedSceneName : 'Scene',
    );
    final hotkeyController = TextEditingController();

    void updateSuggestedTitle(MacroType type, StateSetter setDialogState) {
      setDialogState(() {
        selectedType = type;
        switch (type) {
          case MacroType.scene:
            titleController.text = selectedSceneName.isNotEmpty
                ? selectedSceneName
                : 'Scene';
            break;
          case MacroType.muteToggle:
            titleController.text = 'Mute $selectedInputName';
            break;
          case MacroType.recordToggle:
            titleController.text = 'Record';
            break;
          case MacroType.streamToggle:
            titleController.text = 'Stream';
            break;
          case MacroType.transition:
            titleController.text = 'Transition';
            break;
          case MacroType.screenshot:
            titleController.text = 'Screenshot';
            break;
          case MacroType.marker:
            titleController.text = 'Highlight';
            break;
          case MacroType.studioMode:
            titleController.text = 'Studio Mode';
            break;
          case MacroType.hotkey:
            titleController.text = 'Hotkey';
            break;
          case MacroType.media:
            titleController.text = 'Media';
            break;
          case MacroType.sourceVisibility:
            titleController.text = 'Visibility';
            break;
        }
      });
    }

    showCupertinoDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => CupertinoAlertDialog(
          title: const Text('Add Stream Deck Action'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButton<MacroType>(
                    value: selectedType,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: const Color(0xFF2C2C2E),
                    items: const [
                      DropdownMenuItem(
                        value: MacroType.scene,
                        child: Text(
                          'Scene Switch',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                      DropdownMenuItem(
                        value: MacroType.muteToggle,
                        child: Text(
                          'Toggle Audio Mute',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                      DropdownMenuItem(
                        value: MacroType.recordToggle,
                        child: Text(
                          'Toggle Recording',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                      DropdownMenuItem(
                        value: MacroType.streamToggle,
                        child: Text(
                          'Toggle Streaming',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                      DropdownMenuItem(
                        value: MacroType.transition,
                        child: Text(
                          'Studio Transition',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                      DropdownMenuItem(
                        value: MacroType.screenshot,
                        child: Text(
                          'Screenshot',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                      DropdownMenuItem(
                        value: MacroType.marker,
                        child: Text(
                          'Stream Marker',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                      DropdownMenuItem(
                        value: MacroType.studioMode,
                        child: Text(
                          'Studio Mode Toggle',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                      DropdownMenuItem(
                        value: MacroType.hotkey,
                        child: Text(
                          'OBS Hotkey',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        updateSuggestedTitle(val, setDialogState);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 10),
                if (selectedType == MacroType.scene &&
                    scenes != null &&
                    scenes.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButton<String>(
                      value: selectedSceneName.isNotEmpty
                          ? selectedSceneName
                          : scenes.first.sceneName,
                      isExpanded: true,
                      underline: const SizedBox.shrink(),
                      dropdownColor: const Color(0xFF2C2C2E),
                      items: scenes
                          .map(
                            (s) => DropdownMenuItem(
                              value: s.sceneName,
                              child: Text(
                                s.sceneName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            selectedSceneName = val;
                            titleController.text = val;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                ] else if (selectedType == MacroType.muteToggle &&
                    inputs.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButton<String>(
                      value: inputs.any((i) => i.inputName == selectedInputName)
                          ? selectedInputName
                          : (inputs.first.inputName ?? 'Mic/Aux'),
                      isExpanded: true,
                      underline: const SizedBox.shrink(),
                      dropdownColor: const Color(0xFF2C2C2E),
                      items: inputs
                          .where((i) => i.inputName != null)
                          .map(
                            (i) => DropdownMenuItem<String>(
                              value: i.inputName!,
                              child: Text(
                                i.inputName!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            selectedInputName = val;
                            titleController.text = 'Mute $val';
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                ] else if (selectedType == MacroType.hotkey) ...[
                  CupertinoTextField(
                    controller: hotkeyController,
                    placeholder:
                        'OBS Hotkey Name (e.g. OBSBasic.StartStreaming)',
                    style: const TextStyle(fontSize: 12, color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                ],
                CupertinoTextField(
                  controller: titleController,
                  placeholder: 'Button Label',
                  style: const TextStyle(fontSize: 13, color: Colors.white),
                ),
              ],
            ),
          ),
          actions: [
            CupertinoDialogAction(
              child: const Text('Cancel'),
              onPressed: () => Navigator.pop(dialogCtx),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              child: const Text('Add'),
              onPressed: () {
                final title = titleController.text.trim();
                if (title.isNotEmpty) {
                  String iconKey = 'star';
                  int colorVal = 0xFF1E88E5;
                  Map<String, dynamic> payload = {};

                  switch (selectedType) {
                    case MacroType.scene:
                      iconKey = 'camera';
                      colorVal = 0xFF1E88E5;
                      payload = {'sceneName': selectedSceneName};
                      break;
                    case MacroType.muteToggle:
                      iconKey = 'mic';
                      colorVal = 0xFFFF9800;
                      payload = {'inputName': selectedInputName};
                      break;
                    case MacroType.recordToggle:
                      iconKey = 'record';
                      colorVal = 0xFFE53935;
                      break;
                    case MacroType.streamToggle:
                      iconKey = 'broadcast';
                      colorVal = 0xFF43A047;
                      break;
                    case MacroType.transition:
                      iconKey = 'play';
                      colorVal = 0xFF8E24AA;
                      break;
                    case MacroType.screenshot:
                      iconKey = 'camera';
                      colorVal = 0xFF2196F3;
                      break;
                    case MacroType.marker:
                      iconKey = 'bookmark';
                      colorVal = 0xFFFFB300;
                      payload = {'tag': 'Highlight'};
                      break;
                    case MacroType.studioMode:
                      iconKey = 'layers';
                      colorVal = 0xFF9C27B0;
                      break;
                    case MacroType.hotkey:
                      iconKey = 'bolt';
                      colorVal = 0xFF5E35B1;
                      payload = {'hotkeyName': hotkeyController.text.trim()};
                      break;
                    case MacroType.media:
                      iconKey = 'music';
                      colorVal = 0xFF4CAF50;
                      break;
                    case MacroType.sourceVisibility:
                      iconKey = 'layers';
                      colorVal = 0xFF00ACC1;
                      break;
                  }

                  store.addAction(
                    MacroAction(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      title: title,
                      iconKey: iconKey,
                      colorValue: colorVal,
                      type: selectedType,
                      payload: payload,
                    ),
                  );
                }
                Navigator.pop(dialogCtx);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionDeckTile extends StatefulWidget {
  final MacroAction action;

  const _ActionDeckTile({required this.action});

  @override
  State<_ActionDeckTile> createState() => _ActionDeckTileState();
}

class _ActionDeckTileState extends State<_ActionDeckTile> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final action = widget.action;
    final color = Color(action.colorValue);
    final store = GetIt.instance<ActionDeckStore>();
    final dashboardStore = GetIt.instance<DashboardStore>();

    return Observer(
      builder: (context) {
        bool isActive = false;
        String? badgeText;
        Color? badgeColor;

        if (action.type == MacroType.recordToggle) {
          isActive = dashboardStore.isRecording;
          if (isActive) {
            badgeText = 'REC';
            badgeColor = Colors.redAccent;
          }
        } else if (action.type == MacroType.streamToggle) {
          isActive = dashboardStore.isLive;
          if (isActive) {
            badgeText = 'LIVE';
            badgeColor = Colors.greenAccent;
          }
        } else if (action.type == MacroType.studioMode) {
          isActive = dashboardStore.studioMode;
          if (isActive) {
            badgeText = 'STUDIO';
            badgeColor = Colors.purpleAccent;
          }
        } else if (action.type == MacroType.muteToggle) {
          final targetInput = action.payload['inputName'] as String?;
          final all = dashboardStore.allInputs;
          final matching = targetInput != null
              ? all.where((i) => i.inputName == targetInput)
              : all;
          isActive = matching.isNotEmpty ? matching.first.inputMuted : false;
          if (isActive) {
            badgeText = 'MUTED';
            badgeColor = Colors.orangeAccent;
          }
        } else if (action.type == MacroType.scene) {
          final targetScene =
              action.payload['sceneName'] as String? ?? action.title;
          if (dashboardStore.activeSceneName == targetScene) {
            isActive = true;
            badgeText = 'LIVE';
            badgeColor = Colors.redAccent;
          } else if (dashboardStore.studioMode &&
              dashboardStore.studioModePreviewSceneName == targetScene) {
            isActive = true;
            badgeText = 'PVW';
            badgeColor = Colors.greenAccent;
          }
        }

        final iconData = (action.type == MacroType.muteToggle && isActive)
            ? CupertinoIcons.speaker_slash_fill
            : (sceneIconFromName(action.iconKey) ?? CupertinoIcons.bolt_fill);

        final activeColor = isActive && badgeColor != null ? badgeColor : color;

        return GestureDetector(
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapCancel: () => setState(() => _isPressed = false),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTap: () => store.triggerAction(action),
          onLongPress: () {
            HapticFeedback.heavyImpact();
            showCupertinoModalPopup(
              context: context,
              builder: (popupCtx) => CupertinoActionSheet(
                title: Text(action.title),
                actions: [
                  CupertinoActionSheetAction(
                    isDestructiveAction: true,
                    child: const Text('Delete Action'),
                    onPressed: () {
                      store.removeAction(action.id);
                      Navigator.pop(popupCtx);
                    },
                  ),
                ],
                cancelButton: CupertinoActionSheetAction(
                  child: const Text('Cancel'),
                  onPressed: () => Navigator.pop(popupCtx),
                ),
              ),
            );
          },
          child: AnimatedScale(
            scale: _isPressed ? 0.94 : 1.0,
            duration: const Duration(milliseconds: 100),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.0),
                gradient: RadialGradient(
                  center: Alignment.topLeft,
                  radius: 1.2,
                  colors: [
                    activeColor.withValues(
                      alpha: _isPressed ? 0.50 : (isActive ? 0.40 : 0.25),
                    ),
                    const Color(0xFF1C1C1E),
                  ],
                ),
                border: Border.all(
                  color: isActive
                      ? activeColor
                      : (_isPressed ? color : color.withValues(alpha: 0.40)),
                  width: isActive || _isPressed ? 2.0 : 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: activeColor.withValues(
                      alpha: isActive ? 0.40 : (_isPressed ? 0.45 : 0.15),
                    ),
                    blurRadius: isActive || _isPressed ? 12.0 : 6.0,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  if (badgeText != null && badgeColor != null)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          badgeText,
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          iconData,
                          size: 26,
                          color: _isPressed || isActive
                              ? Colors.white
                              : color.withValues(alpha: 0.95),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6.0),
                          child: Text(
                            action.title,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
