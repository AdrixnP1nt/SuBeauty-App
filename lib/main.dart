import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/providers/notification_provider.dart';
import 'core/router/app_router.dart';
import 'core/services/local_notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/animated_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: const String.fromEnvironment(
      'SUPABASE_URL',
      defaultValue: 'https://jmkplkfmhkotiuhxzwoj.supabase.co',
    ),
    anonKey: const String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue: 'sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW',
    ),
  );

  await LocalNotificationService.instance.init();
  await LocalNotificationService.instance.requestPermission();
  await syncDailyAgendaNotifications();

  runApp(const ProviderScope(child: SuBeautyApp()));
}

class SuBeautyApp extends ConsumerWidget {
  const SuBeautyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return AnimatedBackground(
      child: MaterialApp.router(
        title: 'SuBeauty',
        theme: AppTheme.theme.copyWith(
          // Todos los scaffolds son transparentes para mostrar el fondo animado
          scaffoldBackgroundColor: Colors.transparent,
        ),
        routerConfig: router,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
