import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';

import '../../../../../shared/design/design.dart';
import '../../../../../stores/views/audio_monitor_store.dart';
import '../../../../../utils/modal_handler.dart';
import 'audio_monitor_sheet.dart';

/// Quick-access headphone button that lives in the dashboard app bar or
/// audio mixer header.
///
/// Tap: Toggles live remote audio monitoring on/off.
/// Long-press (or tap when offline): Opens [AudioMonitorSheet] settings.
class AudioMonitorButton extends StatefulWidget {
  final bool compact;

  const AudioMonitorButton({super.key, this.compact = false});

  @override
  State<AudioMonitorButton> createState() => _AudioMonitorButtonState();
}

class _AudioMonitorButtonState extends State<AudioMonitorButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  void _updatePulse(bool isMonitoring) {
    if (isMonitoring) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      if (_pulseController.isAnimating) {
        _pulseController.stop();
        _pulseController.reset();
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _openSheet(BuildContext context) {
    ModalHandler.showBaseCupertinoBottomSheet(
      context: context,
      modalWidgetBuilder: (context, controller) =>
          AudioMonitorSheet(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = GetIt.instance<AudioMonitorStore>();

    return Observer(
      builder: (context) {
        final isMonitoring = store.isMonitoring;
        _updatePulse(isMonitoring);
        final isConnecting = store.isConnecting;
        final isMuted = store.isMuted;
        final isOffline = store.relayStatus == 'offline';

        return Tooltip(
          message: isMonitoring
              ? 'Audio Monitor Active (${isMuted ? 'Muted' : '${(store.volume * 100).round()}%'}) - Hold for deck'
              : 'Remote Audio Monitor - Tap to listen, hold for deck',
          child: InkWell(
            borderRadius: AppRadius.pill,
            onTap: () {
              if (isOffline && !isMonitoring) {
                // If offline, open the sheet so user sees setup instructions
                _openSheet(context);
              } else {
                store.toggleMonitoring();
              }
            },
            onLongPress: () => _openSheet(context),
            child: AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                final scale = isMonitoring ? _pulseAnimation.value : 1.0;
                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.compact ? 8 : 10,
                    vertical: widget.compact ? 4 : 6,
                  ),
                  decoration: BoxDecoration(
                    color: isMonitoring
                        ? (isMuted
                              ? Colors.red.withValues(alpha: 0.15)
                              : Colors.teal.withValues(alpha: 0.2))
                        : (isOffline
                              ? Colors.transparent
                              : theme.cardColor.withValues(alpha: 0.6)),
                    borderRadius: AppRadius.pill,
                    border: Border.all(
                      color: isMonitoring
                          ? (isMuted
                                ? Colors.redAccent.withValues(alpha: 0.6)
                                : Colors.tealAccent.withValues(alpha: 0.7))
                          : (isOffline
                                ? Colors.transparent
                                : theme.dividerColor.withValues(alpha: 0.15)),
                      width: isMonitoring ? 1.5 : 1.0,
                    ),
                    boxShadow: isMonitoring
                        ? [
                            BoxShadow(
                              color:
                                  (isMuted
                                          ? Colors.redAccent
                                          : Colors.tealAccent)
                                      .withValues(alpha: 0.25),
                              blurRadius: 8 * scale,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isConnecting)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            color: Colors.tealAccent,
                          ),
                        )
                      else
                        Transform.scale(
                          scale: isMonitoring ? scale : 1.0,
                          child: Icon(
                            isMuted
                                ? CupertinoIcons.volume_off
                                : CupertinoIcons.headphones,
                            size: widget.compact ? 16 : 18,
                            color: isMonitoring
                                ? (isMuted
                                      ? Colors.redAccent
                                      : Colors.tealAccent)
                                : (isOffline
                                      ? theme.textTheme.bodySmall?.color
                                            ?.withValues(alpha: 0.5)
                                      : theme.textTheme.bodySmall?.color),
                          ),
                        ),
                      if (!widget.compact) ...[
                        const SizedBox(width: 6),
                        Text(
                          isConnecting
                              ? 'Connecting'
                              : (isMonitoring
                                    ? (isMuted ? 'Muted' : 'Monitor Live')
                                    : 'Monitor'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isMonitoring
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isMonitoring
                                ? (isMuted
                                      ? Colors.redAccent
                                      : Colors.tealAccent)
                                : theme.textTheme.bodySmall?.color,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
