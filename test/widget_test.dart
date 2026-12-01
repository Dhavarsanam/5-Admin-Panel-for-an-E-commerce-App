import 'package:flutter_test/flutter_test.dart';

import 'package:project5/data/admin_store.dart';
import 'package:project5/data/auth_controller.dart';
import 'package:project5/data/models.dart';

void main() {
  test('role permissions gate sections', () async {
    final auth = AuthController();
    await auth.signIn(email: 'sam@lumora.io', password: 'support123', role: UserRole.support);
    expect(auth.can(Permission.viewCustomers), isTrue);
    expect(auth.can(Permission.manageProducts), isFalse);
  });

  test('store advances order status', () {
    final store = AdminStore();
    final order = store.orders.firstWhere((o) => o.status.next != null);
    store.updateOrderStatus(order.id, order.status.next!);
    expect(store.orderById(order.id)!.status, order.status.next);
    store.dispose();
  });
}
