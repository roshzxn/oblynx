import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    this.width = 70.0,
  });

  @override
  State<TBarSlider> createState() => _TBarSliderState();
}

class _TBarSliderState extends State<TBarSlider> {
  double _position = 0.0;
  bool _isDragging = false;
  int _lastHapticTick = 0;
  DateTime? _lastSendTime;

  void _ensureStudioMode() {
    final dashboardStore = GetIt.instance<DashboardStore>();
    if (!dashboardStore.studioMode) {
      dashboardStore.sendMutation(
        RequestType.SetStudioModeEnabled,
        fields: {'studioModeEnabled': true},
        label: 'Enable Studio Mode for T-Bar',
      );
    }
  }

  void _updatePosition(double newPos, {required bool isFinal}) {
    final clamped = newPos.clamp(0.0, 1.0);
    setState(() {
      _position = clamped;
    });

    // Provide haptic feedback at 0%, 50%, 100%
    final currentTick = (clamped * 4).round();
    if (currentTick != _lastHapticTick) {
      _lastHapticTick = currentTick;
      HapticFeedback.selectionClick();
    }

    final dashboardStore = GetIt.instance<DashboardStore>();

    if (isFinal) {
      _lastSendTime = null;
      if (clamped >= 0.88) {
        // Complete transition to program
        dashboardStore.sendMutation(
          RequestType.SetTBarPosition,
          fields: {'position': 1.0, 'release': true},
          label: 'T-Bar Complete',
        );
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) setState(() => _position = 0.0);
        });
      } else if (clamped <= 0.12) {
        // Snap back to preview
        dashboardStore.sendMutation(
          RequestType.SetTBarPosition,
          fields: {'position': 0.0, 'release': true},
          label: 'T-Bar Reset',
        );
        setState(() => _position = 0.0);
      } else {
        // Leave at intermediate position
        dashboardStore.sendMutation(
          RequestType.SetTBarPosition,
          fields: {'position': clamped, 'release': false},
          label: 'T-Bar Position',
        );
      }
    } else {
      // Throttled non-blocking transmission during drag (every ~35ms)
      final now = DateTime.now();
      if (_lastSendTime == null || now.difference(_lastSendTime!).inMilliseconds >= 35) {
        _lastSendTime = now;
        final session = GetIt.instance<NetworkStore>().activeSession;
        if (session != null) {
          NetworkHelper.sendRequest(
            session.socket,
            RequestType.SetTBarPosition,
            {'position': clamped, 'release': false},
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColors = theme.extension<AppStatusColors>()!;
    final textColors = theme.extension<AppTextColors>()!;

    return Container(
      width: widget.width,
      height: widget.height,
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.40),
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: Colors.white.withOpacity(0.15),
          width: 1.0,
        ),
      ),
      child: Column(
        children: [
          // Program label (Top)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PGM',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: statusColors.program,
                ),
              ),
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
          const SizedBox(height: 6),

          // Vertical T-Bar Track
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final trackHeight = constraints.maxHeight;
                final handleHeight = 28.0;
                final maxOffset = trackHeight - handleHeight;

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    _ensureStudioMode();
                    final pos = 1.0 - (details.localPosition.dy / trackHeight);
                    _updatePosition(pos, isFinal: false);
                  },
                  onTapUp: (_) {
                    _updatePosition(_position, isFinal: true);
                  },
                  onVerticalDragStart: (details) {
                    setState(() => _isDragging = true);
                    _ensureStudioMode();
                    final pos = 1.0 - (details.localPosition.dy / trackHeight);
                    _updatePosition(pos, isFinal: false);
                  },
                  onVerticalDragUpdate: (details) {
                    final pos = 1.0 - (details.localPosition.dy / trackHeight);
                    _updatePosition(pos, isFinal: false);
                  },
                  onVerticalDragEnd: (_) {
                    setState(() => _isDragging = false);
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

                      // Filled active progression
                      Center(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 8.0,
                            height: trackHeight * _position,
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
                        bottom: _position * maxOffset,
                        left: 0,
                        right: 0,
                        child: AnimatedContainer(
                          duration: _isDragging ? Duration.zero : const Duration(milliseconds: 150),
                          height: handleHeight,
                          decoration: BoxDecoration(
                            color: _isDragging ? Colors.white : const Color(0xFF2C2C2E),
                            borderRadius: BorderRadius.circular(8.0),
                            border: Border.all(
                              color: _isDragging ? statusColors.program : Colors.white38,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (_isDragging ? statusColors.program : Colors.black).withOpacity(0.5),
                                blurRadius: 8.0,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Container(
                              width: 20.0,
                              height: 3.0,
                              decoration: BoxDecoration(
                                color: _isDragging ? Colors.black87 : Colors.white54,
                                borderRadius: BorderRadius.circular(1.5),
                              ),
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

          // Preview label (Bottom)
          Text(
            'PVW',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: statusColors.live,
            ),
          ),
        ],
      ),
    );
  }
}
