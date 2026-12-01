import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

// ─────────────────────────────── Photos ───────────────────────────────

/// Face-cropped portrait from the Unsplash CDN (serves CORS headers, so it
/// also works in the web build).
String portraitUrl(String id) => 'https://images.unsplash.com/photo-$id?w=240&h=240&q=80&auto=format&fit=crop&crop=faces';

const womenPortraits = [
  '1494790108377-be9c29b29330', '1438761681033-6461ffad8d80', '1544005313-94ddf0286df2',
  '1534528741775-53994a69daeb', '1517841905240-472988babdf9', '1580489944761-15a19d654956',
  '1531123897727-8f129e1688ce', '1488426862026-3ee34a7d66df', '1573496359142-b8d87734a5a2',
  '1529626455594-4ff0802cfb7e',
];

const menPortraits = [
  '1507003211169-0a1dd7228f2d', '1500648767791-00dcc994a43e', '1506794778202-cad84cf45f1d',
  '1539571696357-5a69c17a67c6', '1472099645785-5658abf4ff4e', '1519085360753-af0119f7cbe7',
  '1527980965255-d3b416303d12', '1492562080023-ab3db95bfbce', '1560250097-0b93528c311a',
  '1463453091185-61582044d556',
];

// ─────────────────────────────── Roles & permissions ───────────────────────────────

enum UserRole { admin, vendor, support }

enum Permission {
  manageProducts,
  manageInventory,
  viewOrders,
  manageOrders,
  viewCustomers,
  manageInquiries,
  managePromotions,
  viewAnalytics,
  manageTeam,
}

const rolePermissions = <UserRole, Set<Permission>>{
  UserRole.admin: {...Permission.values},
  UserRole.vendor: {
    Permission.manageProducts,
    Permission.manageInventory,
    Permission.viewOrders,
    Permission.manageOrders,
    Permission.viewAnalytics,
  },
  UserRole.support: {
    Permission.viewOrders,
    Permission.viewCustomers,
    Permission.manageInquiries,
  },
};

extension UserRoleX on UserRole {
  String get label => switch (this) {
        UserRole.admin => 'Administrator',
        UserRole.vendor => 'Vendor',
        UserRole.support => 'Support',
      };
  String get blurb => switch (this) {
        UserRole.admin => 'Full control of the marketplace',
        UserRole.vendor => 'Catalog, stock & fulfilment',
        UserRole.support => 'Customers, inquiries & orders',
      };
  IconData get icon => switch (this) {
        UserRole.admin => Icons.shield_moon_rounded,
        UserRole.vendor => Icons.storefront_rounded,
        UserRole.support => Icons.support_agent_rounded,
      };
  List<Color> get colors => switch (this) {
        UserRole.admin => const [Color(0xFF7C5CFF), Color(0xFF00D4FF)],
        UserRole.vendor => const [Color(0xFFFF5CAA), Color(0xFFFFB547)],
        UserRole.support => const [Color(0xFF00C9A7), Color(0xFF4DA3FF)],
      };
  String get demoEmail => switch (this) {
        UserRole.admin => 'alex@lumora.io',
        UserRole.vendor => 'maya@auroragoods.co',
        UserRole.support => 'sam@lumora.io',
      };
  String get demoAvatar => switch (this) {
        UserRole.admin => portraitUrl(menPortraits[1]),
        UserRole.vendor => portraitUrl(womenPortraits[4]),
        UserRole.support => portraitUrl(menPortraits[3]),
      };
  String get demoName => switch (this) {
        UserRole.admin => 'Alex Morgan',
        UserRole.vendor => 'Maya Chen',
        UserRole.support => 'Sam Rivera',
      };
}

extension PermissionX on Permission {
  String get label => switch (this) {
        Permission.manageProducts => 'Manage products',
        Permission.manageInventory => 'Manage inventory',
        Permission.viewOrders => 'View orders',
        Permission.manageOrders => 'Process orders',
        Permission.viewCustomers => 'View customers',
        Permission.manageInquiries => 'Handle inquiries',
        Permission.managePromotions => 'Manage promotions',
        Permission.viewAnalytics => 'Sales analytics',
        Permission.manageTeam => 'Team & roles',
      };
}

class AdminUser {
  const AdminUser({required this.name, required this.email, required this.role, required this.id, this.avatarUrl});
  final String id;
  final String? avatarUrl;
  final String name;
  final String email;
  final UserRole role;
}

// ─────────────────────────────── Catalog ───────────────────────────────

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    required this.sold,
    required this.rating,
    required this.icon,
    required this.colors,
    required this.sku,
    required this.description,
    this.comparePrice,
    this.lowStockThreshold = 15,
    this.active = true,
    this.vendor = 'Lumora Originals',
    this.imageUrl,
    this.imageBytes,
  });

  final String id;
  final String name;
  final String category;

  /// Remote product photo (cached on device after first load).
  final String? imageUrl;

  /// Photo picked from the gallery or camera; takes priority over [imageUrl].
  final Uint8List? imageBytes;
  final double price;
  final double? comparePrice;
  final int stock;
  final int lowStockThreshold;
  final int sold;
  final double rating;
  final IconData icon;
  final List<Color> colors;
  final String sku;
  final String description;
  final bool active;
  final String vendor;

  StockLevel get stockLevel {
    if (stock <= 0) return StockLevel.out;
    if (stock <= lowStockThreshold) return StockLevel.low;
    return StockLevel.healthy;
  }

  double get revenue => sold * price;
  double? get discountPercent =>
      comparePrice != null && comparePrice! > price ? (1 - price / comparePrice!) * 100 : null;

  Product copyWith({
    String? name,
    String? category,
    double? price,
    double? comparePrice,
    bool clearCompare = false,
    int? stock,
    int? lowStockThreshold,
    int? sold,
    double? rating,
    IconData? icon,
    List<Color>? colors,
    String? sku,
    String? description,
    bool? active,
    String? imageUrl,
    Uint8List? imageBytes,
    bool clearImage = false,
  }) =>
      Product(
        id: id,
        name: name ?? this.name,
        category: category ?? this.category,
        price: price ?? this.price,
        comparePrice: clearCompare ? null : comparePrice ?? this.comparePrice,
        stock: stock ?? this.stock,
        lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
        sold: sold ?? this.sold,
        rating: rating ?? this.rating,
        icon: icon ?? this.icon,
        colors: colors ?? this.colors,
        sku: sku ?? this.sku,
        description: description ?? this.description,
        active: active ?? this.active,
        vendor: vendor,
        imageUrl: clearImage ? null : imageUrl ?? this.imageUrl,
        imageBytes: clearImage ? null : imageBytes ?? this.imageBytes,
      );
}

enum StockLevel { healthy, low, out }

extension StockLevelX on StockLevel {
  String get label => switch (this) {
        StockLevel.healthy => 'In stock',
        StockLevel.low => 'Low stock',
        StockLevel.out => 'Out of stock',
      };
  Color get color => switch (this) {
        StockLevel.healthy => AppColors.success,
        StockLevel.low => AppColors.warning,
        StockLevel.out => AppColors.danger,
      };
}

// ─────────────────────────────── Orders ───────────────────────────────

enum OrderStatus { pending, processing, shipped, delivered, cancelled, refunded }

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
        OrderStatus.pending => 'Pending',
        OrderStatus.processing => 'Processing',
        OrderStatus.shipped => 'Shipped',
        OrderStatus.delivered => 'Delivered',
        OrderStatus.cancelled => 'Cancelled',
        OrderStatus.refunded => 'Refunded',
      };
  Color get color => switch (this) {
        OrderStatus.pending => AppColors.warning,
        OrderStatus.processing => AppColors.info,
        OrderStatus.shipped => AppColors.primary,
        OrderStatus.delivered => AppColors.success,
        OrderStatus.cancelled => AppColors.danger,
        OrderStatus.refunded => AppColors.textSecondary,
      };
  IconData get icon => switch (this) {
        OrderStatus.pending => Icons.hourglass_top_rounded,
        OrderStatus.processing => Icons.inventory_2_rounded,
        OrderStatus.shipped => Icons.local_shipping_rounded,
        OrderStatus.delivered => Icons.verified_rounded,
        OrderStatus.cancelled => Icons.cancel_rounded,
        OrderStatus.refunded => Icons.currency_exchange_rounded,
      };

  /// The next step in the fulfilment pipeline, if any.
  OrderStatus? get next => switch (this) {
        OrderStatus.pending => OrderStatus.processing,
        OrderStatus.processing => OrderStatus.shipped,
        OrderStatus.shipped => OrderStatus.delivered,
        _ => null,
      };

  int get pipelineIndex => switch (this) {
        OrderStatus.pending => 0,
        OrderStatus.processing => 1,
        OrderStatus.shipped => 2,
        OrderStatus.delivered => 3,
        _ => -1,
      };
}

class OrderItem {
  const OrderItem({required this.product, required this.qty});
  final Product product;
  final int qty;
  double get total => product.price * qty;
}

class Order {
  const Order({
    required this.id,
    required this.customer,
    required this.items,
    required this.status,
    required this.createdAt,
    required this.paymentMethod,
    required this.address,
    this.shipping = 0,
  });

  final String id;
  final Customer customer;
  final List<OrderItem> items;
  final OrderStatus status;
  final DateTime createdAt;
  final String paymentMethod;
  final String address;
  final double shipping;

  double get subtotal => items.fold(0, (s, i) => s + i.total);
  double get tax => subtotal * 0.08;
  double get total => subtotal + tax + shipping;
  int get itemCount => items.fold(0, (s, i) => s + i.qty);

  Order copyWith({OrderStatus? status}) => Order(
        id: id,
        customer: customer,
        items: items,
        status: status ?? this.status,
        createdAt: createdAt,
        paymentMethod: paymentMethod,
        address: address,
        shipping: shipping,
      );
}

// ─────────────────────────────── Customers ───────────────────────────────

enum CustomerTier { bronze, silver, gold, platinum }

extension CustomerTierX on CustomerTier {
  String get label => switch (this) {
        CustomerTier.bronze => 'Bronze',
        CustomerTier.silver => 'Silver',
        CustomerTier.gold => 'Gold',
        CustomerTier.platinum => 'Platinum',
      };
  List<Color> get colors => switch (this) {
        CustomerTier.bronze => const [Color(0xFFB87333), Color(0xFFE0A370)],
        CustomerTier.silver => const [Color(0xFF8E9EAB), Color(0xFFEEF2F3)],
        CustomerTier.gold => const [Color(0xFFF7B733), Color(0xFFFFE29F)],
        CustomerTier.platinum => const [Color(0xFF7C5CFF), Color(0xFF00D4FF)],
      };
}

class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.city,
    required this.orders,
    required this.totalSpent,
    required this.joined,
    required this.colors,
    this.active = true,
    this.avatarUrl,
  });

  final String id;
  final String? avatarUrl;
  final String name;
  final String email;
  final String phone;
  final String city;
  final int orders;
  final double totalSpent;
  final DateTime joined;
  final List<Color> colors;
  final bool active;

  CustomerTier get tier {
    if (totalSpent > 6000) return CustomerTier.platinum;
    if (totalSpent > 3000) return CustomerTier.gold;
    if (totalSpent > 1200) return CustomerTier.silver;
    return CustomerTier.bronze;
  }
}

// ─────────────────────────────── Inquiries ───────────────────────────────

enum InquiryStatus { open, inProgress, resolved }

enum Priority { low, medium, high }

extension InquiryStatusX on InquiryStatus {
  String get label => switch (this) {
        InquiryStatus.open => 'Open',
        InquiryStatus.inProgress => 'In progress',
        InquiryStatus.resolved => 'Resolved',
      };
  Color get color => switch (this) {
        InquiryStatus.open => AppColors.warning,
        InquiryStatus.inProgress => AppColors.info,
        InquiryStatus.resolved => AppColors.success,
      };
}

extension PriorityX on Priority {
  String get label => switch (this) {
        Priority.low => 'Low',
        Priority.medium => 'Medium',
        Priority.high => 'High',
      };
  Color get color => switch (this) {
        Priority.low => AppColors.textSecondary,
        Priority.medium => AppColors.info,
        Priority.high => AppColors.danger,
      };
}

class Message {
  const Message({required this.text, required this.fromAgent, required this.at});
  final String text;
  final bool fromAgent;
  final DateTime at;
}

class Inquiry {
  const Inquiry({
    required this.id,
    required this.customer,
    required this.subject,
    required this.messages,
    required this.status,
    required this.priority,
    this.orderId,
  });

  final String id;
  final Customer customer;
  final String subject;
  final List<Message> messages;
  final InquiryStatus status;
  final Priority priority;
  final String? orderId;

  DateTime get updatedAt => messages.last.at;

  Inquiry copyWith({List<Message>? messages, InquiryStatus? status}) => Inquiry(
        id: id,
        customer: customer,
        subject: subject,
        messages: messages ?? this.messages,
        status: status ?? this.status,
        priority: priority,
        orderId: orderId,
      );
}

// ─────────────────────────────── Promotions ───────────────────────────────

enum PromoType { percent, fixed, freeShipping }

extension PromoTypeX on PromoType {
  String get label => switch (this) {
        PromoType.percent => 'Percentage',
        PromoType.fixed => 'Fixed amount',
        PromoType.freeShipping => 'Free shipping',
      };
  IconData get icon => switch (this) {
        PromoType.percent => Icons.percent_rounded,
        PromoType.fixed => Icons.attach_money_rounded,
        PromoType.freeShipping => Icons.local_shipping_rounded,
      };
}

class Promotion {
  const Promotion({
    required this.id,
    required this.title,
    required this.code,
    required this.type,
    required this.value,
    required this.start,
    required this.end,
    required this.used,
    required this.limit,
    required this.colors,
    this.active = true,
  });

  final String id;
  final String title;
  final String code;
  final PromoType type;
  final double value;
  final DateTime start;
  final DateTime end;
  final int used;
  final int limit;
  final List<Color> colors;
  final bool active;

  String get headline => switch (type) {
        PromoType.percent => '${value.round()}%',
        PromoType.fixed => '\$${value.round()}',
        PromoType.freeShipping => 'FREE',
      };
  String get subline => switch (type) {
        PromoType.percent || PromoType.fixed => 'OFF',
        PromoType.freeShipping => 'SHIPPING',
      };
  bool get expired => DateTime.now().isAfter(end);
  double get usage => limit == 0 ? 0 : (used / limit).clamp(0, 1).toDouble();

  Promotion copyWith({bool? active}) => Promotion(
        id: id,
        title: title,
        code: code,
        type: type,
        value: value,
        start: start,
        end: end,
        used: used,
        limit: limit,
        colors: colors,
        active: active ?? this.active,
      );
}

// ─────────────────────────────── Analytics / activity ───────────────────────────────

class SalesPoint {
  const SalesPoint({required this.day, required this.revenue, required this.orders, required this.visitors});
  final DateTime day;
  final double revenue;
  final int orders;
  final int visitors;
}

class ActivityEvent {
  ActivityEvent({required this.icon, required this.color, required this.title, required this.subtitle, DateTime? at})
      : at = at ?? DateTime.now(),
        id = '${DateTime.now().microsecondsSinceEpoch}-${title.hashCode}';
  final String id;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final DateTime at;
}

class TeamMember {
  const TeamMember({required this.name, required this.email, required this.role, required this.online, this.avatarUrl});
  final String? avatarUrl;
  final String name;
  final String email;
  final UserRole role;
  final bool online;
}
