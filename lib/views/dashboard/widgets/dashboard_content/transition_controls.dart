import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import 'package:obs_blade/shared/general/base/dropdown.dart';
import 'package:obs_blade/shared/general/cupertino_number_text_field.dart';

import '../../../../../stores/views/dashboard.dart';
import '../../../../../types/enums/request_type.dart';
import '../transitions/t_bar_slider.dart';

class TransitionControls extends StatelessWidget {
  const TransitionControls({super.key});

  void _handleSubmit(TextEditingController controller) {
    if (controller.text.isEmpty) {
      controller.text = '0';
      controller.selection = TextSelection.fromPosition(
        const TextPosition(offset: 1),
      );
    }
    GetIt.instance<DashboardStore>().sendMutation(
      RequestType.SetCurrentSceneTransitionDuration,
      fields: {'transitionDuration': int.tryParse(controller.text) ?? 0},
      label: 'Transition duration',
    );
  }

  @override
  Widget build(BuildContext context) {
    DashboardStore dashboardStore = GetIt.instance<DashboardStore>();

    return Observer(
      builder: (context) {
        TextEditingController controller = TextEditingController(
          text:
              dashboardStore.currentTransition?.transitionDuration
                  ?.toString() ??
              '-',
        );

        return Padding(
          /// Small hack - not sure why, but without having this vertical padding
          /// the textfield will kinda cut off its top and bottom border and it
          /// makes it look weird (especially with the suffix)
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              BaseDropdown<String>(
                value: dashboardStore.currentTransition?.transitionName,
                items:
                    dashboardStore.availableTransitions
                        ?.map(
                          (transition) => BaseDropdownItem(
                            value: transition.transitionName,
                            text: transition.transitionName,
                          ),
                        )
                        .toList() ??
                    [],
                onChanged: (selectedTransition) => dashboardStore.sendMutation(
                  RequestType.SetCurrentSceneTransition,
                  fields: {'transitionName': selectedTransition},
                  label: 'Transition',
                ),
              ),
              const SizedBox(width: 24.0),
              CupertinoNumberTextField(
                width: 100.0,
                minValue: 50,
                maxValue: 20000,
                enabled:
                    dashboardStore.currentTransition?.transitionDuration !=
                    null,
                controller: controller,
                suffix: 'ms',
                onDone: () => _handleSubmit(controller),
              ),
              const SizedBox(width: 12.0),
              GestureDetector(
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    useRootNavigator: true,
                    backgroundColor: Colors.transparent,
                    builder: (sheetCtx) => Container(
                      height: 340,
                      padding: const EdgeInsets.all(20.0),
                      decoration: const BoxDecoration(
                        color: Color(0xFF1E1E22),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(20.0),
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 36,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const Text(
                            'ATEM T-BAR CROSSFADER',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Expanded(
                            child: TBarSlider(
                              isVertical: true,
                              height: 220.0,
                              width: 88.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 8.0,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(8.0),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.tune, size: 14, color: Colors.white),
                      SizedBox(width: 4),
                      Text(
                        'T-BAR',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
        );
      },
    );
  }
}
