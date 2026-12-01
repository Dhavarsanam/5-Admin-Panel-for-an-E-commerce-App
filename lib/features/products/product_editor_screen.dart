import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../core/widgets/net_image.dart';
import '../../data/admin_store.dart';
import '../../data/models.dart';

/// Add / edit product with a live 3D preview card that updates as you type.
class ProductEditorScreen extends StatefulWidget {
  const ProductEditorScreen({super.key, this.product});
  final Product? product;

  @override
  State<ProductEditorScreen> createState() => _ProductEditorScreenState();
}

class _ProductEditorScreenState extends State<ProductEditorScreen> {
  static const _icons = [
    Icons.headphones_rounded, Icons.watch_rounded, Icons.phone_iphone_rounded, Icons.laptop_mac_rounded,
    Icons.camera_alt_rounded, Icons.checkroom_rounded, Icons.backpack_rounded, Icons.diamond_rounded,
    Icons.chair_rounded, Icons.coffee_maker_rounded, Icons.spa_rounded, Icons.sports_basketball_rounded,
  ];

  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _price = TextEditingController(text: widget.product?.price.toStringAsFixed(2) ?? '');
  late final _compare = TextEditingController(text: widget.product?.comparePrice?.toStringAsFixed(2) ?? '');
  late final _stock = TextEditingController(text: '${widget.product?.stock ?? 50}');
  late final _sku = TextEditingController(text: widget.product?.sku ?? 'LM-NEW-${DateTime.now().millisecond + 1000}');
  late final _desc = TextEditingController(text: widget.product?.description ?? '');
  late String _category = widget.product?.category ?? AdminStore.categories.first;
  late IconData _icon = widget.product?.icon ?? _icons.first;
  late List<Color> _colors = widget.product?.colors ?? AppColors.palettes.first;
  late double _threshold = (widget.product?.lowStockThreshold ?? 15).toDouble();
  late bool _active = widget.product?.active ?? true;
  late String? _imageUrl = widget.product?.imageUrl;
  late Uint8List? _imageBytes = widget.product?.imageBytes;
  final _picker = ImagePicker();

  bool get _editing => widget.product != null;
  bool get _hasPhoto => _imageUrl != null || _imageBytes != null;

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(source: source, maxWidth: 1600, imageQuality: 85);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      HapticFeedback.lightImpact();
      setState(() {
        _imageBytes = bytes;
        _imageUrl = null;
      });
    } catch (_) {
      if (mounted) {
        showToast(context, source == ImageSource.camera ? 'Camera is unavailable' : 'Couldn\'t open your photos',
            icon: Icons.no_photography_rounded, color: AppColors.danger);
      }
    }
  }

  Future<void> _openLibrary() async {
    final url = await showGlassSheet<String>(context, builder: (_) => const _StockLibrarySheet());
    if (url == null || !mounted) return;
    setState(() {
      _imageUrl = url;
      _imageBytes = null;
    });
  }

  @override
  void initState() {
    super.initState();
    for (final c in [_name, _price, _compare]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _price, _compare, _stock, _sku, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      throw Exception('invalid');
    }
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    final store = StoreScope.read(context);
    final compare = double.tryParse(_compare.text);
    final base = widget.product;
    final p = Product(
      id: base?.id ?? store.nextProductId(),
      name: _name.text.trim(),
      category: _category,
      price: double.parse(_price.text),
      comparePrice: compare != null && compare > 0 ? compare : null,
      stock: int.tryParse(_stock.text) ?? 0,
      lowStockThreshold: _threshold.round(),
      sold: base?.sold ?? 0,
      rating: base?.rating ?? 5.0,
      icon: _icon,
      colors: _colors,
      sku: _sku.text.trim(),
      description: _desc.text.trim().isEmpty ? 'No description yet.' : _desc.text.trim(),
      active: _active,
      vendor: base?.vendor ?? 'Lumora Originals',
      imageUrl: _imageUrl,
      imageBytes: _imageBytes,
    );
    _editing ? store.updateProduct(p) : store.addProduct(p);
    Future.delayed(const Duration(milliseconds: 950), () {
      if (!mounted) return;
      Navigator.pop(context);
      showToast(context, _editing ? 'Changes saved' : 'Product published');
    });
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;
  String? _priceValidator(String? v) {
    final d = double.tryParse(v ?? '');
    if (d == null || d <= 0) return 'Enter a valid price';
    return null;
  }

  InputDecoration _dec(String label, IconData icon, {String? prefix}) =>
      InputDecoration(labelText: label, prefixIcon: Icon(icon), prefixText: prefix);

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final price = double.tryParse(_price.text);
    final compare = double.tryParse(_compare.text);
    return Scaffold(
      body: AuroraBackground(
        intensity: 0.6,
        child: Form(
          key: _form,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20, top + 8, 20, MediaQuery.paddingOf(context).bottom + 30),
            children: [
              Row(children: [
                CircleIconButton(icon: Icons.close_rounded, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 8),
                Expanded(child: Text(_editing ? 'Edit product' : 'New product', style: AppText.h1)),
              ]),
              const SizedBox(height: 18),
              // Live preview
              Entry(
                child: TiltCard(
                  radius: 28,
                  shadowColor: _colors.first,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      color: AppColors.surface,
                      border: Border.all(color: _colors.first.withValues(alpha: 0.4)),
                    ),
                    child: Row(children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        transitionBuilder: (c, a) => RotationTransition(
                          turns: Tween(begin: -0.1, end: 0.0).animate(a),
                          child: ScaleTransition(scale: a, child: c),
                        ),
                        child: ProductArtRaw(
                          key: ValueKey('$_icon${_colors.first}$_imageUrl${_imageBytes?.length}'),
                          icon: _icon,
                          colors: _colors,
                          size: 92,
                          imageUrl: _imageUrl,
                          imageBytes: _imageBytes,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('LIVE PREVIEW', style: AppText.label.copyWith(color: _colors.last)),
                            const SizedBox(height: 6),
                            Text(_name.text.isEmpty ? 'Product name' : _name.text,
                                style: AppText.title.copyWith(color: _name.text.isEmpty ? AppColors.textMuted : AppColors.textPrimary),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Text(_category, style: AppText.caption),
                            const SizedBox(height: 8),
                            Row(children: [
                              Text(price == null ? '\$0.00' : money(price), style: AppText.h2.copyWith(fontSize: 18)),
                              if (compare != null && price != null && compare > price) ...[
                                const SizedBox(width: 8),
                                Text(money(compare), style: AppText.caption.copyWith(decoration: TextDecoration.lineThrough)),
                              ],
                            ]),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
              _label('Photo'),
              Entry(
                index: 1,
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(children: [
                    AspectRatio(
                      aspectRatio: 16 / 10,
                      child: Stack(fit: StackFit.expand, children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 450),
                          child: _hasPhoto
                              ? ClipRRect(
                                  key: ValueKey('$_imageUrl${_imageBytes?.length}'),
                                  borderRadius: BorderRadius.circular(18),
                                  child: NetImage(
                                    url: _imageUrl,
                                    bytes: _imageBytes,
                                    width: 600,
                                    fallback: ColoredBox(color: _colors.first.withValues(alpha: 0.3)),
                                  ),
                                )
                              : Container(
                                  key: const ValueKey('empty'),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: AppColors.strokeStrong),
                                    color: AppColors.overlay.withValues(alpha: 0.03),
                                  ),
                                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                    Icon(Icons.add_photo_alternate_rounded, size: 40, color: _colors.last),
                                    const SizedBox(height: 8),
                                    Text('Add a product photo', style: AppText.title.copyWith(fontSize: 14)),
                                    Text('Without one, generated art is used', style: AppText.caption),
                                  ]),
                                ),
                        ),
                        if (_hasPhoto)
                          Positioned(
                            top: 10,
                            right: 10,
                            child: CircleIconButton(
                              icon: Icons.delete_outline_rounded,
                              size: 38,
                              color: AppColors.danger,
                              onTap: () => setState(() {
                                _imageUrl = null;
                                _imageBytes = null;
                              }),
                            ),
                          ),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: GhostButton(label: 'Gallery', icon: Icons.photo_library_rounded, height: 44, onTap: () => _pick(ImageSource.gallery))),
                      const SizedBox(width: 8),
                      Expanded(child: GhostButton(label: 'Camera', icon: Icons.photo_camera_rounded, height: 44, onTap: () => _pick(ImageSource.camera))),
                      const SizedBox(width: 8),
                      Expanded(child: GhostButton(label: 'Library', icon: Icons.collections_rounded, height: 44, onTap: _openLibrary)),
                    ]),
                  ]),
                ),
              ),
              _label('Appearance'),
              Entry(
                index: 1,
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 44,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: AppColors.palettes.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, i) {
                            final pal = AppColors.palettes[i];
                            final sel = pal == _colors;
                            return Pressable(
                              onTap: () => setState(() => _colors = pal),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                width: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(colors: pal),
                                  border: Border.all(color: sel ? (AppColors.isDark ? Colors.white : AppColors.textPrimary) : Colors.transparent, width: 3),
                                  boxShadow: sel ? [BoxShadow(color: pal.first.withValues(alpha: 0.6), blurRadius: 12)] : null,
                                ),
                                child: sel ? const Icon(Icons.check_rounded, color: Colors.white, size: 18) : null,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final ic in _icons)
                            Pressable(
                              onTap: () => setState(() => _icon = ic),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  gradient: ic == _icon ? LinearGradient(colors: _colors) : null,
                                  color: ic == _icon ? null : AppColors.overlay.withValues(alpha: 0.05),
                                  border: Border.all(color: ic == _icon ? Colors.transparent : AppColors.stroke),
                                ),
                                child: Icon(ic, size: 22, color: ic == _icon ? Colors.white : AppColors.textSecondary),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              _label('Details'),
              Entry(
                index: 2,
                child: Column(children: [
                  TextFormField(controller: _name, validator: _required, textCapitalization: TextCapitalization.words, decoration: _dec('Product name', Icons.label_rounded)),
                  const SizedBox(height: 12),
                  TextFormField(controller: _sku, validator: _required, decoration: _dec('SKU', Icons.qr_code_2_rounded)),
                  const SizedBox(height: 12),
                  TextFormField(controller: _desc, maxLines: 3, decoration: _dec('Description', Icons.notes_rounded)),
                ]),
              ),
              _label('Category'),
              Entry(
                index: 3,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in AdminStore.categories)
                      Pressable(
                        onTap: () => setState(() => _category = c),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: c == _category ? LinearGradient(colors: _colors) : null,
                            color: c == _category ? null : AppColors.overlay.withValues(alpha: 0.05),
                            border: Border.all(color: c == _category ? Colors.transparent : AppColors.stroke),
                          ),
                          child: Text(c,
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: c == _category ? Colors.white : AppColors.textSecondary)),
                        ),
                      ),
                  ],
                ),
              ),
              _label('Pricing & stock'),
              Entry(
                index: 4,
                child: Column(children: [
                  Row(children: [
                    Expanded(
                      child: TextFormField(
                        controller: _price,
                        validator: _priceValidator,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                        decoration: _dec('Price', Icons.attach_money_rounded),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _compare,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                        decoration: _dec('Compare at', Icons.price_change_rounded),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _stock,
                    validator: _required,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _dec('Units in stock', Icons.inventory_rounded),
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
                    child: Column(children: [
                      Row(children: [
                        const Icon(Icons.notifications_active_rounded, color: AppColors.warning, size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: Text('Low-stock alert', style: AppText.title.copyWith(fontSize: 14))),
                        Text('${_threshold.round()} units', style: AppText.title.copyWith(color: AppColors.warning, fontSize: 14)),
                        const SizedBox(width: 8),
                      ]),
                      Slider(value: _threshold, min: 0, max: 100, divisions: 20, onChanged: (v) {
                        HapticFeedback.selectionClick();
                        setState(() => _threshold = v);
                      }),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
                    child: Row(children: [
                      const Icon(Icons.public_rounded, color: AppColors.success, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text('Publish to storefront', style: AppText.title.copyWith(fontSize: 14))),
                      Switch(value: _active, onChanged: (v) => setState(() => _active = v)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 28),
              GradientButton(
                label: _editing ? 'Save changes' : 'Publish product',
                icon: _editing ? Icons.save_rounded : Icons.rocket_launch_rounded,
                colors: _colors,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 0, 10),
        child: Text(t.toUpperCase(), style: AppText.label),
      );
}

/// Grid of curated studio photos; returns the chosen URL.
class _StockLibrarySheet extends StatelessWidget {
  const _StockLibrarySheet();

  @override
  Widget build(BuildContext context) {
    final photos = AdminStore.stockLibrary;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.78),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 4),
            child: Text('Photo library', style: AppText.h1),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
            child: Text('Studio shots, loaded live and cached on your device', style: AppText.caption),
          ),
          Flexible(
            child: GridView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 30),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10),
              itemCount: photos.length,
              itemBuilder: (context, i) => Entry(
                index: i,
                step: 35,
                child: Pressable(
                  onTap: () => Navigator.pop(context, photos[i]),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: NetImage(
                      url: photos[i],
                      width: 130,
                      fallback: ColoredBox(color: AppColors.surfaceHigh),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
