import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../data/admin_store.dart';
import '../../data/auth_controller.dart';
import '../../data/models.dart';
import '../auth/login_screen.dart';

/// Holographic 3D access card for the signed-in user.
class AccessCard extends StatefulWidget {
  const AccessCard({super.key, required this.user});
  final AdminUser user;
  @override
  State<AccessCard> createState() => _AccessCardState();
}

class _AccessCardState extends State<AccessCard> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return TiltCard(
      radius: 26,
      shadowColor: u.role.colors.first,
      child: AspectRatio(
        aspectRatio: 1.6,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) => Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [u.role.colors.first, Color.lerp(u.role.colors.first, u.role.colors.last, 0.5)!, u.role.colors.last],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                begin: Alignment(-2 + _c.value * 4, -1),
                end: Alignment(-1 + _c.value * 4, 1),
                colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: 0.18), Colors.white.withValues(alpha: 0)],
              ),
            ),
            child: child,
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.blur_on_rounded, color: Colors.white, size: 26),
                  const SizedBox(width: 6),
                  Text('LUMORA ACCESS', style: AppText.label.copyWith(color: Colors.white, letterSpacing: 2.5)),
                  const Spacer(),
                  Icon(u.role.icon, color: Colors.white, size: 24),
                ]),
                const Spacer(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Security chip
                    Container(
                      width: 44,
                      height: 32,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(7),
                        gradient: const LinearGradient(colors: [Color(0xFFFFE29F), Color(0xFFD4A84B)]),
                      ),
                      child: CustomPaint(painter: _ChipPainter()),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white70, width: 1.5)),
                      child: GradientAvatar(imageUrl: u.avatarUrl, name: u.name, colors: u.role.colors, size: 52),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(u.name, style: AppText.h2.copyWith(color: Colors.white)),
                const SizedBox(height: 2),
                Row(children: [
                  Text(u.role.label.toUpperCase(), style: AppText.label.copyWith(color: Colors.white70, letterSpacing: 2)),
                  const Spacer(),
                  Text(u.id, style: AppText.caption.copyWith(color: Colors.white70, letterSpacing: 2)),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawLine(Offset(s.width / 3, 0), Offset(s.width / 3, s.height), p);
    canvas.drawLine(Offset(s.width * 2 / 3, 0), Offset(s.width * 2 / 3, s.height), p);
    canvas.drawLine(Offset(0, s.height / 2), Offset(s.width, s.height / 2), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

void signOut(BuildContext context) async {
  final ok = await confirmDialog(context,
      title: 'Sign out?', message: 'You\'ll need to authenticate again to access the command center.', confirm: 'Sign out', icon: Icons.logout_rounded);
  if (!ok || !context.mounted) return;
  StoreScope.read(context).stopLive();
  AuthScope.read(context).signOut();
  Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(fadeRoute(const LoginScreen()), (_) => false);
}

class ProfileSheet extends StatelessWidget {
  const ProfileSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user;
    if (user == null) return const SizedBox.shrink();
    final perms = rolePermissions[user.role]!;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AccessCard(user: user),
          const SizedBox(height: 20),
          Text('YOUR PERMISSIONS', style: AppText.label),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final p in Permission.values)
              StatusChip(
                label: p.label,
                color: perms.contains(p) ? AppColors.success : AppColors.textMuted,
                icon: perms.contains(p) ? Icons.check_rounded : Icons.lock_rounded,
                dense: true,
              ),
          ]),
          const SizedBox(height: 22),
          GhostButton(label: 'Sign out', icon: Icons.logout_rounded, color: AppColors.danger, onTap: () {
            final rootContext = Navigator.of(context, rootNavigator: true).context;
            Navigator.pop(context);
            signOut(rootContext);
          }),
        ],
      ),
    );
  }
}
