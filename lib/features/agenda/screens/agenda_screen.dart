import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/notification_provider.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/glass.dart';
import '../../../core/widgets/gs_input.dart';
import '../../../core/widgets/status_badge.dart';
import '../../finanzas/screens/finanzas_screen.dart' show monthTransactionsProvider, finAccountsProvider;
import '../../home/providers/home_providers.dart';

final _selectedDayProvider = StateProvider<DateTime>((ref) => startOfDay(DateTime.now()));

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
  String? _finishAccountId;

  @override
  void dispose() { _hourCtrl.dispose(); _durCtrl.dispose(); _notesCtrl.dispose(); super.dispose(); }

  void _refresh() {
    final day = startOfDay(ref.read(_selectedDayProvider));
    ref.invalidate(agendaAppointmentsForDayProvider(day));
    ref.invalidate(todayAppointmentsProvider);
    ref.invalidate(nextAppointmentProvider);
  }

  void _showMsg(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.expense : AppColors.income,
    ));
  }

  Future<void> _book() async {
    final parts = _hourCtrl.text.trim().split(':');
    final h = parts.length == 2 ? int.tryParse(parts[0]) : null;
    final m = parts.length == 2 ? int.tryParse(parts[1]) : null;
    final dur = int.tryParse(_durCtrl.text.trim());
    if (_clientId.isEmpty) { _showMsg('Seleccioná una clienta.', isError: true); return; }
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) { _showMsg('Hora inválida. Usá HH:MM.', isError: true); return; }
    if (dur == null || dur <= 0) { _showMsg('La duración debe ser mayor a 0 minutos.', isError: true); return; }
    setState(() => _booking = true);
    try {
      final day = startOfDay(ref.read(_selectedDayProvider));
      final starts = DateTime(day.year, day.month, day.day, h, m);
      final ends = starts.add(Duration(minutes: dur));
      final user = supabase.auth.currentUser;
      if (user == null) { _showMsg('Sesión expirada.', isError: true); return; }
      await supabase.rpc('book_appointment_safe', params: {
        'p_client_id': _clientId,
        'p_stylist_id': user.id,
        'p_starts_at': starts.toUtc().toIso8601String(),
        'p_ends_at': ends.toUtc().toIso8601String(),
        'p_service_ids': _serviceIds.isEmpty ? null : _serviceIds,
        'p_notes': _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      });
      if (mounted) setState(() { _showBook = false; _clientId = ''; _clientSearch = ''; _serviceIds = []; _notesCtrl.clear(); _booking = false; });
      _refresh();
      syncDailyAgendaNotifications();
      _showMsg('Turno agendado.');
    } catch (e) {
      _showMsg('No se pudo agendar: $e', isError: true);
    } finally {
      if (mounted && _booking) setState(() => _booking = false);
    }
  }

  Future<void> _completeAppointment(String id, String status, int amount, {String? accountId}) async {
    setState(() => _loadingFinish = true);
    try {
      await supabase.rpc('complete_appointment', params: {
        'p_appointment_id': id,
        'p_payment_status': status,
        'p_amount_gs': amount,
        if (accountId != null) 'p_account_id': accountId,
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
      if (mounted) setState(() { _loadingFinish = false; _finishing = null; _finishAccountId = null; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDay = startOfDay(ref.watch(_selectedDayProvider));
    final apptsAsync = ref.watch(agendaAppointmentsForDayProvider(selectedDay));
    final appts = apptsAsync.valueOrNull ?? [];
    final scheduled = appts.where((a) => a.status == AppointmentStatus.scheduled).toList();
    final past = appts.where((a) => a.status != AppointmentStatus.scheduled).toList();
    final isToday = startOfDay(selectedDay) == startOfDay(DateTime.now());

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Agenda', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ivory, letterSpacing: -0.4)),
                    Text(isToday ? 'Hoy · ${formatDate(selectedDay)}' : formatDate(selectedDay), style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ])),
                  ElevatedButton.icon(
                    onPressed: () { ref.invalidate(agendaClientsProvider); ref.invalidate(agendaServicesProvider); setState(() => _showBook = true); },
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Agendar'),
                    style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
                  ),
                ]),
                const SizedBox(height: 14),
                // ── Selector de días ─────────────────────────────────────
                SizedBox(
                  height: 62,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 14,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (_, i) {
                      final d = startOfDay(DateTime.now()).add(Duration(days: i));
                      final selected = startOfDay(selectedDay) == startOfDay(d);
                      final dayNames = ['Dom', 'Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb'];
                      return PressableScale(
      onTap: () => ref.read(_selectedDayProvider.notifier).state = startOfDay(d),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 48,
                          decoration: BoxDecoration(
                            color: selected ? AppColors.gold : AppColors.carbonSoft.withAlpha(235),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: selected ? AppColors.goldSoft : AppColors.borderSubtle),
                          ),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text(dayNames[d.weekday % 7], style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: selected ? AppColors.bgDeep : AppColors.textMuted)),
                            const SizedBox(height: 2),
                            Text('${d.day}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: selected ? AppColors.bgDeep : AppColors.ivory)),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 8),

            // ── Lista de turnos ──────────────────────────────────────────
            Expanded(
              child: RefreshIndicator(
                color: AppColors.gold,
                backgroundColor: AppColors.carbonSoft,
                onRefresh: () async => _refresh(),
                child: apptsAsync.isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
                    : appts.isEmpty
                        ? EmptyStateView(
                            icon: Icons.calendar_today_rounded,
                            title: 'Sin turnos para este día',
                            message: 'Agendá el primer turno tocando el botón de arriba.',
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            children: [
                              if (scheduled.isNotEmpty) ...[
                                _ListLabel(label: 'Pendientes · ${scheduled.length}'),
                                ...scheduled.map((a) => _AppointmentTile(
                                  appt: a,
                                  onFinish: () => setState(() { _finishing = a; _finishAmount = a.totalAmountGs; }),
                                )),
                              ],
                              if (past.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                _ListLabel(label: 'Finalizados · ${past.length}'),
                                ...past.map((a) => _AppointmentTile(appt: a)),
                              ],
                            ],
                          ),
              ),
            ),
          ],
        ),
      ),
      bottomSheet: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        child: KeyedSubtree(
          key: ValueKey(_activeModalKey()),
          child: _buildSheet() ?? const SizedBox.shrink(),
        ),
      ),
    );
  }

  String _activeModalKey() => _finishing?.id ?? (_showBook ? 'book' : 'none');

  Widget? _buildSheet() {
    if (_finishing != null) {
      final accounts = ref.watch(finAccountsProvider).valueOrNull ?? [];
      if (_finishAccountId == null && accounts.isNotEmpty) {
        _finishAccountId = accounts.firstWhere((a) => a.type == AccountType.cash, orElse: () => accounts.first).id;
      }
      return GlassSheet(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Finalizar: ${_finishing!.client?.displayName ?? ''}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Text('${formatTime(_finishing!.startsAt)} · ${formatTime(_finishing!.endsAt)}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ])),
            IconButton(onPressed: () => setState(() { _finishing = null; _finishAccountId = null; }), icon: const Icon(Icons.close)),
          ]),
          const SizedBox(height: 8),
          GsInput(value: _finishAmount, onChanged: (v) => setState(() => _finishAmount = v), autoFocus: true),
          if (accounts.isNotEmpty) ...[
            const SizedBox(height: 10),
            _AccountSelectorRow(
              accounts: accounts,
              selected: _finishAccountId,
              onChanged: (v) => setState(() => _finishAccountId = v),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: _finishAmount > 0 && !_loadingFinish ? () => _completeAppointment(_finishing!.id, 'paid', _finishAmount, accountId: _finishAccountId) : null,
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.income),
            child: const Text('Pagó total'),
          )),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: ElevatedButton(
              onPressed: _finishAmount > 0 && !_loadingFinish ? () => _completeAppointment(_finishing!.id, 'reminder', _finishAmount) : null,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.surfaceElevated),
              child: const Text('Paga después'),
            )),
            const SizedBox(width: 8),
            Expanded(child: ElevatedButton(
              onPressed: _finishAmount > 0 && !_loadingFinish ? () => _completeAppointment(_finishing!.id, 'debt', _finishAmount) : null,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.expense),
              child: const Text('Deuda'),
            )),
          ]),
        ]),
      );
    }

    if (_showBook) {
      final clients = ref.watch(agendaClientsProvider).valueOrNull ?? [];
      final services = ref.watch(agendaServicesProvider).valueOrNull ?? [];
      final filtered = _clientSearch.isEmpty ? clients : clients.where((c) => c.displayName.toLowerCase().contains(_clientSearch.toLowerCase())).toList();
      return GlassSheet(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: Text('Nuevo turno', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              IconButton(onPressed: () => setState(() => _showBook = false), icon: const Icon(Icons.close)),
            ]),
            TextField(
              decoration: const InputDecoration(labelText: 'Buscar clienta', prefixIcon: Icon(Icons.search, size: 18)),
              onChanged: (v) => setState(() => _clientSearch = v),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 110,
              child: ListView(
                children: filtered.take(15).map((c) => ListTile(
                  dense: true,
                  selected: _clientId == c.id,
                  selectedTileColor: AppColors.gold.withAlpha(25),
                  title: Text(c.displayName),
                  subtitle: c.phone != null ? Text(c.phone!, style: const TextStyle(fontSize: 11)) : null,
                  onTap: () => setState(() => _clientId = c.id),
                )).toList(),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: TextField(controller: _hourCtrl, keyboardType: TextInputType.datetime, decoration: const InputDecoration(labelText: 'Hora (HH:MM)', prefixIcon: Icon(Icons.access_time, size: 16)))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: _durCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Duración (min)', prefixIcon: Icon(Icons.timelapse, size: 16)))),
            ]),
            if (services.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('Servicios', style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: services.map((s) => FilterChip(
                label: Text(s.name),
                selected: _serviceIds.contains(s.id),
                onSelected: (v) => setState(() => v ? _serviceIds.add(s.id) : _serviceIds.remove(s.id)),
              )).toList()),
            ],
            const SizedBox(height: 8),
            TextField(controller: _notesCtrl, decoration: const InputDecoration(labelText: 'Notas (opcional)')),
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: ElevatedButton(
              onPressed: _clientId.isNotEmpty && !_booking ? _book : null,
              child: _booking ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Confirmar turno'),
            )),
          ]),
        ),
      );
    }
    return null;
  }
}

// ─── Widgets locales ──────────────────────────────────────────────────────

class _ListLabel extends StatelessWidget {
  final String label;
  const _ListLabel({required this.label});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted, letterSpacing: 0.6)),
  );
}

class _AppointmentTile extends StatelessWidget {
  final Appointment appt;
  final VoidCallback? onFinish;
  const _AppointmentTile({required this.appt, this.onFinish});

  @override
  Widget build(BuildContext context) {
    final isScheduled = appt.status == AppointmentStatus.scheduled;
    final durationMin = appt.endsAt.difference(appt.startsAt).inMinutes;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Bloque de hora
            Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Text(formatTime(appt.startsAt), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.goldSoft)),
              Text('$durationMin min', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ]),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Hero(tag: 'appt-name-${appt.id}', child: Text(appt.client?.displayName ?? 'Clienta', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ivory))),
              Hero(tag: 'appt-time-${appt.id}', child: Text(formatGs(appt.totalAmountGs), style: const TextStyle(fontSize: 12, color: AppColors.textMuted))),
              if (appt.notes != null && appt.notes!.isNotEmpty) Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(appt.notes!, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              ),
            ])),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              StatusBadge.appointment(appt.status),
              if (!isScheduled) ...[
                const SizedBox(height: 4),
                StatusBadge.payment(appt.paymentStatus),
              ],
            ]),
          ]),
          if (isScheduled && onFinish != null) ...[
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: ElevatedButton(
              onPressed: onFinish,
              child: const Text('Finalizar / Cobrar'),
            )),
          ],
        ]),
      ),
    );
  }
}

class _AccountSelectorRow extends StatelessWidget {
  final List<FinAccount> accounts;
  final String? selected;
  final ValueChanged<String?> onChanged;
  const _AccountSelectorRow({required this.accounts, required this.selected, required this.onChanged});
  @override
  Widget build(BuildContext context) => Row(
    children: accounts.map((a) {
      final sel = selected == a.id;
      return Expanded(child: PressableScale(
        onTap: () => onChanged(a.id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: sel ? AppColors.gold : AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: sel ? AppColors.goldSoft : AppColors.borderSubtle),
          ),
          child: Column(children: [
            Text(a.icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 2),
            Text(a.name, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: sel ? AppColors.bgDeep : AppColors.ivory)),
          ]),
        ),
      ));
    }).toList(),
  );
}
