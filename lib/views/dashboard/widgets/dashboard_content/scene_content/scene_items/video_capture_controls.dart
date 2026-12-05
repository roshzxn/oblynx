import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';

import '../../../../../../shared/design/design.dart';
import '../../../../../../shared/general/base/icon_button.dart';
import '../../../../../../stores/views/dashboard.dart';
import '../animated_toggle_icon.dart';

/// OBS video capture input kinds across Windows, Linux, and macOS.
bool isVideoCaptureInputKind(String? inputKind) =>
    inputKind != null &&
    (inputKind.startsWith('dshow_input') ||
        inputKind.startsWith('v4l2_input') ||
        inputKind.startsWith('av_capture_input') ||
        inputKind.startsWith('macos-avcapture'));

/// Activate / deactivate toggle button for an OBS video capture source row.
///
/// Reads initial and live state from [DashboardStore.videoCaptureActive] via
/// `GetInputSettings` / `InputSettingsChanged` and triggers
/// `PressInputPropertiesButton` (`activate`), falling back to
/// `SetInputSettings` (`{'active': ...}`) when a backend lacks that button.
class VideoCaptureControls extends StatefulWidget {
  final String inputName;
  final String? inputKind;

  const VideoCaptureControls({
    super.key,
    required this.inputName,
    this.inputKind,
  });

  @override
  State<VideoCaptureControls> createState() => _VideoCaptureControlsState();
}

class _VideoCaptureControlsState extends State<VideoCaptureControls> {
  @override
  void initState() {
    super.initState();
    GetIt.instance<DashboardStore>().requestVideoCaptureSettings(
      this.widget.inputName,
    );
  }

  @override
  void didUpdateWidget(covariant VideoCaptureControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inputName != this.widget.inputName) {
      GetIt.instance<DashboardStore>().requestVideoCaptureSettings(
        this.widget.inputName,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final DashboardStore dashboardStore = GetIt.instance<DashboardStore>();
    final ThemeData theme = Theme.of(context);

    return StaleGuard(
      child: Observer(
        builder: (context) {
          final bool active =
              dashboardStore.videoCaptureActive[this.widget.inputName] ?? true;

          return Semantics(
            button: true,
            toggled: active,
            label: active
                ? 'Deactivate ${this.widget.inputName}'
                : 'Activate ${this.widget.inputName}',
            excludeSemantics: true,
            child: Pressable(
              haptic: true,
              onTap: () => dashboardStore.toggleVideoCaptureActive(
                this.widget.inputName,
                inputKind: this.widget.inputKind,
              ),
              child: SizedBox(
                width: kBaseIconButtonMinHitArea,
                height: kBaseIconButtonMinHitArea,
                child: Center(
                  child: AnimatedToggleIcon(
                    icon: active ? Icons.videocam : Icons.videocam_off,
                    color: active
                        ? theme.colorScheme.onSurface
                        : theme.disabledColor,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
