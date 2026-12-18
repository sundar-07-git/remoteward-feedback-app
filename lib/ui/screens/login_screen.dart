import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/auth/auth_bloc.dart';
import '../../core/theme.dart';

/// Screen 1: Google Sign-In for the device owner.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (a, b) => b.error != null && a.error != b.error,
      listener: (context, s) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.error!), backgroundColor: AppColors.danger)),
      child: Scaffold(
        body: Stack(children: [
          // Animated soft blobs in the background.
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) => CustomPaint(size: MediaQuery.of(context).size, painter: _Blobs(_c.value)),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration:
                        BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.feedback_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Text('RemoteWard Feedback',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ]),
                Expanded(child: _Hero(anim: _c)),
                const SizedBox(height: 28),
                const Text('Collect bug reports\nthe right way.', style: TextStyle(
                    fontSize: 34, fontWeight: FontWeight.w900, height: 1.08, letterSpacing: -1)),
                const SizedBox(height: 12),
                const Text(
                  'Sign in as the device owner. Every report stays in a local database and can only be exported after your fingerprint or PIN.',
                  style: AppText.subtitle,
                ),
                const SizedBox(height: 28),
                BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, s) {
                    final loading = s.status == AuthStatus.loading;
                    return SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.line, width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        ),
                        onPressed: loading
                            ? null
                            : () => context.read<AuthBloc>().add(const AuthGoogleSignInRequested()),
                        child: loading
                            ? const SizedBox(
                                width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6))
                            : const Row(mainAxisSize: MainAxisSize.min, children: [
                                _GoogleG(),
                                SizedBox(width: 12),
                                Text('Continue with Google',
                                    style: TextStyle(
                                        color: AppColors.ink, fontSize: 16.5, fontWeight: FontWeight.w700)),
                              ]),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                const Center(
                  child: Text('The first account to sign in becomes the device owner.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Hero illustration that fills the top of the login screen: feature chips,
/// a straight stack of sample reports and an "export ready" pill.
class _Hero extends StatelessWidget {
  final Animation<double> anim;
  const _Hero({required this.anim});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final roomy = box.maxHeight > 380;
      return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (roomy) ...[
          const Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
            _Chip(icon: Icons.storage_rounded, text: 'Offline · SQLite'),
            _Chip(icon: Icons.fingerprint_rounded, text: 'Biometric export'),
            _Chip(icon: Icons.photo_library_rounded, text: 'Photos & videos'),
          ]),
          const SizedBox(height: 32),
        ],
        AnimatedBuilder(
          animation: anim,
          builder: (_, __) {
            double bob(double phase) => sin((anim.value + phase) * 2 * pi) * 5;
            return SizedBox(
              height: 140,
              child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
                Positioned(
                  top: bob(0.33),
                  left: 28,
                  right: 28,
                  child: const _ReportCard(
                    title: 'Login OTP not arriving',
                    meta: 'Medium · 1 video · Redmi Note 12',
                    icon: Icons.sms_failed_rounded,
                    faded: 0.55,
                  ),
                ),
                Positioned(
                  top: 24 + bob(0.16),
                  left: 14,
                  right: 14,
                  child: const _ReportCard(
                    title: 'Images blurry after upload',
                    meta: 'Low · 1 screenshot · Galaxy A54',
                    icon: Icons.image_not_supported_rounded,
                    faded: 0.8,
                  ),
                ),
                Positioned(
                  top: 50 + bob(0),
                  left: 0,
                  right: 0,
                  child: const _ReportCard(
                    title: 'Checkout button freezes',
                    meta: 'High · 2 screenshots · Pixel 7',
                    icon: Icons.feedback_rounded,
                    done: true,
                  ),
                ),
              ]),
            );
          },
        ),
        if (roomy) ...[
          const SizedBox(height: 26),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(40),
              boxShadow: [BoxShadow(color: AppColors.ink.withOpacity(0.18), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.lock_rounded, color: Colors.white, size: 16),
              SizedBox(width: 8),
              Text('3 reports ready',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5)),
              SizedBox(width: 10),
              Text('Export CSV →',
                  style: TextStyle(color: Color(0xFFB9A8FF), fontWeight: FontWeight.w800, fontSize: 13.5)),
            ]),
          ),
        ],
      ]);
    });
  }
}

class _ReportCard extends StatelessWidget {
  final String title, meta;
  final IconData icon;
  final bool done;
  final double faded;
  const _ReportCard({
    required this.title,
    required this.meta,
    required this.icon,
    this.done = false,
    this.faded = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: faded,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.line),
          boxShadow: [
            BoxShadow(color: AppColors.accent.withOpacity(0.14), blurRadius: 30, offset: const Offset(0, 14)),
          ],
        ),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(13)),
            child: Icon(icon, color: AppColors.accent, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 4),
              Text(meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ]),
          ),
          if (done) const Icon(Icons.check_circle_rounded, color: AppColors.success),
        ]),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Chip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.85),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: AppColors.accent),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: AppColors.ink)),
        ]),
      );
}

class _GoogleG extends StatelessWidget {
  const _GoogleG();
  @override
  Widget build(BuildContext context) => Container(
        width: 26,
        height: 26,
        alignment: Alignment.center,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
        child: const Text('G',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF4285F4))),
      );
}

class _Blobs extends CustomPainter {
  final double t;
  _Blobs(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final a = t * 2 * pi;
    void blob(Offset c, double r, Color col) => canvas.drawCircle(
          c,
          r,
          Paint()
            ..color = col
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 60),
        );
    blob(Offset(size.width * (0.85 + 0.05 * sin(a)), size.height * (0.12 + 0.03 * cos(a))), 140,
        AppColors.accent.withOpacity(0.18));
    blob(Offset(size.width * (0.1 + 0.05 * cos(a)), size.height * (0.4 + 0.04 * sin(a))), 120,
        const Color(0xFF00C2FF).withOpacity(0.12));
  }

  @override
  bool shouldRepaint(covariant _Blobs old) => old.t != t;
}
