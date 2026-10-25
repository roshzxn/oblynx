import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';

import '../../../shared/design/design.dart';
import '../../../shared/general/base/constrained_box.dart';
import '../../../stores/pro_store.dart';
import '../../../utils/styling_helper.dart';

/// The already-Pro side of the paywall: thank-you + manage subscription.
/// Doubles as the purchase-success state — the confetti controller plays
/// on the not-Pro -> Pro edge (see pro_paywall.dart).
class ProUnlockedView extends StatelessWidget {
  final ProStore store;
  final ConfettiController confettiController;

  const ProUnlockedView({
    super.key,
    required this.store,
    required this.confettiController,
  });


  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).buttonTheme.colorScheme!.secondary;
    final AppTextColors textColors = Theme.of(
      context,
    ).extension<AppTextColors>()!;

    /// Expand: a loose Stack lets the scroll view shrink-wrap this short
    /// page and clip it at its own bottom edge while bouncing
    return Stack(
      fit: StackFit.expand,
      children: [
        SingleChildScrollView(
          physics: StylingHelper.platformAwareScrollPhysics,

          /// The body extends behind the translucent nav bar
          /// (`extendBodyBehindBar` on the wrapper) - the scroll view
          /// owns the bar's top inset
          padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top + GlassBar.minContentHeight,
            bottom: tabBarBottomPadding(context),
          ),
          child: Center(
            child: BaseConstrainedBox(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                children: [
                  const SizedBox(height: AppSpacing.xxl * 2),
                  StaggeredEntrance(
                    index: 0,
                    scaleFrom: 0.985,
                    child: AnimatedResultIcon(
                      type: AnimatedResultType.positive,
                      size: 96.0,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  StaggeredEntrance(
                    index: 1,
                    scaleFrom: 0.985,
                    child: Text(
                      'All Features Unlocked',
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  StaggeredEntrance(
                    index: 2,
                    scaleFrom: 0.985,
                    child: Text(
                      'All features are completely free and unlocked. '
                      'Native and combined chat, activity feed, chat read out loud, '
                      'moderation tools, and custom themes are all yours to use.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall!.copyWith(
                        color: textColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!AppMotion.reduce(context))
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: this.confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              numberOfParticles: 24,
              colors: [
                accent,
                Theme.of(context).colorScheme.secondary,
                Colors.white,
              ],
            ),
          ),
      ],
    );
  }
}
