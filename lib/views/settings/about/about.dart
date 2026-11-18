import 'package:flutter/material.dart';

import '../../../shared/design/design.dart';
import '../../../shared/general/base/button.dart';
import '../../../shared/general/base/card.dart';
import '../../../shared/general/base/divider.dart';
import '../../../shared/general/themed/cupertino_scaffold.dart';
import '../../../shared/general/transculent_cupertino_navbar_wrapper.dart';
import '../../../utils/modal_handler.dart';
import 'widgets/about_header.dart';
import 'widgets/license_modal/license_modal.dart';

class AboutView extends StatelessWidget {
  const AboutView({super.key});

  @override
  Widget build(BuildContext context) {
    return ThemedCupertinoScaffold(
      body: TransculentCupertinoNavBarWrapper(
        previousTitle: 'Settings',
        title: 'About',
        listViewChildren: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.lg),
            child: Column(
              children: [
                const StaggeredEntrance(
                  scaleFrom: 0.985,
                  index: 0,
                  child: AboutHeader(),
                ),
                // LightDivider(
                //   height: 32.0,
                // ),
                StaggeredEntrance(
                  scaleFrom: 0.985,
                  index: 1,
                  child: BaseCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                          child: Text(
                            'About Oblynx',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                        const Text(
                          'Oblynx is a powerful, open source remote client for OBS Studio. It communicates via OBS WebSocket v5, providing full control over scenes, audio mixers, streaming, recording, real-time performance monitoring, and studio operations.',
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        const Text(
                          'All features are free and open source. No subscriptions, in-app purchases, or locked functionality.',
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const Text(
                          'Forked and rebranded from OBS Blade (by Kounex) and maintained by Oblynx Team under the GNU General Public License v3.',
                        ),
                        const BaseDivider(),
                        const Padding(
                          padding: EdgeInsets.only(top: 14.0, bottom: 8.0),
                          child: Text(
                            'For a short overview of the used libraries, you can take a look here:',
                          ),
                        ),
                        Builder(
                          builder: (context) {
                            return BaseButton(
                              text: 'Credits',
                              onPressed: () =>
                                  // showAboutDialog(context: context),
                                  ModalHandler.showBaseCupertinoBottomSheet(
                                    context: context,
                                    includeCloseButton: false,
                                    modalWidgetBuilder:
                                        (context, scrollController) =>
                                            LicenseModal(
                                              scrollController:
                                                  scrollController,
                                            ),
                                  ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                // LightDivider(
                //   height: 32.0,
                // ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
