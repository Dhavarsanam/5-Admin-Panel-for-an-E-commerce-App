import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../data/admin_store.dart';
import '../../data/models.dart';
import 'promotions_screen.dart';

class PromotionEditorSheet extends StatefulWidget {
  const PromotionEditorSheet({super.key});
  @override
  State<PromotionEditorSheet> createState() => _PromotionEditorSheetState();
}

class _PromotionEditorSheetState extends State<PromotionEditorSheet> {
  final _title = TextEditingController(text: 'Weekend Flash Sale');
  final _code = TextEditingController(text: 'FLASH20');
  var _type = PromoType.percent;
  double _value = 20;
  int _days = 7;
  int _palette = 4;

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() {}));
    _code.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    _code.dispose();
    super.dispose();
  }

  void _generate() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = math.Random();
    HapticFeedback.selectionClick();
    _code.text = List.generate(8, (_) => chars[r.nextInt(chars.length)]).join();
  }

  Promotion get _draft {
    final now = DateTime.now();
    return Promotion(
      id: 'PR${now.millisecondsSinceEpoch}',
      title: _title.text.isEmpty ? 'Untitled promotion' : _title.text,
      code: _code.text.isEmpty ? 'CODE' : _code.text.toUpperCase(),
      type: _type,
      value: _type == PromoType.freeShipping ? 0 : _value.roundToDouble(),
      start: now,
      end: now.add(Duration(days: _days)),
      used: 0,
      limit: 1000,
      colors: AppColors.palettes[_palette],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('New promotion', style: AppText.h1),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: PromoTicket(key: ValueKey('$_palette$_type'), promo: _draft, interactive: false),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: AppColors.palettes.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => Pressable(
                onTap: () => setState(() => _palette = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: AppColors.palettes[i]),
                    border: Border.all(color: i == _palette ? (AppColors.isDark ? Colors.white : AppColors.textPrimary) : Colors.transparent, width: 3),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(controller: _title, decoration: const InputDecoration(labelText: 'Campaign title', prefixIcon: Icon(Icons.campaign_rounded))),
          const SizedBox(height: 12),
          TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: 'Coupon code',
              prefixIcon: const Icon(Icons.confirmation_number_rounded),
              suffixIcon: IconButton(icon: const Icon(Icons.casino_rounded, color: AppColors.secondary), onPressed: _generate),
            ),
          ),
          const SizedBox(height: 16),
          SegmentedPills(
            labels: const ['Percent', 'Fixed', 'Shipping'],
            icons: [for (final t in PromoType.values) t.icon],
            index: _type.index,
            onChanged: (i) => setState(() => _type = PromoType.values[i]),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            child: _type == PromoType.freeShipping
                ? const SizedBox(width: double.infinity, height: 8)
                : Column(children: [
                    const SizedBox(height: 16),
                    Row(children: [
                      Text('Discount', style: AppText.title),
                      const Spacer(),
                      GradientText(_type == PromoType.percent ? '${_value.round()}%' : '\$${_value.round()}', style: AppText.h1),
                    ]),
                    Slider(
                      value: _value,
                      min: 5,
                      max: _type == PromoType.percent ? 80 : 200,
                      onChanged: (v) {
                        HapticFeedback.selectionClick();
                        setState(() => _value = v);
                      },
                    ),
                  ]),
          ),
          const SizedBox(height: 6),
          Text('DURATION', style: AppText.label),
          const SizedBox(height: 10),
          Row(children: [
            for (final d in [1, 3, 7, 14, 30]) ...[
              Expanded(
                child: Pressable(
                  onTap: () => setState(() => _days = d),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: d == _days ? LinearGradient(colors: AppColors.palettes[_palette]) : null,
                      color: d == _days ? null : AppColors.overlay.withValues(alpha: 0.05),
                      border: Border.all(color: d == _days ? Colors.transparent : AppColors.stroke),
                    ),
                    child: Text('${d}d', style: TextStyle(fontWeight: FontWeight.w800, color: d == _days ? Colors.white : AppColors.textSecondary)),
                  ),
                ),
              ),
              if (d != 30) const SizedBox(width: 8),
            ],
          ]),
          const SizedBox(height: 24),
          GradientButton(
            label: 'Launch promotion',
            icon: Icons.rocket_launch_rounded,
            colors: AppColors.palettes[_palette],
            onPressed: () async {
              await Future<void>.delayed(const Duration(milliseconds: 800));
              if (!context.mounted) return;
              StoreScope.read(context).addPromotion(_draft);
              Future.delayed(const Duration(milliseconds: 900), () {
                if (context.mounted) Navigator.pop(context);
              });
            },
          ),
        ],
      ),
    );
  }
}
