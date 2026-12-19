import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_theme.dart';

class MainScaffold extends StatelessWidget {
  final Widget child;
  const MainScaffold({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final idx = switch (location) {
      '/' => 0,
      '/agenda' => 1,
      '/finanzas' => 2,
      '/clientas' => 3,
      _ => 0,
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: child,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: idx,
        backgroundColor: AppColors.carbon.withAlpha(230),
        onTap: (i) {
          switch (i) {
            case 0: context.go('/');
            case 1: context.go('/agenda');
            case 2: context.go('/finanzas');
            case 3: context.go('/clientas');
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Inicio'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today_outlined), activeIcon: Icon(Icons.calendar_today), label: 'Agenda'),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet_outlined), activeIcon: Icon(Icons.account_balance_wallet), label: 'Finanzas'),
          BottomNavigationBarItem(icon: Icon(Icons.people_outline), activeIcon: Icon(Icons.people), label: 'Clientas'),
        ],
      ),
    );
  }
}
