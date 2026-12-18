import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/feedback/feedback_bloc.dart';
import '../../core/theme.dart';
import 'bug_description_screen.dart';
import 'media_screen.dart';
import 'owner_panel.dart';
import 'thank_you_screen.dart';
import 'user_details_screen.dart';

/// Hosts screens 2-5. Which screen is visible is driven entirely by
/// [FeedbackBloc] state; there is no imperative navigation inside the flow.
class FeedbackFlow extends StatelessWidget {
  const FeedbackFlow({super.key});

  @override
  Widget build(BuildContext context) {
    final owner = context.select((AuthBloc b) => b.state.owner);
    return BlocConsumer<FeedbackBloc, FeedbackState>(
      listenWhen: (a, b) => b.error != null && a.error != b.error,
      listener: (context, s) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.error!), backgroundColor: AppColors.danger)),
      builder: (context, s) {
        final inputStep = s.step != FeedbackStep.thankYou && s.step != FeedbackStep.submitting;
        return PopScope(
          canPop: s.step == FeedbackStep.userDetails,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) context.read<FeedbackBloc>().add(const FeedbackStepBack());
          },
          child: Scaffold(
            appBar: s.step == FeedbackStep.thankYou
                ? null
                : AppBar(
                    leading: s.step == FeedbackStep.bugDescription || s.step == FeedbackStep.media
                        ? IconButton(
                            icon: const Icon(Icons.arrow_back_rounded),
                            onPressed: () => context.read<FeedbackBloc>().add(const FeedbackStepBack()),
                          )
                        : null,
                    title: Text('New report · #${s.totalSubmitted + 1}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    actions: [
                      if (inputStep)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            avatar: const Icon(Icons.admin_panel_settings_rounded, size: 18, color: AppColors.accent),
                            label: Text('${s.totalSubmitted} saved'),
                            backgroundColor: AppColors.accentSoft,
                            side: BorderSide.none,
                            onPressed: owner == null
                                ? null
                                : () => Navigator.of(context).push(MaterialPageRoute(
                                      builder: (_) => OwnerPanel(owner: owner),
                                    )),
                          ),
                        ),
                    ],
                  ),
            body: SafeArea(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(a),
                    child: child,
                  ),
                ),
                child: switch (s.step) {
                  FeedbackStep.userDetails => UserDetailsScreen(key: const ValueKey('u'), initial: s.user),
                  FeedbackStep.bugDescription => BugDescriptionScreen(key: const ValueKey('b'), initial: s.bug),
                  FeedbackStep.media || FeedbackStep.submitting => const MediaScreen(key: ValueKey('m')),
                  FeedbackStep.thankYou => const ThankYouScreen(key: ValueKey('t')),
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
