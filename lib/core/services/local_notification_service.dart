import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/models.dart';
import '../utils/date_helpers.dart';

const int kAgendaNotificationBaseId = 1001;
const int kAgendaNotificationDays = 7;
const int kAgendaTestNotificationId = 1099;
const String kAgendaChannelId = 'subeauty_daily_agenda';
const String kAgendaChannelName = 'Agenda diaria';
const String kAgendaChannelDesc = 'Resumen diario de turnos a las 07:30';
const String kAgendaTimezone = 'America/Asuncion';

class DailyAgendaPayload {
  final int id;
  final String title;
  final String body;

  const DailyAgendaPayload({
    required this.id,
    required this.title,
    required this.body,
  });
}

List<DateTime> computeDailyScheduleSlots(
  DateTime nowLocal, {
  int days = kAgendaNotificationDays,
  int hour = 7,
  int minute = 30,
}) {
  final slots = <DateTime>[];
  var cursor = DateTime(nowLocal.year, nowLocal.month, nowLocal.day, hour, minute);
  if (!cursor.isAfter(nowLocal)) {
    cursor = cursor.add(const Duration(days: 1));
  }
  for (var i = 0; i < days; i++) {
    slots.add(cursor.add(Duration(days: i)));
  }
  return slots;
}

DailyAgendaPayload buildDailyAgendaPayload(
  DateTime day,
  List<Appointment> appointments, {
  int id = kAgendaNotificationBaseId,
}) {
  final dayStart = startOfDay(day);
  final dayEnd = endOfDay(day);
  final dayItems = appointments
      .where((a) {
        if (a.status != AppointmentStatus.scheduled) return false;
        final local = a.startsAt.toLocal();
        return !local.isBefore(dayStart) && local.isBefore(dayEnd);
      })
      .toList()
    ..sort((a, b) => a.startsAt.compareTo(b.startsAt));

  final mapped = dayItems
      .map((a) => {
            'name': a.client?.fullName ?? 'Clienta',
            'time': formatTime(a.startsAt),
          })
      .toList();

  return DailyAgendaPayload(
    id: id,
    title: formatDailyAgendaTitle(day),
    body: formatDailyAgendaBody(date: day, appointments: mapped),
  );
}

class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  NotificationDetails _detailsWithBody(String body) => NotificationDetails(
        android: AndroidNotificationDetails(
          kAgendaChannelId,
          kAgendaChannelName,
          channelDescription: kAgendaChannelDesc,
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          styleInformation: BigTextStyleInformation(body),
        ),
      );

  Future<void> init() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation(kAgendaTimezone));
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(settings);
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          kAgendaChannelId,
          kAgendaChannelName,
          description: kAgendaChannelDesc,
          importance: Importance.high,
        ),
      );
      _initialized = true;
    } catch (e) {
      debugPrint('LocalNotificationService.init error: $e');
    }
  }

  Future<bool> requestPermission() async {
    try {
      if (!_initialized) await init();
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (e) {
      debugPrint('LocalNotificationService.requestPermission error: $e');
      return false;
    }
  }

  Future<void> cancelAgendaNotifications() async {
    try {
      if (!_initialized) await init();
      for (var i = 0; i < kAgendaNotificationDays; i++) {
        await _plugin.cancel(kAgendaNotificationBaseId + i);
      }
    } catch (e) {
      debugPrint('LocalNotificationService.cancelAgendaNotifications error: $e');
    }
  }

  Future<void> scheduleNextDays(List<Appointment> appointments) async {
    try {
      if (!_initialized) await init();
      await cancelAgendaNotifications();
      final location = tz.getLocation(kAgendaTimezone);
      final nowTz = tz.TZDateTime.now(location);
      final nowLocal = DateTime(
        nowTz.year,
        nowTz.month,
        nowTz.day,
        nowTz.hour,
        nowTz.minute,
        nowTz.second,
      );
      final slots = computeDailyScheduleSlots(nowLocal);
      for (var i = 0; i < slots.length; i++) {
        final slot = slots[i];
        final scheduled = tz.TZDateTime(
          location,
          slot.year,
          slot.month,
          slot.day,
          slot.hour,
          slot.minute,
        );
        final payload = buildDailyAgendaPayload(
          slot,
          appointments,
          id: kAgendaNotificationBaseId + i,
        );
        try {
          await _plugin.zonedSchedule(
            payload.id,
            payload.title,
            payload.body,
            scheduled,
            _detailsWithBody(payload.body),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        } catch (_) {
          await _plugin.zonedSchedule(
            payload.id,
            payload.title,
            payload.body,
            scheduled,
            _detailsWithBody(payload.body),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
      }
    } catch (e) {
      debugPrint('LocalNotificationService.scheduleNextDays error: $e');
    }
  }

  Future<void> showTestNotification(List<Appointment> appointments) async {
    try {
      if (!_initialized) await init();
      final granted = await requestPermission();
      if (!granted) return;
      final payload = buildDailyAgendaPayload(
        DateTime.now(),
        appointments,
        id: kAgendaTestNotificationId,
      );
      await _plugin.show(
        payload.id,
        payload.title,
        payload.body,
        _detailsWithBody(payload.body),
      );
    } catch (e) {
      debugPrint('LocalNotificationService.showTestNotification error: $e');
    }
  }
}
