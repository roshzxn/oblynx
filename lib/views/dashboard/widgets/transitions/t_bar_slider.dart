import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import '../../../../shared/design/design.dart';
import '../../../../stores/shared/network.dart';
import '../../../../stores/views/dashboard.dart';
import '../../../../types/enums/request_type.dart';
import '../../../../utils/network_helper.dart';

class TBarSlider extends StatefulWidget {
  final bool isVertical;
  final double height;
  final double width;

  const TBarSlider({
    super.key,
    this.isVertical = true,
    this.height = 180.0,
    this.width = 72.0,
  });

  @override
  State<TBarSlider> createState() => _TBarSliderState();
}

class _TBarSliderState extends State<TBarSlider>
    with SingleTickerProviderStateMixin {
  double _position = 0.0;
  bool _isDragging = false;
  int _lastHapticTick = 0;
  DateTime? _lastSendTime;
  Timer? _resetTimer;
  late final AnimationController _animController;
  Animation<double>? _anim;

  @override
  void initState() {
    super.initState();
    _animController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 200),
        )..addListener(() {
          if (_anim != null) {
            setState(() {
              _position = _anim!.value;
            });
          }
        });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureStudioMode();
    });
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  String? _resolveTargetScene(DashboardStore dashboardStore) {
    if (dashboardStore.studioModePreviewSceneName != null &&
        dashboardStore.studioModePreviewSceneName !=
            dashboardStore.activeSceneName) {
      return dashboardStore.studioModePreviewSceneName;
    }
    final scenes = dashboardStore.scenes;
    if (scenes != null && scenes.isNotEmpty) {
      final other = scenes.firstWhere(
        (s) => s.sceneName != dashboardStore.activeSceneName,
        orElse: () => scenes.first,
      );
      return other.sceneName;
    }
    return null;
  }

  void _primePreviewScene(DashboardStore dashboardStore) {
    if (dashboardStore.studioModePreviewSceneName == null ||
        dashboardStore.studioModePreviewSceneName ==
            dashboardStore.activeSceneName) {
      final target = _resolveTargetScene(dashboardStore);
      if (target != null && target != dashboardStore.activeSceneName) {
        dashboardStore.setStudioModePreviewSceneName(target);
        dashboardStore.sendMutation(
          RequestType.SetCurrentPreviewScene,
          fields: {'sceneName': target},
          label: 'Set Preview for T-Bar',
        );
      }
    }
  }

  void _ensureStudioMode() {
    if (!GetIt.instance.isRegistered<DashboardStore>()) return;
    final dashboardStore = GetIt.instance<DashboardStore>();
    if (!dashboardStore.studioMode) {
      dashboardStore.sendMutation(
        RequestType.SetStudioModeEnabled,
        fields: {'studioModeEnabled': true},
        label: 'Enable Studio Mode for T-Bar',
      );
    }
    _primePreviewScene(dashboardStore);
  }

  void _animateTo(double target, {VoidCallback? onComplete}) {
    _anim = Tween<double>(begin: _position, end: target).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward(from: 0.0).then((_) {
      onComplete?.call();
    });
  }

  void _sendPosition(double pos, {required bool release}) {
    if (release) {
      if (GetIt.instance.isRegistered<DashboardStore>()) {
        final dashboardStore = GetIt.instance<DashboardStore>();
        dashboardStore.sendMutation(
          RequestType.SetTBarPosition,
          fields: {'position': pos, 'release': true},
          label: pos >= 0.85 ? 'T-Bar Complete' : 'T-Bar Release',
        );
      }
    } else {
      if (GetIt.instance.isRegistered<NetworkStore>()) {
        final session = GetIt.instance<NetworkStore>().activeSession;
        if (session != null) {
          NetworkHelper.sendRequest(
            session.socket,
            RequestType.SetTBarPosition,
            {'position': pos, 'release': false},
          );
        }
      }
    }
  }

  void _commitTransition() {
    if (!GetIt.instance.isRegistered<DashboardStore>()) return;
    final dashboardStore = GetIt.instance<DashboardStore>();
    final targetScene = _resolveTargetScene(dashboardStore);

    if (dashboardStore.studioMode) {
      dashboardStore.sendMutation(
        RequestType.SetTBarPosition,
        fields: {'position': 1.0, 'release': true},
        label: 'T-Bar Complete',
      );
      // Trigger the Studio Mode transition to guarantee scene swap in OBS
      dashboardStore.sendMutation(
        RequestType.TriggerStudioModeTransition,
        label: 'Studio Transition',
      );
      if (targetScene != null) {
        dashboardStore.setActiveSceneName(targetScene);
      }
    } else {
      // In standard mode, switch scene directly to the target scene
      if (targetScene != null) {
        dashboardStore.setActiveSceneName(targetScene);
        dashboardStore.sendMutation(
          RequestType.SetCurrentProgramScene,
          fields: {'sceneName': targetScene},
          label: 'Scene Switch',
        );
      }
    }
  }

  void _updatePosition(double newPos, {required bool isFinal}) {
    final clamped = newPos.clamp(0.0, 1.0);

    // Provide haptic feedback at 25%, 50%, 75%, 100%
    final currentTick = (clamped * 4).round();
    if (currentTick != _lastHapticTick) {
      _lastHapticTick = currentTick;
      HapticFeedback.selectionClick();
    }

    if (isFinal) {
      _isDragging = false;
      _lastSendTime = null;

      if (clamped >= 0.85) {
        // Complete transition to program and swap scene
        _animateTo(
          1.0,
          onComplete: () {
            _commitTransition();
            HapticFeedback.heavyImpact();
            // After completing the swap, smooth-reset handle back to 0.0 for next transition
            _resetTimer?.cancel();
            _resetTimer = Timer(const Duration(milliseconds: 300), () {
              if (mounted) {
                _animateTo(0.0);
              }
            });
          },
        );
      } else if (clamped <= 0.15) {
        // Snap back to preview / cancel transition
        _animateTo(
          0.0,
          onComplete: () {
            _sendPosition(0.0, release: true);
            HapticFeedback.lightImpact();
          },
        );
      } else {
        // Released midway - keep at intermediate position with release: true
        setState(() => _position = clamped);
        _sendPosition(clamped, release: true);
      }
    } else {
      setState(() => _position = clamped);

      // Throttled non-blocking transmission during drag (~30ms)
      final now = DateTime.now();
      if (_lastSendTime == null ||
          now.difference(_lastSendTime!).inMilliseconds >= 30) {
        _lastSendTime = now;
        _sendPosition(clamped, release: false);
      }
    }
  }

  void _showScenePicker(BuildContext context, DashboardStore dashboardStore) {
    final scenes = dashboardStore.scenes;
    if (scenes == null || scenes.isEmpty) return;

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: const Color(0xFF1E1E22),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              child: Text(
                'SELECT PREVIEW SCENE',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                  color: Colors.white70,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: scenes.length,
                itemBuilder: (ctx, i) {
                  final sc = scenes[i];
                  final isCurrentPvw =
                      sc.sceneName == dashboardStore.studioModePreviewSceneName;
                  final isCurrentPgm =
                      sc.sceneName == dashboardStore.activeSceneName;

                  return ListTile(
                    dense: true,
                    title: Text(
                      sc.sceneName,
                      style: TextStyle(
                        color: isCurrentPvw
                            ? Colors.greenAccent
                            : isCurrentPgm
                            ? Colors.redAccent
                            : Colors.white,
                        fontWeight: isCurrentPvw || isCurrentPgm
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    subtitle: isCurrentPgm
                        ? const Text(
                            'Current Program (Live)',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.redAccent,
                            ),
                          )
                        : isCurrentPvw
                        ? const Text(
                            'Current Preview',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.greenAccent,
                            ),
                          )
                        : null,
                    trailing: isCurrentPvw
                        ? const Icon(
                            CupertinoIcons.checkmark_alt,
                            color: Colors.greenAccent,
                            size: 18,
                          )
                        : null,
                    onTap: () {
                      dashboardStore.setStudioModePreviewSceneName(
                        sc.sceneName,
                      );
                      dashboardStore.sendMutation(
                        RequestType.SetCurrentPreviewScene,
                        fields: {'sceneName': sc.sceneName},
                        label: 'Set Preview Scene',
                      );
                      Navigator.of(ctx).pop();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColors = theme.extension<AppStatusColors>()!;
    final textColors = theme.extension<AppTextColors>()!;

    return widget.isVertical
        ? _buildVerticalLayout(context, statusColors, textColors)
        : _buildHorizontalLayout(context, statusColors, textColors);
  }

  Widget _buildVerticalLayout(
    BuildContext context,
    AppStatusColors statusColors,
    AppTextColors textColors,
  ) {
    return Container(
      width: widget.width,
      height: widget.height,
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.40),
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
          width: 1.0,
        ),
      ),
      child: Column(
        children: [
          // Program label and percentage (Top)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'PGM',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: statusColors.program,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${(_position * 100).toInt()}%',
                style: TextStyle(
                  fontSize: 9,
                  fontFamily: 'monospace',
                  color: textColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Vertical T-Bar Track
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final trackHeight = constraints.maxHeight;
                const handleHeight = 30.0;
                final travelDistance = (trackHeight - handleHeight).clamp(
                  1.0,
                  double.infinity,
                );

                void handleTouch(Offset localPos, bool isFinal) {
                  // Touch mapping: when touch is at handleHeight/2 -> 1.0 (top); at trackHeight - handleHeight/2 -> 0.0 (bottom)
                  final normalized =
                      1.0 - ((localPos.dy - handleHeight / 2) / travelDistance);
                  _updatePosition(normalized, isFinal: isFinal);
                }

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    _animController.stop();
                    _ensureStudioMode();
                    handleTouch(details.localPosition, false);
                  },
                  onTapUp: (details) {
                    handleTouch(details.localPosition, true);
                  },
                  onVerticalDragStart: (details) {
                    _animController.stop();
                    setState(() => _isDragging = true);
                    _ensureStudioMode();
                    handleTouch(details.localPosition, false);
                  },
                  onVerticalDragUpdate: (details) {
                    handleTouch(details.localPosition, false);
                  },
                  onVerticalDragEnd: (_) {
                    _updatePosition(_position, isFinal: true);
                  },
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      // Track background groove
                      Center(
                        child: Container(
                          width: 8.0,
                          decoration: BoxDecoration(
                            color: Colors.white12,
                            borderRadius: BorderRadius.circular(4.0),
                          ),
                        ),
                      ),

                      // Tick notches at 25%, 50%, 75%
                      ...[0.25, 0.50, 0.75].map((tick) {
                        return Positioned(
                          bottom:
                              (tick * travelDistance) + (handleHeight / 2) - 1,
                          left: 4,
                          right: 4,
                          child: Container(
                            height: 2.0,
                            color: tick == 0.50
                                ? Colors.white38
                                : Colors.white12,
                          ),
                        );
                      }),

                      // Filled active progression
                      Center(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 8.0,
                            height: (trackHeight * _position).clamp(
                              0.0,
                              trackHeight,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  statusColors.live,
                                  statusColors.program,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(4.0),
                            ),
                          ),
                        ),
                      ),

                      // Draggable T-Bar Handle
                      Positioned(
                        bottom: _position * travelDistance,
                        left: 0,
                        right: 0,
                        child: AnimatedContainer(
                          duration: _isDragging
                              ? Duration.zero
                              : const Duration(milliseconds: 100),
                          height: handleHeight,
                          decoration: BoxDecoration(
                            color: _isDragging
                                ? Colors.white
                                : const Color(0xFF2C2C2E),
                            borderRadius: BorderRadius.circular(8.0),
                            border: Border.all(
                              color: _isDragging
                                  ? statusColors.program
                                  : Colors.white54,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    (_isDragging
                                            ? statusColors.program
                                            : Colors.black)
                                        .withValues(alpha: 0.5),
                                blurRadius: 8.0,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 22.0,
                                  height: 2.5,
                                  decoration: BoxDecoration(
                                    color: _isDragging
                                        ? Colors.black87
                                        : Colors.white54,
                                    borderRadius: BorderRadius.circular(1.0),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Container(
                                  width: 16.0,
                                  height: 2.5,
                                  decoration: BoxDecoration(
                                    color: _isDragging
                                        ? Colors.black54
                                        : Colors.white38,
                                    borderRadius: BorderRadius.circular(1.0),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),

          // Preview label (Bottom) - interactive scene picker
          GestureDetector(
            onTap: () {
              if (GetIt.instance.isRegistered<DashboardStore>()) {
                _showScenePicker(context, GetIt.instance<DashboardStore>());
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'PVW',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: statusColors.live,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      CupertinoIcons.chevron_down,
                      size: 8,
                      color: statusColors.live,
                    ),
                  ],
                ),
                if (GetIt.instance.isRegistered<DashboardStore>())
                  Observer(
                    builder: (_) {
                      final store = GetIt.instance<DashboardStore>();
                      final sceneName =
                          store.studioModePreviewSceneName ??
                          _resolveTargetScene(store);
                      if (sceneName == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 1.0),
                        child: Text(
                          sceneName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 8,
                            color: textColors.textTertiary,
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalLayout(
    BuildContext context,
    AppStatusColors statusColors,
    AppTextColors textColors,
  ) {
    return Container(
      width: widget.width,
      height: widget.height,
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.40),
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          // Preview label (Left) - interactive scene picker
          GestureDetector(
            onTap: () {
              if (GetIt.instance.isRegistered<DashboardStore>()) {
                _showScenePicker(context, GetIt.instance<DashboardStore>());
              }
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'PVW',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: statusColors.live,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  CupertinoIcons.chevron_down,
                  size: 8,
                  color: statusColors.live,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Horizontal T-Bar Track
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final trackWidth = constraints.maxWidth;
                const handleWidth = 30.0;
                final travelDistance = (trackWidth - handleWidth).clamp(
                  1.0,
                  double.infinity,
                );

                void handleTouch(Offset localPos, bool isFinal) {
                  final normalized =
                      (localPos.dx - handleWidth / 2) / travelDistance;
                  _updatePosition(normalized, isFinal: isFinal);
                }

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    _animController.stop();
                    _ensureStudioMode();
                    handleTouch(details.localPosition, false);
                  },
                  onTapUp: (details) {
                    handleTouch(details.localPosition, true);
                  },
                  onHorizontalDragStart: (details) {
                    _animController.stop();
                    setState(() => _isDragging = true);
                    _ensureStudioMode();
                    handleTouch(details.localPosition, false);
                  },
                  onHorizontalDragUpdate: (details) {
                    handleTouch(details.localPosition, false);
                  },
                  onHorizontalDragEnd: (_) {
                    _updatePosition(_position, isFinal: true);
                  },
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      // Track background groove
                      Center(
                        child: Container(
                          height: 8.0,
                          decoration: BoxDecoration(
                            color: Colors.white12,
                            borderRadius: BorderRadius.circular(4.0),
                          ),
                        ),
                      ),

                      // Filled active progression
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          height: 8.0,
                          width: (trackWidth * _position).clamp(
                            0.0,
                            trackWidth,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [statusColors.live, statusColors.program],
                            ),
                            borderRadius: BorderRadius.circular(4.0),
                          ),
                        ),
                      ),

                      // Draggable T-Bar Handle
                      Positioned(
                        left: _position * travelDistance,
                        top: 0,
                        bottom: 0,
                        child: AnimatedContainer(
                          duration: _isDragging
                              ? Duration.zero
                              : const Duration(milliseconds: 100),
                          width: handleWidth,
                          decoration: BoxDecoration(
                            color: _isDragging
                                ? Colors.white
                                : const Color(0xFF2C2C2E),
                            borderRadius: BorderRadius.circular(8.0),
                            border: Border.all(
                              color: _isDragging
                                  ? statusColors.program
                                  : Colors.white54,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    (_isDragging
                                            ? statusColors.program
                                            : Colors.black)
                                        .withValues(alpha: 0.5),
                                blurRadius: 8.0,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  height: 20.0,
                                  width: 2.5,
                                  decoration: BoxDecoration(
                                    color: _isDragging
                                        ? Colors.black87
                                        : Colors.white54,
                                    borderRadius: BorderRadius.circular(1.0),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Container(
                                  height: 14.0,
                                  width: 2.5,
                                  decoration: BoxDecoration(
                                    color: _isDragging
                                        ? Colors.black54
                                        : Colors.white38,
                                    borderRadius: BorderRadius.circular(1.0),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),

          // Program label (Right)
          Text(
            'PGM',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: statusColors.program,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '${(_position * 100).toInt()}%',
            style: TextStyle(
              fontSize: 10,
              fontFamily: 'monospace',
              color: textColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
