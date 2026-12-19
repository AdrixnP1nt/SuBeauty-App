import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/local_notification_service.dart';
import '../supabase/supabase_client.dart';
import '../utils/date_helpers.dart';

const String _kEnabledPrefKey = 'daily_agenda_notif_enabled';

final localNotificationServiceProvider = Provider<LocalNotificationService>(
  (_) => LocalNotificationService.instance,
);

class DailyAgendaNotifNotifier extends StateNotifier<bool> {
  DailyAgendaNotifNotifier(this._service) : super(true) {
    _load();
  }

  final LocalNotificationService _service;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = prefs.getBool(_kEnabledPrefKey) ?? true;
    } catch (e) {
      debugPrint('DailyAgendaNotifNotifier._load error: $e');
    }
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kEnabledPrefKey, enabled);
    } catch (e) {
      debugPrint('DailyAgendaNotifNotifier.setEnabled error: $e');
    }
    if (enabled) {
      await _service.requestPermission();
      await syncDailyAgendaNotifications(enabledOverride: true);
    } else {
      await _service.cancelAgendaNotifications();
    }
  }
}

final dailyAgendaNotifEnabledProvider =
    StateNotifierProvider<DailyAgendaNotifNotifier, bool>(
  (ref) => DailyAgendaNotifNotifier(ref.watch(localNotificationServiceProvider)),
);

Future<List<Appointment>> _fetchUpcomingScheduledAppointments() async {
  final start = startOfDay(DateTime.now());
  final end = start.add(const Duration(days: kAgendaNotificationDays + 1));
  final res = await supabase
      .from('appointments')
      .select('*, clients(full_name, nickname)')
      .eq('status', 'scheduled')
      .gte('starts_at', start.toUtc().toIso8601String())
      .lt('starts_at', end.toUtc().toIso8601String())
      .order('starts_at');
  return (res as List)
      .map((e) => Appointment.fromMap(e as Map<String, dynamic>))
      .toList();
}

Future<void> syncDailyAgendaNotifications({bool? enabledOverride}) async {
  final service = LocalNotificationService.instance;
  try {
    if (supabase.auth.currentUser == null) {
      await service.cancelAgendaNotifications();
      return;
    }
    var enabled = enabledOverride;
    if (enabled == null) {
      final prefs = await SharedPreferences.getInstance();
      enabled = prefs.getBool(_kEnabledPrefKey) ?? true;
    }
    if (!enabled) {
      await service.cancelAgendaNotifications();
      return;
    }
    final appts = await _fetchUpcomingScheduledAppointments();
    await service.scheduleNextDays(appts);
  } catch (e) {
    debugPrint('syncDailyAgendaNotifications error: $e');
  }
}

Future<void> sendTestDailyAgendaNotification() async {
  final service = LocalNotificationService.instance;
  try {
    final appts = supabase.auth.currentUser != null
        ? await _fetchUpcomingScheduledAppointments()
        : <Appointment>[];
    await service.showTestNotification(appts);
  } catch (e) {
    debugPrint('sendTestDailyAgendaNotification error: $e');
  }
}
