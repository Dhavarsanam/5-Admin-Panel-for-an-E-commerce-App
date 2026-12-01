import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../core/widgets/orbit_logo.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2900))..forward();

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        Navigator.of(context).pushReplacement(fadeRoute(const LoginScreen()));
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Animation<double> _iv(double a, double b, [Curve curve = Curves.easeOutCubic]) =>
      CurvedAnimation(parent: _c, curve: Interval(a, b, curve: curve));

  @override
  Widget build(BuildContext context) {
    final logo = _iv(0, 0.45, Curves.elasticOut);
    final progress = _iv(0.3, 1, Curves.easeInOutCubic);
    const word = 'LUMORA';
    return Scaffold(
      body: AuroraBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
        Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  scale: logo.value,
                  child: Transform.rotate(angle: (1 - logo.value) * -1.2, child: const OrbitLogo(size: 180)),
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < word.length; i++)
                      Builder(builder: (context) {
                        final t = _iv(0.25 + i * 0.05, 0.55 + i * 0.05, Curves.easeOutBack).value;
                        return Opacity(
                          opacity: t.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0, (1 - t) * 24),
                            child: GradientText(
                              word[i],
                              style: AppText.display.copyWith(fontSize: 40, letterSpacing: 10, fontWeight: FontWeight.w900),
                              gradient: LinearGradient(colors: AppColors.isDark ? const [Colors.white, Color(0xFFBFC8FF)] : [AppColors.textPrimary, AppColors.primary]),
                            ),
                          ),
                        );
                      }),
                  ],
                ),
                const SizedBox(height: 6),
                Opacity(
                  opacity: _iv(0.55, 0.8).value,
                  child: Text('COMMERCE COMMAND CENTER', style: AppText.label.copyWith(letterSpacing: 4, color: AppColors.textSecondary)),
                ),
                const SizedBox(height: 40),
                Container(
                  width: 160,
                  height: 3,
                  decoration: BoxDecoration(color: AppColors.overlay.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(2)),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: progress.value.clamp(0.001, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: [BoxShadow(color: AppColors.secondary.withValues(alpha: 0.8), blurRadius: 8)],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
            Positioned(
              left: 0,
              right: 0,
              bottom: MediaQuery.paddingOf(context).bottom + 36,
              child: FadeTransition(opacity: _iv(0.5, 0.85), child: const DevelopedBy()),
            ),
          ],
        ),
      ),
    );
  }
}
