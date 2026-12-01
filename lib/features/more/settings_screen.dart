import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../data/admin_store.dart';
import '../../data/auth_controller.dart';
import '../../data/models.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.initialTeam = false});
  final bool initialTeam;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late int _seg = widget.initialTeam ? 1 : 0;
  final _toggles = <String, bool>{
    'Order notifications': true,
    'Low-stock alerts': true,
    'Real-time sync': true,
    'Haptic feedback': true,
    'Two-factor authentication': true,
    'Biometric unlock': false,
  };

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final canTeam = auth.can(Permission.manageTeam);
    return Scaffold(
      body: AuroraBackground(
        intensity: 0.6,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            PremiumSliverHeader(
              title: _seg == 0 ? 'Settings' : 'Team & roles',
              subtitle: _seg == 0 ? 'Preferences & security' : 'Role-based access control',
              leading: CircleIconButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.pop(context)),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                child: SegmentedPills(
                  labels: const ['Preferences', 'Team'],
                  icons: const [Icons.tune_rounded, Icons.groups_rounded],
                  index: _seg,
                  onChanged: (i) => setState(() => _seg = i),
                ),
              ),
            ),
            if (_seg == 0)
              SliverToBoxAdapter(child: _preferences())
            else if (!canTeam)
              SliverFillRemaining(hasScrollBody: false, child: RestrictedView(section: 'Team management', role: auth.user!.role))
            else
              SliverToBoxAdapter(child: _team()),
            const SliverToBoxAdapter(child: SizedBox(height: 50)),
          ],
        ),
      ),
    );
  }

  Widget _preferences() {
    final groups = {
      'Notifications': [('Order notifications', Icons.notifications_active_rounded, AppColors.primary), ('Low-stock alerts', Icons.inventory_rounded, AppColors.warning)],
      'Experience': [('Real-time sync', Icons.sync_rounded, AppColors.secondary), ('Haptic feedback', Icons.vibration_rounded, AppColors.accent)],
      'Security': [('Two-factor authentication', Icons.shield_rounded, AppColors.success), ('Biometric unlock', Icons.fingerprint_rounded, AppColors.info)],
    };
    var idx = 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(4, 18, 0, 10), child: Text('APPEARANCE', style: AppText.label)),
          Entry(
            child: GlassCard(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const TintIcon(icon: Icons.palette_rounded, color: AppColors.primary, size: 38),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Theme', style: AppText.title.copyWith(fontSize: 14)),
                      Text('White is the default; Black is the secondary theme', style: AppText.caption),
                    ]),
                  ),
                ]),
                const SizedBox(height: 14),
                const ThemeModePicker(),
              ]),
            ),
          ),
          for (final g in groups.entries) ...[
            Padding(padding: const EdgeInsets.fromLTRB(4, 18, 0, 10), child: Text(g.key.toUpperCase(), style: AppText.label)),
            Entry(
              index: idx++,
              child: GlassCard(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
                child: Column(children: [
                  for (final t in g.value)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        TintIcon(icon: t.$2, color: t.$3, size: 38),
                        const SizedBox(width: 12),
                        Expanded(child: Text(t.$1, style: AppText.title.copyWith(fontSize: 14))),
                        Switch(
                          value: _toggles[t.$1]!,
                          onChanged: (v) {
                            HapticFeedback.selectionClick();
                            setState(() => _toggles[t.$1] = v);
                          },
                        ),
                      ]),
                    ),
                ]),
              ),
            ),
          ],
          Padding(padding: const EdgeInsets.fromLTRB(4, 18, 0, 10), child: Text('ABOUT', style: AppText.label)),
          GlassCard(
            child: Column(children: [
              Row(children: [
                const GlowIcon(icon: Icons.blur_on_rounded, colors: [AppColors.primary, AppColors.secondary]),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Lumora Admin', style: AppText.title),
                    Text('Version 1.0.0 · Build 2026.11', style: AppText.caption),
                  ]),
                ),
              ]),
              Divider(height: 28, color: AppColors.stroke),
              const DevelopedBy(),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _team() {
    final team = AdminStore.team;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          for (final r in UserRole.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Entry(
                index: r.index,
                child: GlassCard(
                  borderColor: r.colors.first.withValues(alpha: 0.35),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      GlowIcon(icon: r.icon, colors: r.colors, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(r.label, style: AppText.title),
                          Text(r.blurb, style: AppText.caption),
                        ]),
                      ),
                      Text('${team.where((m) => m.role == r).length}', style: AppText.h2),
                    ]),
                    const SizedBox(height: 12),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final p in rolePermissions[r]!) StatusChip(label: p.label, color: r.colors.last, dense: true, icon: Icons.check_rounded),
                    ]),
                  ]),
                ),
              ),
            ),
          Padding(padding: const EdgeInsets.fromLTRB(4, 12, 0, 10), child: Text('MEMBERS', style: AppText.label)),
          for (var i = 0; i < team.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Entry(
                index: i + 3,
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  radius: 22,
                  child: Row(children: [
                    GradientAvatar(imageUrl: team[i].avatarUrl, name: team[i].name, colors: team[i].role.colors, size: 44, online: team[i].online),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(team[i].name, style: AppText.title.copyWith(fontSize: 14)),
                        Text(team[i].email, style: AppText.caption, overflow: TextOverflow.ellipsis),
                      ]),
                    ),
                    StatusChip(label: team[i].role.label, color: team[i].role.colors.first, icon: team[i].role.icon, dense: true),
                  ]),
                ),
              ),
            ),
          const SizedBox(height: 8),
          GradientButton(
            label: 'Invite team member',
            icon: Icons.person_add_alt_1_rounded,
            onPressed: () async {
              await Future<void>.delayed(const Duration(milliseconds: 900));
              if (mounted) showToast(context, 'Invite link copied to clipboard', icon: Icons.link_rounded, color: AppColors.info);
            },
          ),
        ],
      ),
    );
  }
}
