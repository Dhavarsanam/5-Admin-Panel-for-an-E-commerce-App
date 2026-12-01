import 'package:flutter/widgets.dart';

import 'models.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Mock role-based authentication. Replace [signIn] with a real identity
/// provider; permissions are resolved from [rolePermissions].
class AuthController extends ChangeNotifier {
  AdminUser? _user;
  AdminUser? get user => _user;
  bool get isAuthenticated => _user != null;

  Future<void> signIn({required String email, required String password, required UserRole role}) async {
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    final e = email.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) {
      throw const AuthException('Enter a valid work email address.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }
    _user = AdminUser(
      id: 'U-${e.hashCode.abs() % 90000 + 10000}',
      name: e == role.demoEmail ? role.demoName : _nameFromEmail(e),
      email: e,
      role: role,
      avatarUrl: e == role.demoEmail ? role.demoAvatar : null,
    );
    notifyListeners();
  }

  Future<void> signInWithBiometrics(UserRole role) async {
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    _user = AdminUser(id: 'U-48213', name: role.demoName, email: role.demoEmail, role: role, avatarUrl: role.demoAvatar);
    notifyListeners();
  }

  void signOut() {
    _user = null;
    notifyListeners();
  }

  bool can(Permission p) => _user != null && rolePermissions[_user!.role]!.contains(p);

  String _nameFromEmail(String email) {
    final local = email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ');
    return local
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }
}

class AuthScope extends InheritedNotifier<AuthController> {
  const AuthScope({super.key, required AuthController auth, required super.child}) : super(notifier: auth);

  static AuthController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AuthScope>()!.notifier!;

  static AuthController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AuthScope>()!.notifier!;
}
