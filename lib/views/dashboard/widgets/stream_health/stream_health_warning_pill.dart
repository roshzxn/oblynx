import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import '../../../../stores/views/stream_health_alerter_service.dart';
import 'stream_health_dialog.dart';

class StreamHealthWarningPill extends StatefulWidget {
  final bool compact;

  const StreamHealthWarningPill({super.key, this.compact = false});

  @override
  State<StreamHealthWarningPill> createState() =>
      _StreamHealthWarningPillState();
}

class _StreamHealthWarningPillState extends State<StreamHealthWarningPill>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!GetIt.instance.isRegistered<StreamHealthAlerterService>()) {
      return const SizedBox.shrink();
    }

    final service = GetIt.instance<StreamHealthAlerterService>();

    return Observer(
      builder: (context) {
        final incidents = service.activeIncidents;
        final hasAlerts = incidents.isNotEmpty;
        final highestSeverity = service.highestSeverity;

        Color bgColor;
        Color borderColor;
        Color textColor;
        IconData icon;
        String text;

        if (!hasAlerts) {
          bgColor = const Color(0xFF1E3A2F).withOpacity(0.40);
          borderColor = const Color(0xFF2ECC71).withOpacity(0.40);
          textColor = const Color(0xFF2ECC71);
          icon = CupertinoIcons.checkmark_shield_fill;
          text = widget.compact ? 'OK' : 'Healthy';
        } else if (highestSeverity == IncidentSeverity.critical) {
          bgColor = const Color(0xFF5A1A1A).withOpacity(0.70);
          borderColor = Colors.redAccent.withOpacity(0.80);
          textColor = Colors.white;
          icon = CupertinoIcons.exclamationmark_triangle_fill;
          text = widget.compact ? 'CRIT' : incidents.first.title;
        } else {
          bgColor = const Color(0xFF5A441A).withOpacity(0.70);
          borderColor = Colors.amber.withOpacity(0.80);
          textColor = Colors.white;
          icon = CupertinoIcons.exclamationmark_circle_fill;
          text = widget.compact ? 'WARN' : incidents.first.title;
        }

        Widget pillWidget = GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            showCupertinoModalPopup(
              context: context,
              builder: (ctx) => const StreamHealthDialog(),
            );
          },
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 6.0 : 8.0,
              vertical: 4.0,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(color: borderColor, width: 1.2),
              boxShadow: hasAlerts
                  ? [
                      BoxShadow(
                        color:
                            (highestSeverity == IncidentSeverity.critical
                                    ? Colors.redAccent
                                    : Colors.amber)
                                .withOpacity(0.4),
                        blurRadius: 8.0,
                        spreadRadius: 1.0,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: widget.compact ? 12 : 14, color: textColor),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    text,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: widget.compact ? 10 : 11,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),
                if (hasAlerts && incidents.length > 1 && !widget.compact) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '+${incidents.length - 1}',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );

        if (hasAlerts) {
          return ScaleTransition(scale: _pulseAnimation, child: pillWidget);
        }

        return pillWidget;
      },
    );
  }
}
