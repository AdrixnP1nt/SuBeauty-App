import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/agenda/screens/agenda_screen.dart';
import '../../features/finanzas/screens/finanzas_screen.dart';
import '../../features/clientas/screens/clientas_screen.dart';
import '../widgets/main_scaffold.dart';

CustomTransitionPage<void> _page(Widget child) => CustomTransitionPage<void>(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      child: child,
      transitionsBuilder: (context, animation, secondary, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1)
              .animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
          child: child,
        ),
      ),
    );

final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = _AuthNotifier();

  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: notifier,
    redirect: (context, state) {
      final isAuth = Supabase.instance.client.auth.currentSession != null;
      final isLoginRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      if (!isAuth && !isLoginRoute) return '/login';
      if (isAuth && isLoginRoute) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', pageBuilder: (_, __) => _page(const LoginScreen())),
      GoRoute(path: '/register', pageBuilder: (_, __) => _page(const RegisterScreen())),
      ShellRoute(
        builder: (context, state, child) => MainScaffold(child: child),
        routes: [
          GoRoute(path: '/', pageBuilder: (_, __) => _page(const HomeScreen())),
          GoRoute(path: '/agenda', pageBuilder: (_, __) => _page(const AgendaScreen())),
          GoRoute(path: '/finanzas', pageBuilder: (_, __) => _page(const FinanzasScreen())),
          GoRoute(path: '/clientas', pageBuilder: (_, __) => _page(const ClientasScreen())),
        ],
      ),
    ],
  );

  ref.onDispose(() => notifier.dispose());
  return router;
});

/// Escucha cambios de sesión de Supabase y notifica al router para redirigir.
class _AuthNotifier extends ChangeNotifier {
  late final _sub = Supabase.instance.client.auth.onAuthStateChange.listen((_) {
    notifyListeners();
    Future.microtask(notifyListeners);
  });

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
