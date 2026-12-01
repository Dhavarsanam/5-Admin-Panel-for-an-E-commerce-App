import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme/app_theme.dart';
import 'data/admin_store.dart';
import 'data/auth_controller.dart';
import 'features/auth/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  ThemeController.applySystemBars();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const LumoraAdminApp());
}

class LumoraAdminApp extends StatefulWidget {
  const LumoraAdminApp({super.key});

  @override
  State<LumoraAdminApp> createState() => _LumoraAdminAppState();
}

class _LumoraAdminAppState extends State<LumoraAdminApp> {
  final _auth = AuthController();
  final _store = AdminStore();
  final _theme = ThemeController();

  @override
  void initState() {
    super.initState();
    _theme.addListener(_onThemeChanged);
  }

  /// Widgets read colors from the active palette, so after a switch every
  /// element (including const ones and open routes) is rebuilt once.
  void _onThemeChanged() {
    setState(() {});
    void rebuild(Element e) {
      e.markNeedsBuild();
      // Painters that only repaint on animation ticks must redraw in the new colors.
      if (e is RenderObjectElement) e.renderObject.markNeedsPaint();
      e.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  void dispose() {
    _theme.removeListener(_onThemeChanged);
    _theme.dispose();
    _auth.dispose();
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      controller: _theme,
      child: AuthScope(
        auth: _auth,
        child: StoreScope(
          store: _store,
          child: MaterialApp(
            title: 'Lumora Admin',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.current,
            themeAnimationDuration: Duration.zero,
            home: const SplashScreen(),
          ),
        ),
      ),
    );
  }
}
