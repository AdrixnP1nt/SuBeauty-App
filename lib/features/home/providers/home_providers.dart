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
