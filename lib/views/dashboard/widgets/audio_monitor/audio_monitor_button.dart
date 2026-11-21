import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';

import '../../../../../shared/design/design.dart';
import '../../../../../shared/general/base/icon_button.dart';
import '../../../../../stores/views/audio_monitor_store.dart';
import '../../../../../utils/modal_handler.dart';
import 'audio_monitor_sheet.dart';

/// Quick-access headphone button that lives in the dashboard app bar.
///
/// Tap: Toggles live remote audio monitoring on/off.
/// Long-press (or tap when offline): Opens [AudioMonitorSheet] settings.
class AudioMonitorButton extends StatelessWidget {
  final bool compact;

  const AudioMonitorButton({super.key, this.compact = false});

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
    final textColors = theme.extension<AppTextColors>()!;
    final statusColors = theme.extension<AppStatusColors>()!;
    final store = GetIt.instance<AudioMonitorStore>();

    return Observer(
      builder: (context) {
        final isMonitoring = store.isMonitoring;
        final isConnecting = store.isConnecting;
        final isMuted = store.isMuted;
        final isOffline = store.relayStatus == 'offline';

        final Color activeColor = isMuted
            ? statusColors.destructiveText
            : statusColors.live;

        final String tooltipMessage = isMonitoring
            ? 'Audio Monitor Active (${isMuted ? 'Muted' : '${(store.volume * 100).round()}%'}) - Hold for deck'
            : (isOffline
                  ? 'Audio Monitor (Relay Offline) - Tap for setup'
                  : 'Remote Audio Monitor - Tap to listen, hold for deck');

        if (this.compact) {
          return Tooltip(
            message: tooltipMessage,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onLongPress: () => _openSheet(context),
              child: Pressable(
                springy: false,
                haptic: true,
                onTap: () {
                  if (isOffline && !isMonitoring) {
                    _openSheet(context);
                  } else {
                    store.toggleMonitoring();
                  }
                },
                child: SizedBox(
                  width: kBaseIconButtonMinHitArea,
                  height: kBaseIconButtonMinHitArea,
                  child: Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isMonitoring
                                ? activeColor.withValues(alpha: 0.15)
                                : Colors.transparent,
                          ),
                          child: Center(
                            child: isConnecting
                                ? const CupertinoActivityIndicator(radius: 7)
                                : Icon(
                                    isMuted
                                        ? CupertinoIcons.volume_off
                                        : CupertinoIcons.headphones,
                                    size: 18,
                                    color: isMonitoring
                                        ? activeColor
                                        : (isOffline
                                              ? textColors.textTertiary
                                                    .withValues(alpha: 0.5)
                                              : textColors.textSecondary),
                                  ),
                          ),
                        ),
                        if (isMonitoring)
                          Positioned(
                            right: 2,
                            top: 2,
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: activeColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        // Full mode (used in standalone or custom headers)
        return Tooltip(
          message: tooltipMessage,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onLongPress: () => _openSheet(context),
            child: Pressable(
              haptic: true,
              onTap: () {
                if (isOffline && !isMonitoring) {
                  _openSheet(context);
                } else {
                  store.toggleMonitoring();
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isMonitoring
                      ? activeColor.withValues(alpha: 0.15)
                      : theme.cardColor.withValues(alpha: 0.6),
                  borderRadius: AppRadius.pill,
                  border: Border.all(
                    color: isMonitoring
                        ? activeColor.withValues(alpha: 0.4)
                        : theme.dividerColor.withValues(alpha: 0.15),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isConnecting)
                      const Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: CupertinoActivityIndicator(radius: 6),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Icon(
                          isMuted
                              ? CupertinoIcons.volume_off
                              : CupertinoIcons.headphones,
                          size: 16,
                          color: isMonitoring
                              ? activeColor
                              : textColors.textSecondary,
                        ),
                      ),
                    Text(
                      isConnecting
                          ? 'Connecting'
                          : (isMonitoring
                                ? (isMuted ? 'Muted' : 'Monitor Live')
                                : 'Monitor'),
                      style: theme.textTheme.labelSmall!.copyWith(
                        fontWeight: isMonitoring
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: isMonitoring
                            ? activeColor
                            : textColors.textSecondary,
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
