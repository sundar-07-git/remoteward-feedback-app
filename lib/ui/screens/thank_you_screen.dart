import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/feedback/feedback_bloc.dart';
import '../../core/theme.dart';

/// Screen 5: confirmation, then automatic redirect to User Details.
class ThankYouScreen extends StatefulWidget {
  const ThankYouScreen({super.key});

  @override
  State<ThankYouScreen> createState() => _ThankYouScreenState();
}

class _ThankYouScreenState extends State<ThankYouScreen> with SingleTickerProviderStateMixin {
  static const redirectAfter = Duration(seconds: 4);
  late final AnimationController _c = AnimationController(vsync: this, duration: redirectAfter)..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(redirectAfter, _restart);
  }

  void _restart() {
    if (!mounted) return;
    _timer?.cancel();
    context.read<FeedbackBloc>().add(const FeedbackReset());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = context.select((FeedbackBloc b) => b.state.totalSubmitted);
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(children: [
        const Spacer(),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: AppColors.success.withOpacity(0.35), blurRadius: 40, offset: const Offset(0, 16))],
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 68),
          ),
        ),
        const SizedBox(height: 32),
        const Text('Thank you!', style: AppText.title, textAlign: TextAlign.center),
        const SizedBox(height: 10),
        Text(
          'Your feedback has been saved securely on this device.\nReports collected so far: $total',
          style: AppText.subtitle,
          textAlign: TextAlign.center,
        ),
        const Spacer(),
        AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Column(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: LinearProgressIndicator(
                value: _c.value,
                minHeight: 6,
                backgroundColor: AppColors.line,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Starting a new report in ${(redirectAfter.inSeconds * (1 - _c.value)).ceil()}s',
              style: const TextStyle(color: AppColors.muted),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        TextButton(onPressed: _restart, child: const Text('Start now')),
      ]),
    );
  }
}
