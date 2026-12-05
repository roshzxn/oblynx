import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import '../../../../stores/views/stream_health_alerter_service.dart';

class StreamHealthDialog extends StatefulWidget {
  const StreamHealthDialog({super.key});

  @override
  State<StreamHealthDialog> createState() => _StreamHealthDialogState();
}

class _StreamHealthDialogState extends State<StreamHealthDialog> {
  @override
  Widget build(BuildContext context) {
    final service = GetIt.instance<StreamHealthAlerterService>();

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24.0)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Material(
          type: MaterialType.transparency,
          child: Container(
            height: MediaQuery.sizeOf(context).height * 0.85,
            decoration: BoxDecoration(
              color: const Color(0xFF161618).withValues(alpha: 0.92),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24.0),
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.12),
                width: 1.0,
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
          children: [
            // Drag handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white38,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 8.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            CupertinoIcons.shield_lefthalf_fill,
                            color: Colors.redAccent,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Flexible(
                          child: Text(
                            'Stream Health Guard',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      color: Colors.white54,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white12, height: 1),

            // Body
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 12.0,
                ),
                children: [
                  // Active Alerts Section
                  Observer(
                    builder: (context) {
                      final incidents = service.activeIncidents;

                      if (incidents.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(20.0),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E3A2F).withOpacity(0.35),
                            borderRadius: BorderRadius.circular(16.0),
                            border: Border.all(
                              color: const Color(0xFF2ECC71).withOpacity(0.30),
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                CupertinoIcons.checkmark_seal_fill,
                                color: Color(0xFF2ECC71),
                                size: 32,
                              ),
                              SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'All Broadcast Signals Clear',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Audio levels, network throughput, and GPU rendering are performing optimally.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'ACTIVE WARNINGS (${incidents.length})',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: Colors.white60,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () {
                                  service.clearAll();
                                  HapticFeedback.lightImpact();
                                },
                                child: const Text(
                                  'Clear All',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.blueAccent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...incidents.map(
                            (incident) => _buildIncidentCard(incident, service),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // Haptic Test Panel
                  _buildSectionHeader('HAPTIC VIBRATION PATTERNS'),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      children: [
                        _buildHapticTestTile(
                          title: 'Audio Clipping (Double Pulse)',
                          subtitle: 'Alerts when microphone peaks past 0 dB',
                          icon: CupertinoIcons.waveform,
                          color: Colors.amber,
                          onTest: () => service.testHapticPattern(
                            IncidentType.audioClipping,
                          ),
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        _buildHapticTestTile(
                          title: 'Network Congestion (Triple Pulse)',
                          subtitle: 'Alerts when dropped frames spike',
                          icon: CupertinoIcons.wifi_exclamationmark,
                          color: Colors.redAccent,
                          onTest: () => service.testHapticPattern(
                            IncidentType.networkCongestion,
                          ),
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        _buildHapticTestTile(
                          title: 'Encoder Overload (Heavy Buzz)',
                          subtitle: 'Alerts when GPU/CPU skips frames',
                          icon: CupertinoIcons.speedometer,
                          color: Colors.orange,
                          onTest: () => service.testHapticPattern(
                            IncidentType.encoderLag,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Settings & Toggles
                  _buildSectionHeader('ALERT PREFERENCES'),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      children: [
                        _buildToggleTile(
                          title: 'Audio Clipping Alerts',
                          subtitle:
                              'Alert when microphone audio peaks ≥ 0 dB',
                          value: service.audioClippingEnabled,
                          onChanged: (v) =>
                              setState(() => service.audioClippingEnabled = v),
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        _buildToggleTile(
                          title: 'Network Congestion Alerts',
                          subtitle:
                              'Alert when stream congestion or dropped frames spike',
                          value: service.networkCongestionEnabled,
                          onChanged: (v) => setState(
                            () => service.networkCongestionEnabled = v,
                          ),
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        _buildToggleTile(
                          title: 'Encoder & GPU Lag Alerts',
                          subtitle:
                              'Alert when render/output thread skips frames',
                          value: service.encoderLagEnabled,
                          onChanged: (v) =>
                              setState(() => service.encoderLagEnabled = v),
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        _buildToggleTile(
                          title: 'Low Storage Alerts',
                          subtitle:
                              'Alert when free space drops below 2 GB while recording',
                          value: service.lowDiskSpaceEnabled,
                          onChanged: (v) =>
                              setState(() => service.lowDiskSpaceEnabled = v),
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        _buildToggleTile(
                          title: 'Haptic Vibrations',
                          subtitle:
                              'Vibrate phone with distinct patterns for alerts',
                          value: service.hapticsEnabled,
                          onChanged: (v) =>
                              setState(() => service.hapticsEnabled = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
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

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: Colors.white60,
      ),
    );
  }

  Widget _buildIncidentCard(
    StreamHealthIncident incident,
    StreamHealthAlerterService service,
  ) {
    final isCritical = incident.severity == IncidentSeverity.critical;
    final color = isCritical ? Colors.redAccent : Colors.amber;

    final timeStr =
        '${incident.timestamp.hour.toString().padLeft(2, '0')}:${incident.timestamp.minute.toString().padLeft(2, '0')}:${incident.timestamp.second.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.4), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      isCritical
                          ? CupertinoIcons.exclamationmark_triangle_fill
                          : CupertinoIcons.exclamationmark_circle_fill,
                      color: color,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        incident.title,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                children: [
                  Text(
                    timeStr,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.white54,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      service.dismissIncident(incident.id);
                      HapticFeedback.lightImpact();
                    },
                    child: const Icon(
                      CupertinoIcons.xmark,
                      size: 14,
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            incident.message,
            style: const TextStyle(fontSize: 13, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black38,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.lightbulb_fill,
                  color: Colors.amberAccent,
                  size: 13,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    incident.recommendation,
                    style: const TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHapticTestTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTest,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: Colors.white12,
            borderRadius: BorderRadius.circular(8),
            onPressed: () {
              onTest();
            },
            child: const Text(
              'Test',
              style: TextStyle(fontSize: 12, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: Colors.white54),
                ),
              ],
            ),
          ),
          CupertinoSwitch(
            value: value,
            activeColor: const Color(0xFF2ECC71),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
