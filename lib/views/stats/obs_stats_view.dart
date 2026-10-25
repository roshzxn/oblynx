import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import 'package:obs_blade/shared/design/design.dart';
import 'package:obs_blade/shared/general/base/card.dart';
import 'package:obs_blade/shared/general/base/constrained_box.dart';
import 'package:obs_blade/shared/general/transculent_cupertino_navbar_wrapper.dart';
import 'package:obs_blade/stores/shared/network.dart';
import 'package:obs_blade/stores/views/dashboard.dart';
import 'package:obs_blade/types/enums/request_type.dart';
import 'package:obs_blade/types/extensions/int.dart';

class ObsStatsView extends StatelessWidget {
  const ObsStatsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TransculentCupertinoNavBarWrapper(
        title: 'OBS Stats',
        customBody: const _ObsStatsBody(),
      ),
    );
  }
}

class _ObsStatsBody extends StatelessWidget {
  const _ObsStatsBody();

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 88.0;

    final isRegistered = GetIt.instance.isRegistered<DashboardStore>();
    if (!isRegistered) {
      return _buildNotConnectedView(context);
    }

    final dashboardStore = GetIt.instance<DashboardStore>();

    return Observer(
      builder: (context) {
        final stats = dashboardStore.latestOBSStats;
        final networkStore = GetIt.instance<NetworkStore>();
        final session = networkStore.activeSession;

        if (session == null || stats == null) {
          return _buildWaitingForStatsView(context);
        }

        return ListView(
          padding: EdgeInsets.only(
            left: AppSpacing.md,
            right: AppSpacing.md,
            top: AppSpacing.md,
            bottom: bottomPadding,
          ),
          children: [
            Center(
              child: BaseConstrainedBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildConnectionHeader(context, networkStore, dashboardStore),
                    const SizedBox(height: AppSpacing.md),
                    _buildStreamHealthCard(context, stats, dashboardStore),
                    const SizedBox(height: AppSpacing.md),
                    _buildSystemPerformanceCard(context, stats, dashboardStore),
                    const SizedBox(height: AppSpacing.md),
                    _buildFrameLagCard(context, stats, dashboardStore),
                    const SizedBox(height: AppSpacing.md),
                    _buildOutputsCard(context, dashboardStore),
                    const SizedBox(height: AppSpacing.md),
                    _buildProductionInfoCard(context, dashboardStore),
                    const SizedBox(height: AppSpacing.md),
                    _buildQuickControlsCard(context, dashboardStore),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNotConnectedView(BuildContext context) {
    final textColors = Theme.of(context).extension<AppTextColors>()!;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.speedometer,
              size: 64.0,
              color: textColors.textTertiary,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'No OBS Session Connected',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Connect to OBS from the Home tab to monitor real-time CPU, memory, frame rates, and encoding lag.',
              textAlign: TextAlign.center,
              style: TextStyle(color: textColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaitingForStatsView(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CupertinoActivityIndicator(radius: 14.0),
          SizedBox(height: AppSpacing.md),
          Text(
            'Awaiting OBS statistics...',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionHeader(
    BuildContext context,
    NetworkStore networkStore,
    DashboardStore dashboardStore,
  ) {
    final session = networkStore.activeSession!;
    final conn = session.connection;
    final textColors = Theme.of(context).extension<AppTextColors>()!;
    final stats = dashboardStore.latestOBSStats!;

    return BaseCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: Colors.greenAccent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (conn.name != null && conn.name!.isNotEmpty)
                        ? conn.name!
                        : '${conn.host}:${conn.port ?? 4455}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14.0,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${conn.host}:${conn.port ?? 4455} • OBS Studio v5.x',
                    style: TextStyle(
                      fontSize: 11.0,
                      color: textColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${stats.webSocketSessionIncomingMessages} / ${stats.webSocketSessionOutgoingMessages} msgs',
              style: TextStyle(
                fontSize: 10.0,
                color: textColors.textTertiary,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStreamHealthCard(
    BuildContext context,
    dynamic stats,
    DashboardStore dashboardStore,
  ) {
    final cpu = (stats.cpuUsage as num).toDouble();
    final fps = (stats.activeFps as num).toDouble();
    final totalFrames = (stats.outputTotalFrames as num).toInt();
    final skippedFrames = (stats.outputSkippedFrames as num).toInt();
    final renderLagFrames = (stats.renderSkippedFrames as num).toInt();
    final isLive = dashboardStore.isLive;

    final double dropRate =
        totalFrames > 0 ? (skippedFrames / totalFrames) * 100.0 : 0.0;
    final double renderLagRate =
        totalFrames > 0 ? (renderLagFrames / totalFrames) * 100.0 : 0.0;

    String healthGrade;
    Color healthColor;
    IconData healthIcon;
    String healthStatus;

    if (dropRate > 5.0 || renderLagRate > 8.0 || cpu > 90.0) {
      healthGrade = 'CRITICAL';
      healthColor = Colors.redAccent;
      healthIcon = CupertinoIcons.exclamationmark_triangle_fill;
      healthStatus = dropRate > 5.0
          ? 'Network congestion: dropping ${dropRate.toStringAsFixed(1)}% frames'
          : 'High system load: GPU/CPU render lag detected';
    } else if (dropRate > 1.5 || renderLagRate > 3.0 || cpu > 75.0) {
      healthGrade = 'WARNING';
      healthColor = Colors.amberAccent;
      healthIcon = CupertinoIcons.exclamationmark_circle_fill;
      healthStatus = 'Minor frame drops detected. Keep an eye on system load.';
    } else {
      healthGrade = 'EXCELLENT';
      healthColor = Colors.greenAccent;
      healthIcon = CupertinoIcons.checkmark_seal_fill;
      healthStatus = isLive
          ? 'Live broadcast streaming smoothly at ${fps.toStringAsFixed(0)} FPS'
          : 'OBS rendering cleanly at ${fps.toStringAsFixed(0)} FPS, ready to broadcast';
    }

    return BaseCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: healthColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(
                  color: healthColor.withValues(alpha: 0.35),
                  width: 1.5,
                ),
              ),
              child: Icon(healthIcon, color: healthColor, size: 22.0),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'STREAM HEALTH',
                        style: TextStyle(
                          fontSize: 10.0,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: Theme.of(context)
                              .extension<AppTextColors>()!
                              .textTertiary,
                        ),
                      ),
                      const SizedBox(width: 8.0),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6.0,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: healthColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6.0),
                        ),
                        child: Text(
                          healthGrade,
                          style: TextStyle(
                            fontSize: 10.0,
                            fontWeight: FontWeight.bold,
                            color: healthColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3.0),
                  Text(
                    healthStatus,
                    style: const TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w500,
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

  Widget _buildSystemPerformanceCard(
    BuildContext context,
    dynamic stats,
    DashboardStore dashboardStore,
  ) {
    final cpu = (stats.cpuUsage as num).toDouble();
    final memoryMb = (stats.memoryUsage as num).toDouble();
    final freeDiskGb = ((stats.availableDiskSpace as num).toDouble()) / 1024.0;
    final fps = (stats.activeFps as num).toDouble();
    final frameTime = (stats.averageFrameRenderTime as num).toDouble();

    Color cpuColor = Colors.greenAccent;
    if (cpu >= 70.0) {
      cpuColor = Colors.redAccent;
    } else if (cpu >= 35.0) {
      cpuColor = Colors.amberAccent;
    }

    return BaseCard(
      title: 'OBS Performance',
      child: Column(
        children: [
          // CPU Row
          Row(
            children: [
              const Icon(CupertinoIcons.bolt_fill, size: 16.0, color: Colors.blueAccent),
              const SizedBox(width: AppSpacing.sm),
              const Expanded(
                child: Text('CPU Usage', style: TextStyle(fontWeight: FontWeight.w500)),
              ),
              Text(
                '${cpu.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: cpuColor,
                  fontSize: 15.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6.0),
          ClipRRect(
            borderRadius: BorderRadius.circular(4.0),
            child: LinearProgressIndicator(
              value: (cpu / 100.0).clamp(0.0, 1.0),
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation(cpuColor),
              minHeight: 6.0,
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Stat grid tiles
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context,
                  icon: CupertinoIcons.chart_pie,
                  label: 'RAM Usage',
                  value: '${memoryMb.toStringAsFixed(0)} MB',
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildMetricTile(
                  context,
                  icon: CupertinoIcons.floppy_disk,
                  label: 'Free Disk',
                  value: '${freeDiskGb.toStringAsFixed(1)} GB',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context,
                  icon: CupertinoIcons.speedometer,
                  label: 'Active FPS',
                  value: '${fps.toStringAsFixed(1)} fps',
                  valueColor: fps < 45.0 ? Colors.amberAccent : null,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildMetricTile(
                  context,
                  icon: CupertinoIcons.stopwatch,
                  label: 'Render Time',
                  value: '${frameTime.toStringAsFixed(2)} ms',
                  valueColor: frameTime > 16.6 ? Colors.amberAccent : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    final textColors = Theme.of(context).extension<AppTextColors>()!;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14.0, color: textColors.textTertiary),
              const SizedBox(width: 4.0),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.0,
                  color: textColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4.0),
          Text(
            value,
            style: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.bold,
              color: valueColor ?? textColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFrameLagCard(
    BuildContext context,
    dynamic stats,
    DashboardStore dashboardStore,
  ) {
    final renderSkipped = (stats.renderSkippedFrames as int);
    final renderTotal = (stats.renderTotalFrames as int);
    final renderLagPct =
        renderTotal > 0 ? (renderSkipped / renderTotal) * 100.0 : 0.0;

    final outputSkipped = (stats.outputSkippedFrames as int);
    final outputTotal = (stats.outputTotalFrames as int);
    final outputLagPct =
        outputTotal > 0 ? (outputSkipped / outputTotal) * 100.0 : 0.0;

    final streamStats = dashboardStore.latestStreamStats;
    final networkDropped = streamStats?.numDroppedFrames ?? 0;
    final networkTotal = streamStats?.numTotalFrames ?? 0;
    final networkLagPct =
        networkTotal > 0 ? (networkDropped / networkTotal) * 100.0 : 0.0;

    return BaseCard(
      title: 'Dropped Frames & Lag Diagnostics',
      child: Column(
        children: [
          _buildLagRow(
            context,
            label: 'Rendering Lag (GPU)',
            description: 'Frames dropped because rendering took too long',
            skipped: renderSkipped,
            total: renderTotal,
            percentage: renderLagPct,
          ),
          const Divider(height: AppSpacing.lg),
          _buildLagRow(
            context,
            label: 'Encoding Lag (CPU/NVENC)',
            description: 'Frames dropped because encoder was overloaded',
            skipped: outputSkipped,
            total: outputTotal,
            percentage: outputLagPct,
          ),
          const Divider(height: AppSpacing.lg),
          _buildLagRow(
            context,
            label: 'Network Congestion (Stream)',
            description: 'Frames dropped due to network bitrate issues',
            skipped: networkDropped,
            total: networkTotal,
            percentage: networkLagPct,
          ),
        ],
      ),
    );
  }

  Widget _buildLagRow(
    BuildContext context, {
    required String label,
    required String description,
    required int skipped,
    required int total,
    required double percentage,
  }) {
    final textColors = Theme.of(context).extension<AppTextColors>()!;
    final isWarning = percentage > 1.0;
    final isCritical = percentage > 5.0;

    Color badgeColor = Colors.greenAccent;
    if (isCritical) {
      badgeColor = Colors.redAccent;
    } else if (isWarning) {
      badgeColor = Colors.amberAccent;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.0),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
              ),
              child: Text(
                '${percentage.toStringAsFixed(2)}% ($skipped / $total)',
                style: TextStyle(
                  fontSize: 11.0,
                  fontWeight: FontWeight.bold,
                  color: badgeColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2.0),
        Text(
          description,
          style: TextStyle(fontSize: 11.0, color: textColors.textTertiary),
        ),
      ],
    );
  }

  Widget _buildOutputsCard(BuildContext context, DashboardStore dashboardStore) {
    final streamStats = dashboardStore.latestStreamStats;
    final isLive = dashboardStore.isLive;
    final isRecording = dashboardStore.isRecording;
    final isRecordPaused = dashboardStore.isRecordingPaused;
    final streamDuration = ((dashboardStore.latestStreamTimeDurationMS ?? 0) ~/ 1000)
        .secondsToFormattedDurationString();
    final recordDuration = ((dashboardStore.latestRecordTimeDurationMS ?? 0) ~/ 1000)
        .secondsToFormattedDurationString();

    return BaseCard(
      title: 'Outputs Status',
      child: Column(
        children: [
          // Stream block
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: isLive
                  ? Colors.red.withValues(alpha: 0.1)
                  : Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(
                color: isLive ? Colors.redAccent.withValues(alpha: 0.4) : Colors.white10,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.antenna_radiowaves_left_right,
                  color: isLive ? Colors.redAccent : Colors.grey,
                  size: 20.0,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isLive ? 'STREAMING' : 'Stream Offline',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isLive ? Colors.redAccent : null,
                          fontSize: 13.0,
                        ),
                      ),
                      if (isLive)
                        Text(
                          '$streamDuration • ${streamStats?.kbitsPerSec ?? 0} kbps',
                          style: const TextStyle(fontSize: 11.0),
                        ),
                    ],
                  ),
                ),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
                  minimumSize: const Size(0, 30),
                  color: isLive ? Colors.redAccent : Colors.white12,
                  borderRadius: BorderRadius.circular(16.0),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    dashboardStore.sendMutation(
                      RequestType.ToggleStream,
                      label: 'Stream Toggle',
                    );
                  },
                  child: Text(
                    isLive ? 'Stop' : 'Start',
                    style: const TextStyle(fontSize: 12.0, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Record block
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: isRecording
                  ? Colors.amber.withValues(alpha: 0.1)
                  : Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(
                color: isRecording ? Colors.amberAccent.withValues(alpha: 0.4) : Colors.white10,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.circle_fill,
                  color: isRecording ? Colors.amberAccent : Colors.grey,
                  size: 20.0,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRecording
                            ? (isRecordPaused ? 'RECORDING (PAUSED)' : 'RECORDING')
                            : 'Recording Inactive',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isRecording ? Colors.amberAccent : null,
                          fontSize: 13.0,
                        ),
                      ),
                      if (isRecording)
                        Text(
                          recordDuration,
                          style: const TextStyle(fontSize: 11.0),
                        ),
                    ],
                  ),
                ),
                if (isRecording) ...[
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
                    minimumSize: const Size(0, 30),
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(16.0),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      dashboardStore.sendMutation(
                        RequestType.ToggleRecordPause,
                        label: 'Pause/Resume Record',
                      );
                    },
                    child: Icon(
                      isRecordPaused ? CupertinoIcons.play_fill : CupertinoIcons.pause_fill,
                      size: 14.0,
                    ),
                  ),
                  const SizedBox(width: 6.0),
                ],
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
                  minimumSize: const Size(0, 30),
                  color: isRecording ? Colors.amberAccent : Colors.white12,
                  borderRadius: BorderRadius.circular(16.0),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    dashboardStore.sendMutation(
                      RequestType.ToggleRecord,
                      label: 'Record Toggle',
                    );
                  },
                  child: Text(
                    isRecording ? 'Stop' : 'Start',
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.bold,
                      color: isRecording ? Colors.black : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductionInfoCard(BuildContext context, DashboardStore dashboardStore) {
    final textColors = Theme.of(context).extension<AppTextColors>()!;
    final activeScene = dashboardStore.activeSceneName ?? 'None';
    final studioPreview = dashboardStore.studioModePreviewSceneName ?? 'None';
    final studioMode = dashboardStore.studioMode;

    return BaseCard(
      title: 'Production State',
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Live Program Scene', style: TextStyle(color: textColors.textSecondary, fontSize: 12.0)),
              Text(
                activeScene,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.0, color: Colors.redAccent),
              ),
            ],
          ),
          if (studioMode) ...[
            const SizedBox(height: 6.0),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Studio Preview Scene', style: TextStyle(color: textColors.textSecondary, fontSize: 12.0)),
                Text(
                  studioPreview,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.0, color: Colors.greenAccent),
                ),
              ],
            ),
          ],
          const SizedBox(height: 6.0),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Studio Mode', style: TextStyle(color: textColors.textSecondary, fontSize: 12.0)),
              Text(
                studioMode ? 'ENABLED' : 'DISABLED',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12.0,
                  color: studioMode ? Colors.greenAccent : textColors.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickControlsCard(BuildContext context, DashboardStore dashboardStore) {
    final isStudio = dashboardStore.studioMode;
    final isVirtualCam = dashboardStore.isVirtualCamActive;
    final isReplayBuffer = dashboardStore.isReplayBufferActive;

    return BaseCard(
      title: 'Quick Actions',
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          _buildActionButton(
            context,
            icon: CupertinoIcons.film,
            label: isStudio ? 'Studio ON' : 'Studio OFF',
            isActive: isStudio,
            onTap: () {
              HapticFeedback.lightImpact();
              dashboardStore.sendMutation(
                RequestType.SetStudioModeEnabled,
                fields: {'studioModeEnabled': !isStudio},
                label: 'Studio Mode Toggle',
              );
            },
          ),
          if (isStudio)
            _buildActionButton(
              context,
              icon: CupertinoIcons.arrow_right_arrow_left_circle_fill,
              label: 'Transition',
              isActive: false,
              accentColor: Colors.amberAccent,
              onTap: () {
                HapticFeedback.heavyImpact();
                dashboardStore.sendMutation(
                  RequestType.TriggerStudioModeTransition,
                  label: 'Studio Transition',
                );
              },
            ),
          _buildActionButton(
            context,
            icon: CupertinoIcons.videocam,
            label: isVirtualCam ? 'VCam ON' : 'VCam OFF',
            isActive: isVirtualCam,
            onTap: () {
              HapticFeedback.lightImpact();
              dashboardStore.sendMutation(
                RequestType.ToggleVirtualCam,
                label: 'Virtual Cam Toggle',
              );
            },
          ),
          _buildActionButton(
            context,
            icon: CupertinoIcons.arrow_2_circlepath,
            label: isReplayBuffer ? 'Replay ON' : 'Replay OFF',
            isActive: isReplayBuffer,
            onTap: () {
              HapticFeedback.lightImpact();
              dashboardStore.sendMutation(
                RequestType.ToggleReplayBuffer,
                label: 'Replay Buffer Toggle',
              );
            },
          ),
          if (isReplayBuffer)
            _buildActionButton(
              context,
              icon: CupertinoIcons.arrow_down_doc_fill,
              label: 'Save Replay',
              isActive: false,
              accentColor: Colors.purpleAccent,
              onTap: () {
                HapticFeedback.mediumImpact();
                dashboardStore.sendMutation(
                  RequestType.SaveReplayBuffer,
                  label: 'Save Replay Buffer',
                );
              },
            ),
          _buildActionButton(
            context,
            icon: CupertinoIcons.camera,
            label: 'Screenshot',
            isActive: false,
            accentColor: Colors.tealAccent,
            onTap: () {
              HapticFeedback.lightImpact();
              final currentScene = dashboardStore.activeSceneName;
              if (currentScene != null) {
                dashboardStore.sendMutation(
                  RequestType.GetSourceScreenshot,
                  fields: {
                    'sourceName': currentScene,
                    'imageFormat': 'jpg',
                    'imageWidth': 1280,
                    'imageHeight': 720,
                  },
                  label: 'Screenshot Scene',
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool isActive,
    Color? accentColor,
    required VoidCallback onTap,
  }) {
    final color = accentColor ?? (isActive ? Colors.blueAccent : Colors.white70);

    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
      minimumSize: const Size(0, 36),
      color: isActive
          ? (accentColor ?? Colors.blueAccent).withValues(alpha: 0.25)
          : Colors.white.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(18.0),
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16.0, color: color),
          const SizedBox(width: 6.0),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
