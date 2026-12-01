import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../core/widgets/orbit_logo.dart';
import '../../data/auth_controller.dart';
import '../../data/models.dart';
import '../shell/app_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  var _role = UserRole.admin;
  final _email = TextEditingController(text: UserRole.admin.demoEmail);
  final _password = TextEditingController(text: 'lumora2026');
  final _shakeKey = GlobalKey<ShakeState>();
  bool _obscure = true;
  bool _remember = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _selectRole(UserRole r) {
    setState(() {
      _role = r;
      _email.text = r.demoEmail;
      _error = null;
    });
  }

  void _enter() {
    Navigator.of(context).pushReplacement(fadeRoute(const AppShell()));
  }

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    try {
      await AuthScope.read(context).signIn(email: _email.text, password: _password.text, role: _role);
      Future.delayed(const Duration(milliseconds: 850), () {
        if (mounted) _enter();
      });
    } on AuthException catch (e) {
      setState(() => _error = e.message);
      _shakeKey.currentState?.shake();
      rethrow;
    }
  }

  Future<void> _biometric() async {
    HapticFeedback.mediumImpact();
    final ok = await showGlassSheet<bool>(context, builder: (_) => _BiometricSheet(role: _role));
    if (ok == true && mounted) _enter();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: AuroraBackground(
        child: SafeArea(
          child: Stack(
            children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Column(
              children: [
                const Entry(child: OrbitLogo(size: 128)),
                const SizedBox(height: 14),
                Entry(
                  index: 1,
                  child: GradientText('Welcome back',
                      style: AppText.display, gradient: LinearGradient(colors: AppColors.isDark ? const [Colors.white, Color(0xFFC9D0FF)] : [AppColors.textPrimary, AppColors.primary])),
                ),
                const SizedBox(height: 6),
                Entry(
                  index: 2,
                  child: Text('Sign in to your Lumora command center', style: AppText.body, textAlign: TextAlign.center),
                ),
                const SizedBox(height: 26),
                Entry(
                  index: 3,
                  child: Shake(
                    key: _shakeKey,
                    child: GlassCard(
                      blur: true,
                      radius: 30,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SIGN IN AS', style: AppText.label),
                          const SizedBox(height: 10),
                          _RoleSelector(role: _role, onChanged: _selectRole),
                          const SizedBox(height: 20),
                          TextField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                            decoration: const InputDecoration(labelText: 'Work email', prefixIcon: Icon(Icons.alternate_email_rounded)),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _password,
                            obscureText: _obscure,
                            onSubmitted: (_) => _signIn().catchError((_) {}),
                            style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => _obscure = !_obscure),
                                icon: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 250),
                                  transitionBuilder: (c, a) => RotationTransition(turns: Tween(begin: 0.6, end: 1.0).animate(a), child: FadeTransition(opacity: a, child: c)),
                                  child: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded, key: ValueKey(_obscure)),
                                ),
                              ),
                            ),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            child: _error == null
                                ? const SizedBox(width: double.infinity)
                                : Padding(
                                    padding: const EdgeInsets.only(top: 12),
                                    child: Row(children: [
                                      const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text(_error!, style: AppText.body.copyWith(color: AppColors.danger, fontSize: 13))),
                                    ]),
                                  ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              SizedBox(
                                height: 28,
                                child: Switch(value: _remember, onChanged: (v) => setState(() => _remember = v)),
                              ),
                              const SizedBox(width: 6),
                              Text('Keep me signed in', style: AppText.body.copyWith(fontSize: 13)),
                              const Spacer(),
                              Pressable(
                                onTap: () => showToast(context, 'Reset link sent to ${_email.text}', icon: Icons.mark_email_read_rounded, color: AppColors.info),
                                child: const Text('Forgot?', style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w700, fontSize: 13)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          GradientButton(label: 'Sign in securely', icon: Icons.arrow_forward_rounded, colors: _role.colors, onPressed: _signIn),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Entry(
                  index: 4,
                  child: Row(children: [
                    const Expanded(child: Divider()),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('or continue with', style: AppText.caption)),
                    const Expanded(child: Divider()),
                  ]),
                ),
                const SizedBox(height: 18),
                Entry(
                  index: 5,
                  child: Row(
                    children: [
                      Expanded(child: GhostButton(label: 'Face / Touch ID', icon: Icons.fingerprint_rounded, onTap: _biometric, height: 54)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GhostButton(
                          label: 'SSO',
                          icon: Icons.key_rounded,
                          height: 54,
                          onTap: () => showToast(context, 'SSO is configured by your organization', icon: Icons.key_rounded, color: AppColors.info),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Entry(
                  index: 6,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.verified_user_rounded, size: 14, color: AppColors.success),
                      const SizedBox(width: 6),
                      Text('Role-based access · End-to-end encrypted', style: AppText.caption),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Entry(index: 7, child: DevelopedBy()),
              ],
            ),
          ),
              const Positioned(top: 8, right: 12, child: ThemeToggleButton()),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleSelector extends StatelessWidget {
  const _RoleSelector({required this.role, required this.onChanged});
  final UserRole role;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            for (final r in UserRole.values) ...[
              Expanded(
                child: Pressable(
                  onTap: () => onChanged(r),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: r == role ? LinearGradient(colors: r.colors, begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
                      color: r == role ? null : AppColors.overlay.withValues(alpha: 0.04),
                      border: Border.all(color: r == role ? Colors.white.withValues(alpha: 0.3) : AppColors.stroke),
                      boxShadow: r == role
                          ? [BoxShadow(color: r.colors.first.withValues(alpha: 0.5), blurRadius: 22, offset: const Offset(0, 10), spreadRadius: -6)]
                          : null,
                    ),
                    child: Column(
                      children: [
                        AnimatedScale(
                          scale: r == role ? 1.15 : 1,
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.elasticOut,
                          child: Icon(r.icon, color: r == role ? Colors.white : AppColors.textMuted, size: 24),
                        ),
                        const SizedBox(height: 6),
                        Text(r.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: r == role ? Colors.white : AppColors.textSecondary,
                            )),
                      ],
                    ),
                  ),
                ),
              ),
              if (r != UserRole.values.last) const SizedBox(width: 10),
            ],
          ],
        ),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (c, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a), child: c),
          ),
          child: Text(role.blurb, key: ValueKey(role), style: AppText.caption),
        ),
      ],
    );
  }
}

class _BiometricSheet extends StatefulWidget {
  const _BiometricSheet({required this.role});
  final UserRole role;
  @override
  State<_BiometricSheet> createState() => _BiometricSheetState();
}

class _BiometricSheetState extends State<_BiometricSheet> with SingleTickerProviderStateMixin {
  late final _scan = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
  bool _done = false;

  @override
  void initState() {
    super.initState();
    AuthScope.read(context).signInWithBiometrics(widget.role).then((_) async {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() => _done = true);
      _scan.stop();
      await Future<void>.delayed(const Duration(milliseconds: 800));
      if (mounted) Navigator.pop(context, true);
    });
  }

  @override
  void dispose() {
    _scan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = _done ? AppColors.success : AppColors.secondary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 130,
            height: 130,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.08),
                    border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5),
                    boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 40)],
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.elasticOut), child: c),
                  child: Icon(_done ? Icons.check_rounded : Icons.fingerprint_rounded, key: ValueKey(_done), size: 66, color: color),
                ),
                if (!_done)
                  AnimatedBuilder(
                    animation: _scan,
                    builder: (context, _) => Positioned(
                      top: 22 + _scan.value * 80,
                      child: Container(
                        width: 80,
                        height: 2.5,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [Colors.transparent, color, Colors.transparent]),
                          boxShadow: [BoxShadow(color: color, blurRadius: 10)],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(_done ? 'Identity verified' : 'Scanning…', key: ValueKey(_done), style: AppText.h2),
          ),
          const SizedBox(height: 6),
          Text('Signing in as ${widget.role.label}', style: AppText.body),
        ],
      ),
    );
  }
}
