import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';

import '../../../../../shared/design/design.dart';
import '../../../../../shared/general/base/icon_button.dart';
import '../../../../../stores/views/audio_monitor_store.dart';
import '../../../../../utils/modal_handler.dart';
import 'audio_monitor_sheet.dart';

/// Clean, first-party card at the top of the Audio mixer providing quick
/// live audio monitoring status, listen/stop toggle, volume fader, and access
/// to the full audio monitor deck.
class AudioMonitorCard extends StatelessWidget {
  const AudioMonitorCard({super.key});

  void _openDeck(BuildContext context) {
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

    final Color cardColor = theme.cardColor;
    final Color borderColor =
        (cardColor.computeLuminance() <= 0.2 ? Colors.white : Colors.black)
            .withValues(alpha: 0.07);

    return Observer(
      builder: (context) {
        final isMonitoring = store.isMonitoring;
        final isConnecting = store.isConnecting;
        final isMuted = store.isMuted;
        final volume = store.volume;
        final isOffline = store.relayStatus == 'offline';

        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: isMonitoring
                    ? statusColors.live.withValues(alpha: 0.35)
                    : borderColor,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header row: Icon + Title + Status + Action + Deck
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.xs,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isMuted
                            ? CupertinoIcons.volume_off
                            : CupertinoIcons.headphones,
                        size: 18,
                        color: isMonitoring
                            ? (isMuted
                                  ? statusColors.destructiveText
                                  : statusColors.live)
                            : textColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Row(
                          children: [
                            Text(
                              'Live Monitor',
                              style: theme.textTheme.titleSmall!.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            // Status pill
                            _buildStatusBadge(
                              context,
                              statusColors,
                              textColors,
                              isMonitoring,
                              isConnecting,
                              isOffline,
                            ),
                          ],
                        ),
                      ),
                      // Quick Toggle Button
                      if (isConnecting)
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      else
                        Pressable(
                          haptic: true,
                          onTap: () {
                            if (isOffline && !isMonitoring) {
                              _openDeck(context);
                            } else {
                              store.toggleMonitoring();
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm + 2,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.pill,
                              color: isMonitoring
                                  ? statusColors.destructive.withValues(
                                      alpha: 0.15,
                                    )
                                  : (isOffline
                                        ? theme.dividerColor.withValues(
                                            alpha: 0.1,
                                          )
                                        : statusColors.live.withValues(
                                            alpha: 0.15,
                                          )),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isMonitoring
                                      ? CupertinoIcons.stop_fill
                                      : (isOffline
                                            ? CupertinoIcons.wrench
                                            : CupertinoIcons.play_arrow_solid),
                                  size: 12,
                                  color: isMonitoring
                                      ? statusColors.destructiveText
                                      : (isOffline
                                            ? textColors.textSecondary
                                            : statusColors.live),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isMonitoring
                                      ? 'Stop'
                                      : (isOffline ? 'Setup' : 'Listen'),
                                  style: theme.textTheme.labelSmall!.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: isMonitoring
                                        ? statusColors.destructiveText
                                        : (isOffline
                                              ? textColors.textSecondary
                                              : statusColors.live),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      // Deck settings button
                      Pressable(
                        haptic: true,
                        onTap: () => _openDeck(context),
                        child: const SizedBox(
                          width: kBaseIconButtonMinHitArea,
                          height: kBaseIconButtonMinHitArea,
                          child: Center(
                            child: Icon(
                              CupertinoIcons.slider_horizontal_3,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Expanded live volume control when monitoring is active
                if (isMonitoring)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.sm,
                      0,
                      AppSpacing.md,
                      AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Pressable(
                          haptic: true,
                          onTap: () => store.toggleMute(),
                          child: SizedBox(
                            width: 36,
                            height: 36,
                            child: Center(
                              child: Icon(
                                isMuted
                                    ? CupertinoIcons.volume_off
                                    : (volume > 0.5
                                          ? CupertinoIcons.volume_up
                                          : CupertinoIcons.volume_down),
                                size: 16,
                                color: isMuted
                                    ? statusColors.destructiveText
                                    : textColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: isMuted ? 0.0 : volume,
                            min: 0.0,
                            max: 1.0,
                            onChanged: (val) {
                              if (isMuted) store.toggleMute();
                              store.setVolume(val);
                            },
                          ),
                        ),
                        SizedBox(
                          width: 48,
                          child: Text(
                            isMuted ? 'MUTED' : '${(volume * 100).round()}%',
                            textAlign: TextAlign.right,
                            style: theme.textTheme.labelSmall!.copyWith(
                              fontFeatures: kTabularFigures,
                              color: isMuted
                                  ? statusColors.destructiveText
                                  : textColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(
    BuildContext context,
    AppStatusColors statusColors,
    AppTextColors textColors,
    bool isMonitoring,
    bool isConnecting,
    bool isOffline,
  ) {
    if (isMonitoring) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: AppRadius.pill,
          color: statusColors.live.withValues(alpha: 0.15),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: statusColors.live,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'LIVE',
              style: TextStyle(
                color: statusColors.live,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      );
    }

    if (isOffline) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: AppRadius.pill,
          color: statusColors.warning.withValues(alpha: 0.12),
        ),
        child: Text(
          'OFFLINE',
          style: TextStyle(
            color: statusColors.warning,
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: AppRadius.pill,
        color: textColors.textTertiary.withValues(alpha: 0.12),
      ),
      child: Text(
        'READY',
        style: TextStyle(
          color: textColors.textSecondary,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
