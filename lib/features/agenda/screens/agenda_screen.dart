import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/notification_provider.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/gs_input.dart';
import '../../../core/widgets/status_badge.dart';
import '../../finanzas/screens/finanzas_screen.dart' show monthTransactionsProvider;
import '../../home/providers/home_providers.dart';

final _selectedDayProvider = StateProvider<DateTime>((ref) => DateTime.now());

final agendaAppointmentsForDayProvider = FutureProvider.family<List<Appointment>, DateTime>((ref, day) async {
  final start = startOfDay(day);
  final end = endOfDay(day);
  final res = await supabase
      .from('appointments')
      .select('*, clients(full_name, nickname)')
      .gte('starts_at', start.toUtc().toIso8601String())
      .lt('starts_at', end.toUtc().toIso8601String())
      .order('starts_at');
  return (res as List).map((e) => Appointment.fromMap(e as Map<String, dynamic>)).toList();
});

final agendaClientsProvider = FutureProvider<List<Client>>((ref) async {
  final res = await supabase.from('clients').select().order('full_name');
  return (res as List).map((e) => Client.fromMap(e as Map<String, dynamic>)).toList();
});

final agendaServicesProvider = FutureProvider<List<Service>>((ref) async {
  final res = await supabase.from('services').select().eq('is_active', true).order('name');
  return (res as List).map((e) => Service.fromMap(e as Map<String, dynamic>)).toList();
});

class AgendaScreen extends ConsumerStatefulWidget {
  const AgendaScreen({super.key});

  @override
  ConsumerState<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends ConsumerState<AgendaScreen> {
  bool _showBook = false;
  String _clientId = '';
  String _clientSearch = '';
  final _hourCtrl = TextEditingController(text: '09:00');
  final _durCtrl = TextEditingController(text: '30');
  final _notesCtrl = TextEditingController();
  List<String> _serviceIds = [];
  bool _booking = false;

  Appointment? _finishing;
  int _finishAmount = 0;
  bool _loadingFinish = false;

  @override
  void dispose() { _hourCtrl.dispose(); _durCtrl.dispose(); _notesCtrl.dispose(); super.dispose(); }

  void _refresh() {
    final day = ref.read(_selectedDayProvider);
    ref.invalidate(agendaAppointmentsForDayProvider(day));
    ref.invalidate(todayAppointmentsProvider);
  }

  void _showMsg(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.expense : AppColors.income,
      ),
    );
  }

  Future<void> _book() async {
    final parts = _hourCtrl.text.trim().split(':');
    final h = parts.length == 2 ? int.tryParse(parts[0]) : null;
    final m = parts.length == 2 ? int.tryParse(parts[1]) : null;
    final dur = int.tryParse(_durCtrl.text.trim());
    if (_clientId.isEmpty) {
      _showMsg('Seleccioná una clienta.', isError: true);
      return;
    }
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      _showMsg('Hora inválida. Usá formato HH:MM (ej. 09:30).', isError: true);
      return;
    }
    if (dur == null || dur <= 0) {
      _showMsg('La duración debe ser mayor a 0 minutos.', isError: true);
      return;
    }

    setState(() => _booking = true);
    try {
      final day = ref.read(_selectedDayProvider);
      final starts = DateTime(day.year, day.month, day.day, h, m);
      final ends = starts.add(Duration(minutes: dur));
      final user = supabase.auth.currentUser;
      if (user == null) {
        _showMsg('Sesión expirada. Iniciá sesión nuevamente.', isError: true);
        return;
      }
      await supabase.rpc('book_appointment_safe', params: {
        'p_client_id': _clientId,
        'p_stylist_id': user.id,
        'p_starts_at': starts.toUtc().toIso8601String(),
        'p_ends_at': ends.toUtc().toIso8601String(),
        'p_service_ids': _serviceIds.isEmpty ? null : _serviceIds,
        'p_notes': _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      });
      _refresh();
      await syncDailyAgendaNotifications();
      if (mounted) {
        setState(() {
          _showBook = false;
          _clientId = '';
          _clientSearch = '';
          _serviceIds = [];
          _notesCtrl.clear();
        });
      }
      _showMsg('Turno agendado.');
    } catch (e) {
      _showMsg('No se pudo agendar: $e', isError: true);
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  Future<void> _completeAppointment(String id, String status, int amount) async {
    setState(() => _loadingFinish = true);
    try {
      await supabase.rpc('complete_appointment', params: {
        'p_appointment_id': id,
        'p_payment_status': status,
        'p_amount_gs': amount,
      });
      _refresh();
      ref.invalidate(pendingRemindersProvider);
      ref.invalidate(activeDebtsProvider);
      final now = DateTime.now();
      ref.invalidate(monthTransactionsProvider(DateTime(now.year, now.month)));
      await syncDailyAgendaNotifications();
      _showMsg('Turno finalizado.');
    } catch (e) {
      _showMsg('No se pudo finalizar: $e', isError: true);
    } finally {
      if (mounted) setState(() { _loadingFinish = false; _finishing = null; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDay = ref.watch(_selectedDayProvider);
    final apptsAsync = ref.watch(agendaAppointmentsForDayProvider(selectedDay));
    final appts = apptsAsync.valueOrNull ?? [];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Agenda', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                const Text('Turnos del salón', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                const SizedBox(height: 12),
                // Selector de días
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 14,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final d2 = startOfDay(DateTime.now()).add(Duration(days: i));
                      final selected = startOfDay(selectedDay) == startOfDay(d2);
                      return GestureDetector(
                        onTap: () => ref.read(_selectedDayProvider.notifier).state = d2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.gold : AppColors.carbonSoft.withAlpha(235),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: selected ? AppColors.goldSoft : AppColors.borderSubtle),
                          ),
                          child: Text(
                            formatDate(d2).substring(0, 5),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selected ? AppColors.bgDeep : AppColors.ivory,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(
                  onPressed: () {
                    ref.invalidate(agendaClientsProvider);
                    ref.invalidate(agendaServicesProvider);
                    setState(() => _showBook = true);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Agendar Turno'),
                )),
              ]),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => _refresh(),
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    ...appts.map((a) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(a.client?.displayName ?? 'Clienta', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                              Text('${formatTime(a.startsAt)} - ${formatTime(a.endsAt)} · ${formatGs(a.totalAmountGs)}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                              if (a.notes != null) Text(a.notes!, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                            ])),
                            StatusBadge.appointment(a.status),
                          ]),
                          if (a.status == AppointmentStatus.scheduled) ...[
                            const SizedBox(height: 10),
                            SizedBox(width: double.infinity, child: ElevatedButton(
                              onPressed: () => setState(() { _finishing = a; _finishAmount = a.totalAmountGs; }),
                              child: const Text('Finalizar / Cobrar'),
                            )),
                          ] else ...[
                            const SizedBox(height: 6),
                            StatusBadge.payment(a.paymentStatus),
                          ],
                        ]),
                      ),
                    )),
                    if (appts.isEmpty && !apptsAsync.isLoading)
                      const Padding(padding: EdgeInsets.all(16), child: Text('Sin turnos para este día.', style: TextStyle(color: AppColors.textMuted), textAlign: TextAlign.center)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomSheet: _buildSheet(),
    );
  }

  Widget? _buildSheet() {
    if (_finishing != null) {
      return Container(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        decoration: const BoxDecoration(
          color: AppColors.carbonSoft,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: AppColors.borderSubtle)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('Finalizar: ${_finishing!.client?.displayName ?? ''}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            IconButton(onPressed: () => setState(() => _finishing = null), icon: const Icon(Icons.close)),
          ]),
          GsInput(value: _finishAmount, onChanged: (v) => setState(() => _finishAmount = v), autoFocus: true),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: _finishAmount > 0 && !_loadingFinish ? () => _completeAppointment(_finishing!.id, 'paid', _finishAmount) : null,
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.income),
            child: const Text('Pagó total'),
          )),
          const SizedBox(height: 6),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: _finishAmount > 0 && !_loadingFinish ? () => _completeAppointment(_finishing!.id, 'reminder', _finishAmount) : null,
            child: const Text('Paga después'),
          )),
          const SizedBox(height: 6),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: _finishAmount > 0 && !_loadingFinish ? () => _completeAppointment(_finishing!.id, 'debt', _finishAmount) : null,
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.expense),
            child: const Text('No pagó (Deuda)'),
          )),
        ]),
      );
    }

    if (_showBook) {
      final clients = ref.watch(agendaClientsProvider).valueOrNull ?? [];
      final services = ref.watch(agendaServicesProvider).valueOrNull ?? [];
      final filtered = _clientSearch.isEmpty ? clients : clients.where((c) => c.displayName.toLowerCase().contains(_clientSearch.toLowerCase())).toList();

      return Container(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        decoration: const BoxDecoration(
          color: AppColors.carbonSoft,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: AppColors.borderSubtle)),
        ),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: Text('Nuevo turno', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              IconButton(onPressed: () => setState(() => _showBook = false), icon: const Icon(Icons.close)),
            ]),
            TextField(
              decoration: const InputDecoration(labelText: 'Buscar clienta...'),
              onChanged: (v) => setState(() => _clientSearch = v),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 120,
              child: ListView(children: filtered.take(15).map((c) => ListTile(
                dense: true,
                selected: _clientId == c.id,
                selectedTileColor: AppColors.gold.withAlpha(25),
                title: Text(c.displayName),
                onTap: () => setState(() => _clientId = c.id),
              )).toList()),
            ),
            Row(children: [
              Expanded(child: TextField(controller: _hourCtrl, decoration: const InputDecoration(labelText: 'HH:MM'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _durCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Duración (min)'))),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 6, children: services.map((s) => FilterChip(
              label: Text(s.name),
              selected: _serviceIds.contains(s.id),
              onSelected: (v) => setState(() => v ? _serviceIds.add(s.id) : _serviceIds.remove(s.id)),
            )).toList()),
            const SizedBox(height: 8),
            TextField(controller: _notesCtrl, decoration: const InputDecoration(labelText: 'Notas (opcional)')),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: ElevatedButton(
              onPressed: _clientId.isNotEmpty && !_booking ? _book : null,
              child: _booking ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Agendar'),
            )),
          ]),
        ),
      );
    }
    return null;
  }
}
