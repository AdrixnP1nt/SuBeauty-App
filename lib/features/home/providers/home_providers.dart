import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/models.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/utils/date_helpers.dart';

final todayAppointmentsProvider = FutureProvider<List<Appointment>>((ref) async {
  final now = DateTime.now();
  final start = startOfDay(now);
  final end = endOfDay(now);
  final res = await supabase
      .from('appointments')
      .select('*, clients(full_name, nickname)')
      .gte('starts_at', start.toUtc().toIso8601String())
      .lt('starts_at', end.toUtc().toIso8601String())
      .eq('status', 'scheduled')
      .order('starts_at');
  return (res as List).map((e) => Appointment.fromMap(e as Map<String, dynamic>)).toList();
});

final pendingRemindersProvider = FutureProvider<List<PaymentReminder>>((ref) async {
  final res = await supabase
      .from('payment_reminders')
      .select('*, clients(full_name, nickname)')
      .eq('status', 'pending')
      .order('created_at', ascending: false);
  return (res as List).map((e) => PaymentReminder.fromMap(e as Map<String, dynamic>)).toList();
});

final activeDebtsProvider = FutureProvider<List<Debt>>((ref) async {
  final res = await supabase
      .from('debts')
      .select('*, clients(full_name, nickname)')
      .inFilter('status', ['open', 'partial'])
      .order('created_at', ascending: false);
  return (res as List).map((e) => Debt.fromMap(e as Map<String, dynamic>)).toList();
});

final nextAppointmentProvider = FutureProvider<Appointment?>((ref) async {
  final now = DateTime.now().toUtc().toIso8601String();
  final res = await supabase
      .from('appointments')
      .select('*, clients(full_name, nickname)')
      .eq('status', 'scheduled')
      .gte('starts_at', now)
      .order('starts_at')
      .limit(1);
  final list = (res as List);
  if (list.isEmpty) return null;
  return Appointment.fromMap(list.first as Map<String, dynamic>);
});

final weekSummaryProvider = FutureProvider<_WeekSummary>((ref) async {
  final now = DateTime.now();
  final startOfWeek = startOfDay(now.subtract(Duration(days: now.weekday % 7)));
  final endOfWeek = startOfWeek.add(const Duration(days: 7));
  final res = await supabase
      .from('appointments')
      .select('id, status, total_amount_gs')
      .gte('starts_at', startOfWeek.toUtc().toIso8601String())
      .lt('starts_at', endOfWeek.toUtc().toIso8601String());
  final list = (res as List).cast<Map<String, dynamic>>();
  final total = list.length;
  final completed = list.where((e) => e['status'] == 'completed').length;
  final revenue = list
      .where((e) => e['status'] == 'completed')
      .fold<int>(0, (s, e) => s + (e['total_amount_gs'] as int? ?? 0));
  return _WeekSummary(total: total, completed: completed, revenue: revenue);
});

class _WeekSummary {
  final int total;
  final int completed;
  final int revenue;
  const _WeekSummary({required this.total, required this.completed, required this.revenue});
}
