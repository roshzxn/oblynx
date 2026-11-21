import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import '../../../../../shared/design/design.dart';
import '../../../../../shared/dialogs/confirmation.dart';
import '../../../../../stores/views/dashboard.dart';
import '../../../../../stores/views/scene_thumbnail_service.dart';
import '../../../../../types/classes/api/scene.dart';
import '../../../../../types/enums/request_type.dart';
import '../../../../../utils/modal_handler.dart';
import '../../../../../utils/scene_customization_helper.dart';
import 'scene_customize_dialog.dart';

class StreamDeckSceneButton extends StatefulWidget {
  final Scene scene;
  final bool visible;
  final VoidCallback onVisibilityTap;
  final double height;
  final double width;
  final bool isLandscape;

  const StreamDeckSceneButton({
    super.key,
    required this.scene,
    required this.visible,
    required this.onVisibilityTap,
    this.height = 100.0,
    this.width = 100.0,
    this.isLandscape = false,
  });

  @override
  State<StreamDeckSceneButton> createState() => _StreamDeckSceneButtonState();
}

class _StreamDeckSceneButtonState extends State<StreamDeckSceneButton>
    with SingleTickerProviderStateMixin {
  bool _tapArmed = false;
  Timer? _armTimer;
  late AnimationController _holdController;
  DateTime? _lastStudioTapTime;

  @override
  void initState() {
    super.initState();
    _holdController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _armTimer?.cancel();
    _holdController.dispose();
    super.dispose();
  }

  void _triggerSwitch() {
    HapticFeedback.mediumImpact();
    final dashboardStore = GetIt.instance<DashboardStore>();

    if (dashboardStore.studioMode) {
      dashboardStore.setStudioModePreviewSceneName(widget.scene.sceneName);
      dashboardStore.sendMutation(
        RequestType.SetCurrentPreviewScene,
        fields: {'sceneName': widget.scene.sceneName},
        label: 'Preview scene switch',
      );
    } else {
      dashboardStore.setActiveSceneName(widget.scene.sceneName);
      dashboardStore.sendMutation(
        RequestType.SetCurrentProgramScene,
        fields: {'sceneName': widget.scene.sceneName},
        label: 'Scene switch',
      );
    }
  }

  void _handleTap(String protection) {
    final dashboardStore = GetIt.instance<DashboardStore>();
    if (dashboardStore.editSceneVisibility) {
      widget.onVisibilityTap();
      return;
    }

    // In Studio Mode:
    // - If scene is already in Preview, tap transitions it to live Program
    // - Double-tap executes quick transition directly
    // - Otherwise, sets scene as Preview
    if (dashboardStore.studioMode) {
      final bool isCurrentPreview =
          dashboardStore.studioModePreviewSceneName == widget.scene.sceneName;

      if (isCurrentPreview) {
        HapticFeedback.heavyImpact();
        dashboardStore.sendMutation(
          RequestType.TriggerStudioModeTransition,
          label: 'Studio Transition',
        );
        dashboardStore.setActiveSceneName(widget.scene.sceneName);
        return;
      }

      final now = DateTime.now();
      final isDoubleTap =
          _lastStudioTapTime != null &&
          now.difference(_lastStudioTapTime!).inMilliseconds < 450;
      _lastStudioTapTime = now;

      if (isDoubleTap) {
        HapticFeedback.heavyImpact();
        dashboardStore.setStudioModePreviewSceneName(widget.scene.sceneName);
        dashboardStore.sendMutation(
          RequestType.SetCurrentPreviewScene,
          fields: {'sceneName': widget.scene.sceneName},
          label: 'Preview scene switch',
        );
        dashboardStore.sendMutation(
          RequestType.TriggerStudioModeTransition,
          label: 'Quick Transition',
        );
        return;
      }

      _triggerSwitch();
      return;
    }

    switch (protection) {
      case 'doubleTap':
        if (_tapArmed) {
          _armTimer?.cancel();
          setState(() => _tapArmed = false);
          _triggerSwitch();
        } else {
          setState(() => _tapArmed = true);
          _armTimer = Timer(const Duration(milliseconds: 1500), () {
            if (mounted) setState(() => _tapArmed = false);
          });
        }
        break;

      case 'confirm':
        final customization = SceneCustomizationHelper.getCustomization(
          widget.scene.sceneName,
        );
        final displayName =
            customization?.customAlias ?? widget.scene.sceneName;

        ModalHandler.showBaseDialog(
          context: context,
          dialogWidget: ConfirmationDialog(
            title: 'Switch Scene',
            body: 'Switch live to "$displayName"?',
            onOk: (_) => _triggerSwitch(),
          ),
        );
        break;

      case 'longPress':
        // Tap gives hint that long press is required
        setState(() => _tapArmed = true);
        _armTimer?.cancel();
        _armTimer = Timer(const Duration(milliseconds: 1200), () {
          if (mounted) setState(() => _tapArmed = false);
        });
        break;

      case 'singleTap':
      default:
        _triggerSwitch();
        break;
    }
  }

  void _openCustomizeDialog() {
    showDialog<bool>(
      context: context,
      builder: (context) =>
          SceneCustomizeDialog(sceneName: widget.scene.sceneName),
    ).then((changed) {
      if (changed == true && mounted) {
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final dashboardStore = GetIt.instance<DashboardStore>();
    final theme = Theme.of(context);
    final statusColors = theme.extension<AppStatusColors>()!;
    final textColors = theme.extension<AppTextColors>()!;

    return Observer(
      builder: (context) {
        final bool studioMode = dashboardStore.studioMode;
        final bool isProgram =
            dashboardStore.activeSceneName == widget.scene.sceneName;
        final bool isPreview =
            studioMode &&
            dashboardStore.studioModePreviewSceneName == widget.scene.sceneName;

        final customization = SceneCustomizationHelper.getCustomization(
          widget.scene.sceneName,
        );
        final customColor = customization?.color;
        final customIcon = customization?.icon;
        final displayName =
            customization?.customAlias ?? widget.scene.sceneName;
        final protection = SceneCustomizationHelper.getSwitchProtection();

        // Get live thumbnail if available
        final thumbnailService =
            GetIt.instance.isRegistered<SceneThumbnailService>()
            ? GetIt.instance<SceneThumbnailService>()
            : null;
        final thumbnailBytes =
            thumbnailService?.thumbnails[widget.scene.sceneName];

        // Border styling
        Color borderColor = Colors.transparent;
        double borderWidth = 1.0;
        List<BoxShadow>? shadows;

        if (isProgram) {
          borderColor = statusColors.program;
          borderWidth = 2.5;
          shadows = [
            BoxShadow(
              color: statusColors.program.withValues(alpha: 0.5),
              blurRadius: 10,
              spreadRadius: 1,
            ),
          ];
        } else if (isPreview) {
          borderColor = statusColors.live.withValues(alpha: 0.9);
          borderWidth = 2.0;
          shadows = [
            BoxShadow(
              color: statusColors.live.withValues(alpha: 0.4),
              blurRadius: 8,
            ),
          ];
        } else if (customColor != null) {
          borderColor = customColor.withValues(alpha: 0.6);
          borderWidth = 1.5;
        } else {
          borderColor = theme.dividerColor.withValues(alpha: 0.25);
        }

        return GestureDetector(
          onSecondaryTap: _openCustomizeDialog,
          onLongPress: (protection != 'longPress' && !studioMode)
              ? _openCustomizeDialog
              : null,
          onLongPressStart: (_) {
            if (protection == 'longPress' &&
                !studioMode &&
                !dashboardStore.editSceneVisibility) {
              _holdController.forward();
              _holdController.addStatusListener((status) {
                if (status == AnimationStatus.completed) {
                  _triggerSwitch();
                  _holdController.reset();
                  if (mounted) setState(() => _tapArmed = false);
                }
              });
            }
          },
          onLongPressEnd: (_) {
            if (protection == 'longPress') {
              _holdController.reset();
            }
          },
          child: Pressable(
            onTap: () => _handleTap(protection),
            child: Container(
              height: widget.height,
              width: widget.width,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14.0),
                border: Border.all(color: borderColor, width: borderWidth),
                boxShadow: shadows,
                color: theme.cardColor,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14.0 - borderWidth),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Live Thumbnail Preview Background
                    if (thumbnailBytes != null)
                      Image.memory(
                        thumbnailBytes,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        cacheWidth: 240,
                      ),

                    // Dark gradient overlay for readable text and tactile Stream Deck look
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: thumbnailBytes != null
                              ? [
                                  Colors.black.withValues(alpha: 0.40),
                                  Colors.black.withValues(alpha: 0.85),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.05),
                                  Colors.black.withValues(alpha: 0.40),
                                ],
                        ),
                      ),
                    ),

                    // Custom Color Top Accent Bar (if color assigned)
                    if (customColor != null)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 3.5,
                        child: Container(
                          decoration: BoxDecoration(
                            color: customColor,
                            boxShadow: [
                              BoxShadow(
                                color: customColor.withValues(alpha: 0.7),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Central Content: Icon + Label
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6.0,
                        vertical: 8.0,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (customIcon != null) ...[
                            Icon(
                              customIcon,
                              size: widget.height > 110 ? 28.0 : 22.0,
                              color:
                                  customColor ??
                                  Colors.white.withValues(alpha: 0.9),
                              shadows: const [
                                Shadow(color: Colors.black, blurRadius: 4),
                              ],
                            ),
                            const SizedBox(height: 4),
                          ],
                          Text(
                            displayName,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: widget.height > 110 ? 13.0 : 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: Colors.white,
                              shadows: const [
                                Shadow(color: Colors.black, blurRadius: 6),
                                Shadow(color: Colors.black87, blurRadius: 2),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Top-Right: Broadcast Tally Badge (PGM / PVW)
                    if (studioMode && (isProgram || isPreview))
                      Positioned(
                        top: 6.0,
                        right: 6.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5.0,
                            vertical: 2.0,
                          ),
                          decoration: BoxDecoration(
                            color: isProgram
                                ? statusColors.program
                                : statusColors.live,
                            borderRadius: BorderRadius.circular(4.0),
                            boxShadow: const [
                              BoxShadow(color: Colors.black45, blurRadius: 4),
                            ],
                          ),
                          child: Text(
                            isProgram ? 'PGM' : 'PVW',
                            style: const TextStyle(
                              fontSize: 9.0,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      )
                    else if (isProgram)
                      Positioned(
                        top: 6.0,
                        right: 6.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5.0,
                            vertical: 2.0,
                          ),
                          decoration: BoxDecoration(
                            color: statusColors.program,
                            borderRadius: BorderRadius.circular(4.0),
                            boxShadow: const [
                              BoxShadow(color: Colors.black45, blurRadius: 4),
                            ],
                          ),
                          child: const Text(
                            'LIVE',
                            style: TextStyle(
                              fontSize: 9.0,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),

                    // Bottom-Right: Customize Quick Action Button (edit mode only)
                    if (dashboardStore.editSceneVisibility)
                      Positioned(
                        bottom: 4.0,
                        right: 4.0,
                        child: GestureDetector(
                          onTap: _openCustomizeDialog,
                          child: Container(
                            padding: const EdgeInsets.all(4.0),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black.withValues(alpha: 0.65),
                            ),
                            child: const Icon(
                              CupertinoIcons.pencil,
                              size: 12.0,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),

                    // Accidental Switch Protection Indicator Overlay
                    if (_tapArmed && protection == 'doubleTap')
                      Container(
                        color: Colors.black.withValues(alpha: 0.75),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(4.0),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.touch_app,
                              color: Colors.amber,
                              size: 22,
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Tap again',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (_tapArmed && protection == 'longPress')
                      Container(
                        color: Colors.black.withValues(alpha: 0.75),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(4.0),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.hourglass_bottom,
                              color: Colors.amber,
                              size: 22,
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Hold to switch',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Long Press Progress Animation Ring
                    if (protection == 'longPress')
                      AnimatedBuilder(
                        animation: _holdController,
                        builder: (context, child) {
                          if (_holdController.value == 0)
                            return const SizedBox.shrink();
                          return Positioned.fill(
                            child: CircularProgressIndicator(
                              value: _holdController.value,
                              strokeWidth: 3.5,
                              color: statusColors.program,
                              backgroundColor: Colors.transparent,
                            ),
                          );
                        },
                      ),

                    // Scene Visibility toggle badge (when editing scene visibility)
                    if (dashboardStore.editSceneVisibility)
                      Positioned(
                        top: 6.0,
                        left: 6.0,
                        child: Container(
                          padding: const EdgeInsets.all(3.0),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.cardColor.withValues(alpha: 0.9),
                          ),
                          child: Icon(
                            widget.visible
                                ? Icons.visibility
                                : Icons.visibility_off,
                            size: 14.0,
                            color: widget.visible
                                ? textColors.textPrimary
                                : Colors.grey,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
