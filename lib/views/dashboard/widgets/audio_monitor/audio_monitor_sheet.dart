import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';

import '../../../../../shared/design/design.dart';
import '../../../../../shared/general/base/divider.dart';
import '../../../../../stores/views/audio_monitor_store.dart';
import '../../../../../stores/views/dashboard.dart';
import '../dashboard_content/scene_content/audio_inputs/audio_settings_sheet.dart';

/// Modal bottom sheet providing full controls for remote live audio monitoring:
/// stream toggle, independent volume fader, host relay health telemetry,
/// and OBS per-input audio monitoring configuration.
class AudioMonitorSheet extends StatefulWidget {
  final ScrollController? controller;

  const AudioMonitorSheet({super.key, this.controller});

  @override
  State<AudioMonitorSheet> createState() => _AudioMonitorSheetState();
}

class _AudioMonitorSheetState extends State<AudioMonitorSheet> {
  late final AudioMonitorStore _monitorStore;
  late final DashboardStore _dashboardStore;
  late final TextEditingController _customUrlController;
  bool _showHostConfig = false;

  @override
  void initState() {
    super.initState();
    _monitorStore = GetIt.instance<AudioMonitorStore>();
    _dashboardStore = GetIt.instance<DashboardStore>();
    _customUrlController = TextEditingController(
      text: _monitorStore.customHostUrl ?? '',
    );
    // Ping host companion relay
    _monitorStore.checkRelay();
    for (final input in _dashboardStore.allInputs) {
      if (input.inputName != null) {
        _dashboardStore.requestInputAudioSettings(input.inputName!);
      }
    }
  }

  @override
  void dispose() {
    _customUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColors = theme.extension<AppTextColors>()!;
    final statusColors = theme.extension<AppStatusColors>()!;
    final accent =
        theme.buttonTheme.colorScheme?.secondary ?? theme.colorScheme.primary;

    final Color cardColor = theme.cardColor;
    final Color borderColor =
        (cardColor.computeLuminance() <= 0.2 ? Colors.white : Colors.black)
            .withValues(alpha: 0.07);

    return Observer(
      builder: (context) {
        final isMonitoring = _monitorStore.isMonitoring;
        final isConnecting = _monitorStore.isConnecting;
        final isMuted = _monitorStore.isMuted;
        final volume = _monitorStore.volume;
        final relayStatus = _monitorStore.relayStatus;
        final latencyMs = _monitorStore.latencyMs;

        return ListView(
          controller: widget.controller,
          shrinkWrap: true,
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // Sheet Header
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isMonitoring
                        ? statusColors.live.withValues(alpha: 0.15)
                        : accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isMonitoring
                          ? statusColors.live.withValues(alpha: 0.6)
                          : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    isMuted
                        ? CupertinoIcons.volume_off
                        : CupertinoIcons.headphones,
                    color: isMonitoring ? statusColors.live : accent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live Audio Monitor',
                        style: theme.textTheme.titleMedium!.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Hear OBS Studio audio live on this device',
                        style: theme.textTheme.bodySmall!.copyWith(
                          color: textColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(CupertinoIcons.clear),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.md),
            const BaseDivider(),
            const SizedBox(height: AppSpacing.md),

            // Host Relay Health Card
            _buildRelayStatusCard(
              context,
              textColors,
              statusColors,
              relayStatus,
              latencyMs,
            ),

            const SizedBox(height: AppSpacing.lg),

            // Primary Play / Stop Listening Button
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isMonitoring
                      ? statusColors.destructive.withValues(alpha: 0.2)
                      : (relayStatus == 'offline' ? cardColor : accent),
                  foregroundColor: isMonitoring
                      ? statusColors.destructiveText
                      : Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    side: BorderSide(
                      color: isMonitoring
                          ? statusColors.destructiveText.withValues(alpha: 0.5)
                          : (relayStatus == 'offline'
                                ? borderColor
                                : Colors.transparent),
                    ),
                  ),
                ),
                onPressed: isConnecting
                    ? null
                    : () => _monitorStore.toggleMonitoring(),
                icon: isConnecting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        isMonitoring
                            ? CupertinoIcons.stop_fill
                            : CupertinoIcons.play_arrow_solid,
                        size: 20,
                      ),
                label: Text(
                  isConnecting
                      ? 'Connecting...'
                      : (isMonitoring
                            ? 'Stop Monitoring'
                            : 'Start Live Monitoring'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Headphone Volume Slider
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isMuted
                                ? CupertinoIcons.volume_off
                                : (volume > 0.5
                                      ? CupertinoIcons.volume_up
                                      : CupertinoIcons.volume_down),
                            size: 18,
                            color: isMuted
                                ? statusColors.destructiveText
                                : textColors.textPrimary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            'Headphone Volume',
                            style: theme.textTheme.labelMedium!.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        isMuted ? 'MUTED' : '${(volume * 100).round()}%',
                        style: TextStyle(
                          color: isMuted
                              ? statusColors.destructiveText
                              : textColors.accentText,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          fontFeatures: kTabularFigures,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      IconButton(
                        tooltip: isMuted ? 'Unmute' : 'Mute',
                        icon: Icon(
                          isMuted
                              ? CupertinoIcons.volume_off
                              : CupertinoIcons.volume_up,
                          color: isMuted ? statusColors.destructiveText : null,
                        ),
                        onPressed: () => _monitorStore.toggleMute(),
                      ),
                      Expanded(
                        child: Slider(
                          value: isMuted ? 0.0 : volume,
                          min: 0.0,
                          max: 1.0,
                          onChanged: (val) {
                            if (isMuted) _monitorStore.toggleMute();
                            _monitorStore.setVolume(val);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // OBS Input Source Monitoring Sync
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'OBS Source Routing',
                        style: theme.textTheme.titleSmall!.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () {
                          _monitorStore.setAllInputsToMonitorAndOutput();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'All OBS sources set to Monitor and Output',
                              ),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        icon: const Icon(
                          CupertinoIcons.arrow_2_circlepath,
                          size: 14,
                        ),
                        label: const Text(
                          'Hear All Sources',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'To hear an audio source in your monitor stream, its OBS mode must be set to "Both" (Monitor and Output).',
                    style: theme.textTheme.bodySmall!.copyWith(
                      color: textColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_dashboardStore.allInputs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Text(
                        'No active audio sources found in OBS.',
                        style: TextStyle(
                          color: textColors.textTertiary,
                          fontSize: 13,
                        ),
                      ),
                    )
                  else
                    ..._dashboardStore.allInputs.map((input) {
                      final name = input.inputName ?? 'Unknown Source';
                      final monitorType =
                          input.monitorType ?? 'OBS_MONITORING_TYPE_NONE';
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            CupertinoSlidingSegmentedControl<String>(
                              groupValue: monitorType,
                              children: {
                                for (final entry in kMonitorTypes.entries)
                                  entry.key: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      entry.value,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                              },
                              onValueChanged: (val) {
                                if (val != null && val != monitorType) {
                                  _monitorStore.setObsInputMonitorMode(
                                    name,
                                    val,
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Advanced / Custom Host Connection Settings
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                initiallyExpanded: _showHostConfig,
                onExpansionChanged: (exp) =>
                    setState(() => _showHostConfig = exp),
                tilePadding: EdgeInsets.zero,
                title: Text(
                  'Host Connection Details',
                  style: theme.textTheme.labelMedium!.copyWith(
                    color: textColors.textSecondary,
                  ),
                ),
                subtitle: Text(
                  _monitorStore.streamUrl,
                  style: TextStyle(
                    color: textColors.textTertiary,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
                children: [
                  const SizedBox(height: AppSpacing.xs),
                  TextField(
                    controller: _customUrlController,
                    decoration: InputDecoration(
                      labelText: 'Custom Audio Relay URL (optional)',
                      hintText: 'e.g. http://192.168.1.50:4456/stream',
                      hintStyle: TextStyle(color: textColors.textTertiary),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: const Icon(CupertinoIcons.checkmark_circle),
                        onPressed: () {
                          _monitorStore.setCustomHostUrl(
                            _customUrlController.text,
                          );
                          FocusScope.of(context).unfocus();
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        _customUrlController.clear();
                        _monitorStore.setCustomHostUrl(null);
                        FocusScope.of(context).unfocus();
                      },
                      child: const Text(
                        'Reset to OBS Host',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRelayStatusCard(
    BuildContext context,
    AppTextColors textColors,
    AppStatusColors statusColors,
    String status,
    int? latencyMs,
  ) {
    final isOnline = status == 'online';
    final is127 = _monitorStore.effectiveHost == '127.0.0.1';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isOnline
            ? statusColors.live.withValues(alpha: 0.08)
            : statusColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isOnline
              ? statusColors.live.withValues(alpha: 0.3)
              : statusColors.warning.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isOnline ? statusColors.live : statusColors.warning,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                isOnline ? 'HOST RELAY ONLINE' : 'HOST RELAY NOT DETECTED',
                style: TextStyle(
                  color: isOnline ? statusColors.live : statusColors.warning,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 0.6,
                ),
              ),
              const Spacer(),
              if (isOnline && latencyMs != null)
                Text(
                  '$latencyMs ms',
                  style: TextStyle(
                    color: textColors.textSecondary,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _monitorStore.checkRelay(),
                child: const Icon(CupertinoIcons.refresh, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Target: ${_monitorStore.streamUrl}',
            style: TextStyle(
              color: textColors.textTertiary,
              fontSize: 11,
              fontFamily: 'monospace',
            ),
          ),
          if (_monitorStore.lastError != null && !isOnline) ...[
            const SizedBox(height: 4),
            Text(
              _monitorStore.lastError!,
              style: TextStyle(
                color: statusColors.destructiveText,
                fontSize: 11,
              ),
            ),
          ],
          if (isOnline) ...[
            const SizedBox(height: 6),
            Text(
              'Broadcasting ${_monitorStore.device ?? 'System Monitor'} at ${_monitorStore.sampleRate ?? 48000} Hz Stereo',
              style: TextStyle(color: textColors.textSecondary, fontSize: 12),
            ),
          ] else ...[
            if (is127) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: statusColors.warning.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.info_circle_fill,
                      size: 16,
                      color: statusColors.warning,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Targeting localhost (127.0.0.1). On mobile, enter your PC\'s Wi-Fi IP address (e.g. 192.168.1.98) below or connect to OBS first.',
                        style: TextStyle(
                          color: textColors.textPrimary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Ensure the companion relay is running on your host machine:',
              style: TextStyle(color: textColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      './tool/audio_relay/start.sh',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Copy command',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(CupertinoIcons.doc_on_clipboard, size: 16),
                  onPressed: () {
                    Clipboard.setData(
                      const ClipboardData(text: './tool/audio_relay/start.sh'),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Command copied to clipboard'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
              ],
            ),
            SizedBox(height: MediaQuery.paddingOf(context).bottom + 24.0),
          ],
        ],
      ),
    );
  }
}
