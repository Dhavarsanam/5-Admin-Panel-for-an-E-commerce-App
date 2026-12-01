import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/format.dart';
import 'models.dart';

/// In-memory store backing the whole admin panel (frontend only).
/// Swap the bodies of these methods for API calls when a backend exists.
class AdminStore extends ChangeNotifier {
  AdminStore() {
    _seed();
  }

  final _rng = Random(11);
  Timer? _live;
  int _orderSeq = 10480;

  late List<Product> _products;
  late List<Customer> _customers;
  late List<Order> _orders;
  late List<Inquiry> _inquiries;
  late List<Promotion> _promotions;
  late List<SalesPoint> sales; // 90 days, oldest first
  late List<List<double>> heatmap; // 7 x 24
  final List<ActivityEvent> _activity = [];
  int unreadNotifications = 4;
  int liveVisitors = 1284;

  List<Product> get products => List.unmodifiable(_products);
  List<Customer> get customers => List.unmodifiable(_customers);
  List<Order> get orders => List.unmodifiable(_orders);
  List<Inquiry> get inquiries => List.unmodifiable(_inquiries);
  List<Promotion> get promotions => List.unmodifiable(_promotions);
  List<ActivityEvent> get activity => List.unmodifiable(_activity);

  static const categories = ['Electronics', 'Fashion', 'Home', 'Beauty', 'Sports', 'Accessories'];

  static final team = [
    TeamMember(name: 'Alex Morgan', email: 'alex@lumora.io', role: UserRole.admin, online: true, avatarUrl: UserRole.admin.demoAvatar),
    TeamMember(name: 'Maya Chen', email: 'maya@auroragoods.co', role: UserRole.vendor, online: true, avatarUrl: UserRole.vendor.demoAvatar),
    TeamMember(name: 'Sam Rivera', email: 'sam@lumora.io', role: UserRole.support, online: false, avatarUrl: UserRole.support.demoAvatar),
    TeamMember(name: 'Priya Natarajan', email: 'priya@lumora.io', role: UserRole.admin, online: false, avatarUrl: portraitUrl(womenPortraits[9])),
    TeamMember(name: 'Leo Okafor', email: 'leo@northwind.store', role: UserRole.vendor, online: true, avatarUrl: portraitUrl(menPortraits[9])),
    TeamMember(name: 'Hana Sato', email: 'hana@lumora.io', role: UserRole.support, online: true, avatarUrl: portraitUrl(womenPortraits[3])),
  ];

  /// Builds a sized, compressed Unsplash CDN URL for a photo id.
  static String unsplash(String id, {int width = 800}) =>
      'https://images.unsplash.com/photo-$id?w=$width&q=80&auto=format&fit=crop';

  /// Curated photos offered as a stock library in the product editor.
  static final stockLibrary = [
    for (final id in const [
      '1523275335684-37898b6baf30', '1526170375885-4d8ecf77b99f', '1572635196237-14b3f281503f',
      '1583394838336-acd977736f90', '1585386959984-a4155224a1ad', '1503602642458-232111445657',
      '1549298916-b41d501d3772', '1560769629-975ec94e6a86', '1610945265064-0e34e5519bbf',
      '1522312346375-d1a52e2b99b3', '1567538096630-e0c55bd6374c', '1505740420928-5e560c06d30e',
    ])
      unsplash(id),
  ];

  // ─────────────── Derived metrics ───────────────

  Product? productById(String id) {
    for (final p in _products) {
      if (p.id == id) return p;
    }
    return null;
  }

  Order? orderById(String id) {
    for (final o in _orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  Inquiry? inquiryById(String id) {
    for (final i in _inquiries) {
      if (i.id == id) return i;
    }
    return null;
  }

  double revenueFor(int days) => sales.skip(sales.length - days).fold(0.0, (s, p) => s + p.revenue);
  int ordersFor(int days) => sales.skip(sales.length - days).fold(0, (s, p) => s + p.orders);
  int visitorsFor(int days) => sales.skip(sales.length - days).fold(0, (s, p) => s + p.visitors);

  /// Growth of the last [days] versus the [days] before that, in percent.
  double revenueGrowth(int days) {
    final cur = revenueFor(days);
    final prev = sales.skip(sales.length - days * 2).take(days).fold(0.0, (s, p) => s + p.revenue);
    return prev == 0 ? 0 : (cur - prev) / prev * 100;
  }

  int get ordersToday => _orders.where((o) => DateTime.now().difference(o.createdAt).inHours < 24).length;
  int get pendingOrders => _orders.where((o) => o.status == OrderStatus.pending).length;
  int get openInquiries => _inquiries.where((i) => i.status != InquiryStatus.resolved).length;
  List<Product> get lowStock => _products.where((p) => p.stockLevel != StockLevel.healthy).toList();
  double get averageOrderValue => ordersFor(30) == 0 ? 0 : revenueFor(30) / ordersFor(30);
  double get conversionRate => visitorsFor(30) == 0 ? 0 : ordersFor(30) / visitorsFor(30) * 100;

  List<Product> get topProducts => [..._products]..sort((a, b) => b.revenue.compareTo(a.revenue));

  Map<String, double> get revenueByCategory {
    final map = <String, double>{};
    for (final p in _products) {
      map[p.category] = (map[p.category] ?? 0) + p.revenue;
    }
    return map;
  }

  Map<OrderStatus, int> get orderStatusCounts {
    final map = {for (final s in OrderStatus.values) s: 0};
    for (final o in _orders) {
      map[o.status] = map[o.status]! + 1;
    }
    return map;
  }

  List<Order> ordersOf(Customer c) => _orders.where((o) => o.customer.id == c.id).toList();
  List<Inquiry> inquiriesOf(Customer c) => _inquiries.where((i) => i.customer.id == c.id).toList();

  // ─────────────── Mutations ───────────────

  String nextProductId() => 'P${1000 + _products.length + _rng.nextInt(900)}';

  void addProduct(Product p) {
    _products.insert(0, p);
    _log(Icons.add_box_rounded, AppColors.success, 'Product added', p.name);
  }

  void updateProduct(Product p) {
    final i = _products.indexWhere((e) => e.id == p.id);
    if (i < 0) return;
    _products[i] = p;
    _log(Icons.edit_rounded, AppColors.info, 'Product updated', p.name);
  }

  /// Returns the removed index so the caller can offer an undo.
  int deleteProduct(String id) {
    final i = _products.indexWhere((e) => e.id == id);
    if (i < 0) return -1;
    final p = _products.removeAt(i);
    _log(Icons.delete_rounded, AppColors.danger, 'Product removed', p.name);
    return i;
  }

  void restoreProduct(Product p, int index) {
    _products.insert(index.clamp(0, _products.length), p);
    _log(Icons.restore_rounded, AppColors.info, 'Product restored', p.name);
  }

  void setStock(String id, int stock, {bool log = true}) {
    final i = _products.indexWhere((e) => e.id == id);
    if (i < 0) return;
    final before = _products[i].stock;
    _products[i] = _products[i].copyWith(stock: max(0, stock));
    if (log && stock > before) {
      _log(Icons.inventory_rounded, AppColors.secondary, 'Restocked +${stock - before}', _products[i].name);
    } else {
      notifyListeners();
    }
  }

  void updateOrderStatus(String id, OrderStatus status) {
    final i = _orders.indexWhere((e) => e.id == id);
    if (i < 0) return;
    _orders[i] = _orders[i].copyWith(status: status);
    _log(status.icon, status.color, 'Order ${status.label.toLowerCase()}', '$id · ${_orders[i].customer.name}');
  }

  void togglePromotion(String id) {
    final i = _promotions.indexWhere((e) => e.id == id);
    if (i < 0) return;
    _promotions[i] = _promotions[i].copyWith(active: !_promotions[i].active);
    _log(Icons.local_offer_rounded, AppColors.accent,
        _promotions[i].active ? 'Promotion activated' : 'Promotion paused', _promotions[i].code);
  }

  void addPromotion(Promotion p) {
    _promotions.insert(0, p);
    _log(Icons.celebration_rounded, AppColors.accent, 'Promotion launched', '${p.code} · ${p.title}');
  }

  void deletePromotion(String id) {
    _promotions.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  void replyInquiry(String id, String text) {
    final i = _inquiries.indexWhere((e) => e.id == id);
    if (i < 0) return;
    final inq = _inquiries[i];
    _inquiries[i] = inq.copyWith(
      messages: [...inq.messages, Message(text: text, fromAgent: true, at: DateTime.now())],
      status: inq.status == InquiryStatus.open ? InquiryStatus.inProgress : inq.status,
    );
    notifyListeners();
  }

  void setInquiryStatus(String id, InquiryStatus status) {
    final i = _inquiries.indexWhere((e) => e.id == id);
    if (i < 0) return;
    _inquiries[i] = _inquiries[i].copyWith(status: status);
    if (status == InquiryStatus.resolved) {
      _log(Icons.task_alt_rounded, AppColors.success, 'Inquiry resolved', _inquiries[i].subject);
    } else {
      notifyListeners();
    }
  }

  void markNotificationsRead() {
    unreadNotifications = 0;
    notifyListeners();
  }

  void _log(IconData icon, Color color, String title, String subtitle) {
    _activity.insert(0, ActivityEvent(icon: icon, color: color, title: title, subtitle: subtitle));
    if (_activity.length > 30) _activity.removeLast();
    notifyListeners();
  }

  // ─────────────── Real-time simulation ───────────────

  void startLive() {
    _live ??= Timer.periodic(const Duration(seconds: 9), (_) => _tick());
  }

  void stopLive() {
    _live?.cancel();
    _live = null;
  }

  void _tick() {
    liveVisitors = max(900, liveVisitors + _rng.nextInt(120) - 55);
    final roll = _rng.nextDouble();
    if (roll < 0.55) {
      final order = _randomOrder(DateTime.now(), forceStatus: OrderStatus.pending);
      _orders.insert(0, order);
      final last = sales.last;
      sales[sales.length - 1] = SalesPoint(
        day: last.day,
        revenue: last.revenue + order.total,
        orders: last.orders + 1,
        visitors: last.visitors + _rng.nextInt(20),
      );
      unreadNotifications++;
      _log(Icons.shopping_bag_rounded, AppColors.success, 'New order ${money(order.total)}',
          '${order.id} · ${order.customer.name}');
    } else if (roll < 0.75) {
      final c = _customers[_rng.nextInt(_customers.length)];
      _log(Icons.star_rounded, AppColors.warning, 'New 5★ review', '${c.name} reviewed ${_products[_rng.nextInt(_products.length)].name}');
    } else {
      _log(Icons.person_add_alt_1_rounded, AppColors.secondary, 'New customer signup',
          '${_firstNames[_rng.nextInt(_firstNames.length)]} from ${_cities[_rng.nextInt(_cities.length)]}');
    }
  }

  @override
  void dispose() {
    stopLive();
    super.dispose();
  }

  // ─────────────── Seed data ───────────────

  static const _firstNames = ['Olivia', 'Liam', 'Emma', 'Noah', 'Ava', 'Ethan', 'Sophia', 'Lucas', 'Mia', 'Arjun', 'Zara', 'Kenji'];
  static const _cities = ['New York', 'London', 'Berlin', 'Tokyo', 'Toronto', 'Sydney', 'Dubai', 'Mumbai', 'Paris', 'Singapore', 'Austin', 'Seoul'];

  Order _randomOrder(DateTime at, {OrderStatus? forceStatus}) {
    final c = _customers[_rng.nextInt(_customers.length)];
    final n = 1 + _rng.nextInt(3);
    final picked = <Product>{};
    while (picked.length < n) {
      picked.add(_products[_rng.nextInt(_products.length)]);
    }
    final statusRoll = _rng.nextDouble();
    final status = forceStatus ??
        (statusRoll < .16
            ? OrderStatus.pending
            : statusRoll < .34
                ? OrderStatus.processing
                : statusRoll < .52
                    ? OrderStatus.shipped
                    : statusRoll < .9
                        ? OrderStatus.delivered
                        : statusRoll < .96
                            ? OrderStatus.cancelled
                            : OrderStatus.refunded);
    return Order(
      id: '#LM-${_orderSeq++}',
      customer: c,
      items: [for (final p in picked) OrderItem(product: p, qty: 1 + _rng.nextInt(2))],
      status: status,
      createdAt: at,
      paymentMethod: const ['Visa •• 4242', 'Mastercard •• 8810', 'Apple Pay', 'PayPal', 'Amex •• 1005'][_rng.nextInt(5)],
      address: '${100 + _rng.nextInt(800)} ${const ['Maple Ave', 'Harbor St', 'Sunset Blvd', 'King Rd', 'Elm Way'][_rng.nextInt(5)]}, ${c.city}',
      shipping: _rng.nextBool() ? 0 : 9.99,
    );
  }

  void _seed() {
    const raw = <(String, String, double, IconData, String)>[
      ('Aurora Pro Headphones', 'Electronics', 349, Icons.headphones_rounded, '1505740420928-5e560c06d30e'),
      ('Nebula Smartwatch S2', 'Electronics', 429, Icons.watch_rounded, '1546868871-7041f2a55e12'),
      ('Quantum Phone X', 'Electronics', 1099, Icons.phone_iphone_rounded, '1511707171634-5f897ff02aa9'),
      ('Lumen Book Air 14"', 'Electronics', 1499, Icons.laptop_mac_rounded, '1496181133206-80ce9b88a853'),
      ('Prism DSLR Camera', 'Electronics', 899, Icons.camera_alt_rounded, '1564466809058-bf4114d55352'),
      ('Echo Boom Speaker', 'Electronics', 189, Icons.speaker_rounded, '1608043152269-423dbba4e7e1'),
      ('Vortex Game Console', 'Electronics', 499, Icons.sports_esports_rounded, '1606144042614-b2417e99c4e3'),
      ('Indigo Denim Overshirt', 'Fashion', 129, Icons.checkroom_rounded, '1596755094514-f87e34085b2c'),
      ('Cloudweave Hoodie', 'Fashion', 98, Icons.dry_cleaning_rounded, '1556821840-3a63f95609a7'),
      ('Nomad Everyday Backpack', 'Accessories', 219, Icons.backpack_rounded, '1553062407-98eeb64c6a62'),
      ('Solstice Drop Earrings', 'Accessories', 1290, Icons.diamond_rounded, '1535632066927-ab7c9ab60908'),
      ('Halo Leather Handbag', 'Accessories', 349, Icons.shopping_bag_rounded, '1590874103328-eac38a683ce7'),
      ('Contour Accent Chair', 'Home', 640, Icons.chair_rounded, '1592078615290-033ee584e267'),
      ('Barista One Espresso', 'Home', 520, Icons.coffee_maker_rounded, '1495474472287-4d71bcdd2085'),
      ('Ember Desk Lamp', 'Home', 119, Icons.light_rounded, '1507473885765-e6ed057f782c'),
      ('Dreamcloud Pillow Set', 'Home', 89, Icons.bed_rounded, '1584100936595-c0654b55a2e2'),
      ('Glow Ritual Cleanser', 'Beauty', 64, Icons.spa_rounded, '1620916566398-39f1143ab7be'),
      ('Velvet Palette Kit', 'Beauty', 58, Icons.face_retouching_natural_rounded, '1512496015851-a90fb38ba796'),
      ('Hydra Mist Toner', 'Beauty', 36, Icons.water_drop_rounded, '1556228578-8c89e6adf883'),
      ('Botanic Bloom Perfume', 'Beauty', 142, Icons.local_florist_rounded, '1541643600914-78b084683601'),
      ('Apex Pro Basketball', 'Sports', 45, Icons.sports_basketball_rounded, '1546519638-68e109498ffc'),
      ('Titan Olympic Barbell', 'Sports', 289, Icons.fitness_center_rounded, '1517836357463-d25dfeac3438'),
      ('Velo Carbon Road Bike', 'Sports', 2390, Icons.pedal_bike_rounded, '1485965120184-e220f721d03e'),
      ('Stride Run Sneakers', 'Sports', 139, Icons.directions_run_rounded, '1542291026-7eec264c27ff'),
    ];

    _products = [
      for (var i = 0; i < raw.length; i++)
        Product(
          id: 'P${1000 + i}',
          name: raw[i].$1,
          category: raw[i].$2,
          price: raw[i].$3,
          comparePrice: i % 4 == 0 ? (raw[i].$3 * 1.25).roundToDouble() : null,
          stock: i % 7 == 3 ? 0 : (i % 5 == 1 ? 6 + _rng.nextInt(8) : 30 + _rng.nextInt(220)),
          sold: 40 + _rng.nextInt(900),
          rating: 3.9 + _rng.nextInt(11) / 10,
          icon: raw[i].$4,
          colors: AppColors.palettes[i % AppColors.palettes.length],
          sku: 'LM-${raw[i].$2.substring(0, 3).toUpperCase()}-${(4100 + i * 37)}',
          description:
              'Crafted with premium materials and obsessive attention to detail, the ${raw[i].$1} blends timeless design with modern performance. Ships in sustainable packaging with a 2-year warranty.',
          vendor: i.isEven ? 'Lumora Originals' : 'Aurora Goods Co.',
          imageUrl: unsplash(raw[i].$5),
        ),
    ];

    const names = [
      'Olivia Bennett', 'Liam Carter', 'Emma Rodriguez', 'Noah Kim', 'Ava Thompson', 'Ethan Patel',
      'Sophia Müller', 'Lucas Silva', 'Mia Johansson', 'Arjun Mehta', 'Zara Ali', 'Kenji Watanabe',
      'Chloe Dubois', 'Mateo García', 'Isla Murphy', 'Omar Haddad', 'Nora Lindqvist', 'Daniel Brooks',
      'Aisha Bello', 'Ryan Walsh',
    ];
    final now = DateTime.now();
    _customers = [
      for (var i = 0; i < names.length; i++)
        Customer(
          id: 'C${200 + i}',
          name: names[i],
          email: '${names[i].split(' ').first.toLowerCase()}.${names[i].split(' ').last.toLowerCase()}@mail.com',
          phone: '+1 (555) ${100 + _rng.nextInt(800)}-${1000 + _rng.nextInt(8999)}',
          city: _cities[i % _cities.length],
          orders: 2 + _rng.nextInt(40),
          totalSpent: 300 + _rng.nextInt(9000).toDouble() + _rng.nextDouble(),
          joined: now.subtract(Duration(days: 30 + _rng.nextInt(900))),
          colors: AppColors.palettes[(i * 3) % AppColors.palettes.length],
          active: i % 9 != 4,
          // Names alternate female / male, so pick the matching portrait set.
          avatarUrl: portraitUrl(i.isEven ? womenPortraits[i ~/ 2 % womenPortraits.length] : menPortraits[i ~/ 2 % menPortraits.length]),
        ),
    ]..sort((a, b) => b.totalSpent.compareTo(a.totalSpent));

    _orders = [
      for (var i = 0; i < 46; i++)
        _randomOrder(now.subtract(Duration(minutes: 7 + i * 95 + _rng.nextInt(80)))),
    ];

    sales = List.generate(90, (i) {
      final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: 89 - i));
      final trend = 7800 + i * 52.0;
      final weekly = sin(i / 7 * 2 * pi) * 1400;
      final weekend = day.weekday >= 6 ? 2200 : 0;
      final noise = _rng.nextDouble() * 1800 - 600;
      final revenue = trend + weekly + weekend + noise;
      final orders = (revenue / (118 + _rng.nextInt(30))).round();
      return SalesPoint(day: day, revenue: revenue, orders: orders, visitors: orders * (28 + _rng.nextInt(12)));
    });

    heatmap = List.generate(7, (d) {
      return List.generate(24, (h) {
        final daytime = exp(-pow((h - 20) / 4.2, 2)) * 0.8 + exp(-pow((h - 12.5) / 2.6, 2)) * 0.55;
        final weekend = d >= 5 ? 0.18 : 0;
        return (daytime + weekend + _rng.nextDouble() * 0.15).clamp(0.03, 1.0).toDouble();
      });
    });

    final subjects = [
      ('Where is my package?', Priority.high, 'Hi! My order hasn\'t moved in 4 days. Tracking says "label created". Can you check?'),
      ('Wrong size delivered', Priority.medium, 'I ordered a size M hoodie but received an XL. How do I exchange it?'),
      ('Discount code not working', Priority.medium, 'The code GLOW25 says invalid at checkout even though it\'s in your newsletter.'),
      ('Refund status', Priority.high, 'I returned the speaker 10 days ago. When will the refund hit my card?'),
      ('Bulk order pricing', Priority.low, 'We\'d like 40 units of the Nomad backpack for our team. Do you offer volume pricing?'),
      ('Product warranty question', Priority.low, 'Does the 2-year warranty cover accidental damage on the smartwatch?'),
      ('Damaged item', Priority.high, 'The lamp arrived with a cracked base. Attaching photos — need a replacement please.'),
      ('Change shipping address', Priority.medium, 'I just moved — can you update the address on my latest order before it ships?'),
    ];
    _inquiries = [
      for (var i = 0; i < subjects.length; i++)
        Inquiry(
          id: 'T${3300 + i}',
          customer: _customers[(i * 5) % _customers.length],
          subject: subjects[i].$1,
          priority: subjects[i].$2,
          status: i < 3 ? InquiryStatus.open : (i < 6 ? InquiryStatus.inProgress : InquiryStatus.resolved),
          orderId: i.isEven ? _orders[i * 2].id : null,
          messages: [
            Message(text: subjects[i].$3, fromAgent: false, at: now.subtract(Duration(hours: 2 + i * 7))),
            if (i >= 3)
              Message(
                text: 'Thanks for reaching out! I\'m looking into this for you right now and will update you shortly.',
                fromAgent: true,
                at: now.subtract(Duration(hours: 1 + i * 6)),
              ),
          ],
        ),
    ];

    _promotions = [
      Promotion(id: 'PR1', title: 'Black Friday Mega Sale', code: 'BLACKFRI40', type: PromoType.percent, value: 40,
          start: now.subtract(const Duration(days: 2)), end: now.add(const Duration(days: 8)), used: 1843, limit: 3000, colors: AppColors.palettes[4]),
      Promotion(id: 'PR2', title: 'Glow Beauty Week', code: 'GLOW25', type: PromoType.percent, value: 25,
          start: now.subtract(const Duration(days: 5)), end: now.add(const Duration(days: 2)), used: 612, limit: 1000, colors: AppColors.palettes[1]),
      Promotion(id: 'PR3', title: 'Free Express Shipping', code: 'SHIPFREE', type: PromoType.freeShipping, value: 0,
          start: now.subtract(const Duration(days: 12)), end: now.add(const Duration(days: 18)), used: 2290, limit: 5000, colors: AppColors.palettes[2]),
      Promotion(id: 'PR4', title: 'New Customer Welcome', code: 'HELLO15', type: PromoType.fixed, value: 15,
          start: now.subtract(const Duration(days: 60)), end: now.add(const Duration(days: 60)), used: 418, limit: 2000, colors: AppColors.palettes[0]),
      Promotion(id: 'PR5', title: 'Summer Sports Clearance', code: 'SPORT30', type: PromoType.percent, value: 30,
          start: now.subtract(const Duration(days: 90)), end: now.subtract(const Duration(days: 30)), used: 950, limit: 950, colors: AppColors.palettes[5], active: false),
    ];

    _activity.addAll([
      ActivityEvent(icon: Icons.shopping_bag_rounded, color: AppColors.success, title: 'New order ${money(_orders[0].total)}',
          subtitle: '${_orders[0].id} · ${_orders[0].customer.name}', at: _orders[0].createdAt),
      ActivityEvent(icon: Icons.warning_amber_rounded, color: AppColors.warning, title: 'Low stock alert',
          subtitle: '${lowStock.first.name} · ${lowStock.first.stock} left', at: now.subtract(const Duration(minutes: 22))),
      ActivityEvent(icon: Icons.local_offer_rounded, color: AppColors.accent, title: 'Promotion trending',
          subtitle: 'BLACKFRI40 used 214× in the last hour', at: now.subtract(const Duration(minutes: 48))),
      ActivityEvent(icon: Icons.person_add_alt_1_rounded, color: AppColors.secondary, title: 'New customer signup',
          subtitle: 'Kenji from Tokyo', at: now.subtract(const Duration(hours: 1, minutes: 10))),
      ActivityEvent(icon: Icons.local_shipping_rounded, color: AppColors.primary, title: 'Order shipped',
          subtitle: '${_orders[3].id} · ${_orders[3].customer.name}', at: now.subtract(const Duration(hours: 2))),
    ]);
  }
}

class StoreScope extends InheritedNotifier<AdminStore> {
  const StoreScope({super.key, required AdminStore store, required super.child}) : super(notifier: store);

  /// Subscribes the caller to store changes.
  static AdminStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  /// Reads the store without subscribing (use in callbacks).
  static AdminStore read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
