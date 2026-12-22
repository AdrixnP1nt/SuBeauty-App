import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/notification_provider.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/app_section_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/glass.dart';
import '../../../core/widgets/gs_input.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/status_badge.dart';
import '../../agenda/screens/agenda_screen.dart' show agendaClientsProvider;
import '../../finanzas/screens/finanzas_screen.dart' show monthTransactionsProvider, finAccountsProvider;
import '../providers/home_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Appointment? _finishing;
  int _finishAmount = 0;
  bool _loadingAction = false;

  PaymentReminder? _payingReminder;
  Debt? _payingDebt;
  int _payAmount = 0;

  bool _showNewReminder = false;
  String _reminderClientId = '';
  int _reminderAmount = 0;
  final _noteCtrl = TextEditingController();

  bool _showQuickTx = false;
  TransactionType _quickType = TransactionType.income;
  int _quickAmount = 0;
  String? _quickAccountId;

  @override
  void dispose() { _noteCtrl.dispose(); super.dispose(); }

  void _refresh() {
    ref.invalidate(todayAppointmentsProvider);
    ref.invalidate(pendingRemindersProvider);
    ref.invalidate(activeDebtsProvider);
    ref.invalidate(nextAppointmentProvider);
    ref.invalidate(weekSummaryProvider);
  }

  void _refreshFinances() {
    final now = DateTime.now();
    ref.invalidate(monthTransactionsProvider(DateTime(now.year, now.month)));
    ref.invalidate(finAccountsProvider);
  }

  void _showMsg(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.expense : AppColors.income,
    ));
  }

  Future<void> _completeAppointment(String id, String payStatus, int amount, {String? accountId}) async {
    setState(() => _loadingAction = true);
    try {
      await supabase.rpc('complete_appointment', params: {
        'p_appointment_id': id,
        'p_payment_status': payStatus,
        'p_amount_gs': amount,
        if (accountId != null) 'p_account_id': accountId,
      });
      _refresh();
      if (payStatus == 'paid') _refreshFinances();
      await syncDailyAgendaNotifications();
      _showMsg('Turno finalizado.');
    } catch (e) {
      _showMsg('Error al finalizar turno: $e', isError: true);
    } finally {
      if (mounted) setState(() { _loadingAction = false; _finishing = null; });
    }
  }

  Future<void> _settleReminder(String id, {String? accountId}) async {
    setState(() => _loadingAction = true);
    try {
      await supabase.rpc('settle_payment_reminder', params: {
        'p_reminder_id': id,
        if (accountId != null) 'p_account_id': accountId,
      });
      _refresh();
      _refreshFinances();
      _showMsg('Recordatorio cobrado.');
    } catch (e) {
      _showMsg('Error al cobrar recordatorio: $e', isError: true);
    } finally {
      if (mounted) setState(() { _loadingAction = false; _payingReminder = null; });
    }
  }

  Future<void> _convertToDebt(String id) async {
    setState(() => _loadingAction = true);
    try {
      await supabase.rpc('convert_reminder_to_debt', params: {'p_reminder_id': id});
      _refresh();
      _showMsg('Recordatorio pasado a deuda.');
    } catch (e) {
      _showMsg('Error al pasar a deuda: $e', isError: true);
    } finally {
      if (mounted) setState(() { _loadingAction = false; _payingReminder = null; });
    }
  }

  Future<void> _applyDebtPayment(String id, int amount, {String? accountId}) async {
    setState(() => _loadingAction = true);
    try {
      await supabase.rpc('apply_debt_payment', params: {
        'p_debt_id': id,
        'p_amount_gs': amount,
        if (accountId != null) 'p_account_id': accountId,
      });
      _refresh();
      _refreshFinances();
      _showMsg('Abono aplicado.');
    } catch (e) {
      _showMsg('Error al aplicar abono: $e', isError: true);
    } finally {
      if (mounted) setState(() { _loadingAction = false; _payingDebt = null; });
    }
  }

  Future<void> _createReminder() async {
    if (_reminderClientId.isEmpty || _reminderAmount <= 0) {
      _showMsg('Elegí una clienta y un monto mayor a 0.', isError: true);
      return;
    }
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) {
      _showMsg('Sesión expirada. Iniciá sesión nuevamente.', isError: true);
      return;
    }
    setState(() => _loadingAction = true);
    try {
      await supabase.from('payment_reminders').insert({
        'client_id': _reminderClientId,
        'amount_gs': _reminderAmount,
        'note': _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        'created_by': uid,
      });
      _refresh();
      _noteCtrl.clear();
      if (mounted) setState(() { _showNewReminder = false; _reminderClientId = ''; _reminderAmount = 0; });
      _showMsg('Recordatorio creado.');
    } catch (e) {
      _showMsg('Error al crear recordatorio: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loadingAction = false);
    }
  }

  Future<void> _registerQuickTx() async {
    if (_quickAccountId == null) {
      _showMsg('Elegí una cuenta.', isError: true);
      return;
    }
    setState(() => _loadingAction = true);
    try {
      final type = _quickType == TransactionType.income ? 'income' : 'expense';
      await supabase.from('transactions').insert({
        'type': type,
        'amount_gs': _quickAmount,
        'account_id': _quickAccountId,
        'description': _quickType == TransactionType.income ? 'Cobro rápido' : 'Gasto rápido',
        'device_recorded_at': DateTime.now().toUtc().toIso8601String(),
        'device_timezone': 'America/Asuncion',
        'created_by': supabase.auth.currentUser?.id,
      });
      final account = await supabase.from('fin_accounts').select('balance_gs').eq('id', _quickAccountId!).single();
      final current = account['balance_gs'] as int;
      final updated = _quickType == TransactionType.income ? current + _quickAmount : current - _quickAmount;
      await supabase.from('fin_accounts').update({'balance_gs': updated}).eq('id', _quickAccountId!);
      _refreshFinances();
      _showMsg(_quickType == TransactionType.income ? 'Cobro registrado.' : 'Gasto registrado.');
    } catch (e) {
      _showMsg('Error al guardar movimiento: $e', isError: true);
    } finally {
      if (mounted) setState(() { _loadingAction = false; _showQuickTx = false; _quickAmount = 0; _quickAccountId = null; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final todayAsync = ref.watch(todayAppointmentsProvider);
    final remindersAsync = ref.watch(pendingRemindersProvider);
    final debtsAsync = ref.watch(activeDebtsProvider);
    final nextAsync = ref.watch(nextAppointmentProvider);
    final weekAsync = ref.watch(weekSummaryProvider);

    final today = todayAsync.valueOrNull ?? [];
    final reminders = remindersAsync.valueOrNull ?? [];
    final debts = debtsAsync.valueOrNull ?? [];
    final int totalPorCobrar = reminders.fold<int>(0, (s, r) => s + r.amountGs)
        + debts.fold<int>(0, (s, d) => s + d.remainingAmountGs);

    final now = DateTime.now();
    final greet = now.hour < 12 ? 'Buenos días' : now.hour < 18 ? 'Buenas tardes' : 'Buenas noches';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.gold,
          backgroundColor: AppColors.carbonSoft,
          onRefresh: () async => _refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            children: [

              // ── Encabezado ──────────────────────────────────────────────
              Text(greet, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
              const Text('Tablero del Salón', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ivory, letterSpacing: -0.4)),
              const SizedBox(height: 16),

              // ── KPI banner ──────────────────────────────────────────────
              AppSectionCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    _KpiCell(label: 'Hoy', value: '${today.length} turno${today.length == 1 ? '' : 's'}', color: AppColors.goldSoft),
                    _KpiDivider(),
                    _KpiCell(label: 'Por cobrar', value: formatGs(totalPorCobrar), color: totalPorCobrar > 0 ? AppColors.alert : AppColors.textMuted),
                    _KpiDivider(),
                    weekAsync.when(
                      data: (w) => _KpiCell(label: 'Esta semana', value: '${w.completed}/${w.total}', color: AppColors.income),
                      loading: () => const _KpiCell(label: 'Esta semana', value: '…', color: AppColors.textMuted),
                      error: (_, __) => const _KpiCell(label: 'Esta semana', value: '—', color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // ── Próximo turno (si hoy está vacío) ───────────────────────
              if (today.isEmpty)
                nextAsync.when(
                  data: (next) => next != null
                    ? AppSectionCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: AppColors.gold.withAlpha(28), borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.schedule_rounded, color: AppColors.goldSoft, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text('Próximo turno', style: TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(next.client?.displayName ?? 'Clienta', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ivory)),
                            Text('${formatDate(next.startsAt)} · ${formatTime(next.startsAt)}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                          ])),
                          GestureDetector(
                            onTap: () => context.go('/agenda'),
                            child: const Text('Ver agenda', style: TextStyle(fontSize: 12, color: AppColors.goldSoft, fontWeight: FontWeight.w600)),
                          ),
                        ]),
                      )
                    : const SizedBox.shrink(),
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),

              const SizedBox(height: 10),

              // ── Acciones rápidas ─────────────────────────────────────────
              Row(children: [
                _QuickBtn(icon: Icons.add_circle_outline, label: 'Agendar', color: AppColors.gold, onTap: () => context.go('/agenda')),
                const SizedBox(width: 8),
                _QuickBtn(icon: Icons.payments_outlined, label: 'Cobro', color: AppColors.income, onTap: () => setState(() { _quickType = TransactionType.income; _showQuickTx = true; })),
                const SizedBox(width: 8),
                _QuickBtn(icon: Icons.arrow_downward_rounded, label: 'Gasto', color: AppColors.expense, onTap: () => setState(() { _quickType = TransactionType.expense; _showQuickTx = true; })),
              ]),
              const SizedBox(height: 24),

              // ── Turnos de Hoy ────────────────────────────────────────────
              _SectionHeader(title: 'Turnos de Hoy', count: today.length),
              const SizedBox(height: 8),
              if (today.isEmpty)
                EmptyStateView(
                  icon: Icons.event_available_rounded,
                  title: 'Sin turnos hoy',
                  message: 'Agendá el primer turno del día.',
                  actionLabel: 'Ir a Agenda',
                  onAction: () => context.go('/agenda'),
                )
              else
                ...today.map((a) => _AppointmentCard(
                  appt: a,
                  onFinish: () => setState(() { _finishing = a; _finishAmount = a.totalAmountGs; }),
                )),
              const SizedBox(height: 20),

              // ── Recordatorios ────────────────────────────────────────────
              _SectionHeader(
                title: 'Por Cobrar',
                count: reminders.length + debts.length,
                action: '+ Nuevo',
                onAction: () { ref.invalidate(agendaClientsProvider); setState(() => _showNewReminder = true); },
              ),
              const SizedBox(height: 8),
              if (reminders.isEmpty && debts.isEmpty)
                const EmptyStateView(icon: Icons.check_circle_outline_rounded, title: 'Todo al día', message: 'No hay pagos pendientes.')
              else ...[
                ...reminders.map((r) => _ReminderCard(
                  reminder: r,
                  onCobrar: () => setState(() { _payingReminder = r; }),
                  onDebt: () => _convertToDebt(r.id),
                )),
                ...debts.map((d) => _DebtCard(
                  debt: d,
                  onAbono: () => setState(() { _payingDebt = d; _payAmount = 0; }),
                )),
              ],
            ],
          ),
        ),
      ),
      bottomSheet: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        child: KeyedSubtree(
          key: ValueKey(_activeModalKey()),
          child: _buildBottomSheet() ?? const SizedBox.shrink(),
        ),
      ),
    );
  }

  String _activeModalKey() => _finishing?.id
      ?? _payingReminder?.id
      ?? _payingDebt?.id
      ?? (_showNewReminder ? 'new-reminder' : _showQuickTx ? 'quick-tx' : 'none');

  Widget? _buildBottomSheet() {
    if (_finishing != null) return _FinishModal(
      appt: _finishing!,
      initialAmount: _finishAmount,
      loading: _loadingAction,
      onAmountChanged: (v) => setState(() => _finishAmount = v),
      onOption: (status, accountId) => _completeAppointment(_finishing!.id, status, _finishAmount, accountId: accountId),
      onClose: () => setState(() => _finishing = null),
    );

    if (_payingReminder != null) return _SimpleModal(
      title: 'Recordatorio: ${_payingReminder!.client?.displayName ?? ''}',
      subtitle: formatGs(_payingReminder!.amountGs),
      loading: _loadingAction,
      onClose: () => setState(() => _payingReminder = null),
      onCobrar: (accountId) => _settleReminder(_payingReminder!.id, accountId: accountId),
      onDebt: () => _convertToDebt(_payingReminder!.id),
    );

    if (_payingDebt != null) return _AmountModal(
      title: 'Abono: ${_payingDebt!.client?.displayName ?? ''}',
      subtitle: 'Pendiente ${formatGs(_payingDebt!.remainingAmountGs)}',
      amount: _payAmount,
      loading: _loadingAction,
      onAmountChanged: (v) => setState(() => _payAmount = v),
      onConfirm: (accountId) => _applyDebtPayment(_payingDebt!.id, _payAmount, accountId: accountId),
      onClose: () => setState(() => _payingDebt = null),
      confirmLabel: 'Aplicar abono',
    );

    if (_showNewReminder) {
      final clients = ref.watch(agendaClientsProvider).valueOrNull ?? [];
      return _ModalShell(
        title: 'Nuevo recordatorio',
        onClose: () => setState(() { _showNewReminder = false; _reminderClientId = ''; _reminderAmount = 0; _noteCtrl.clear(); }),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          DropdownButtonFormField<String>(
            initialValue: _reminderClientId.isEmpty ? null : _reminderClientId,
            decoration: const InputDecoration(labelText: 'Clienta'),
            items: clients.map((c) => DropdownMenuItem(value: c.id, child: Text(c.displayName))).toList(),
            onChanged: (v) => setState(() => _reminderClientId = v ?? ''),
          ),
          const SizedBox(height: 8),
          GsInput(value: _reminderAmount, onChanged: (v) => setState(() => _reminderAmount = v)),
          const SizedBox(height: 8),
          TextField(controller: _noteCtrl, decoration: const InputDecoration(labelText: 'Nota (opcional)')),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: _reminderClientId.isNotEmpty && _reminderAmount > 0 && !_loadingAction ? _createReminder : null,
            child: _loadingAction
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Guardar'),
          )),
        ])),
      );
    }

    if (_showQuickTx) return _QuickTxModal(
      type: _quickType,
      amount: _quickAmount,
      accountId: _quickAccountId,
      loading: _loadingAction,
      onAmountChanged: (v) => setState(() => _quickAmount = v),
      onAccountChanged: (v) => setState(() => _quickAccountId = v),
      onConfirm: _registerQuickTx,
      onClose: () => setState(() { _showQuickTx = false; _quickAmount = 0; _quickAccountId = null; }),
    );

    return null;
  }
}

// ─── Widgets locales ───────────────────────────────────────────────────────

class _KpiCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _KpiCell({required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Expanded(child: Column(children: [
    Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w500)),
    const SizedBox(height: 2),
    Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color), textAlign: TextAlign.center),
  ]));
}

class _KpiDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(height: 28, width: 1, color: AppColors.borderSubtle, margin: const EdgeInsets.symmetric(horizontal: 8));
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int? count;
  final String? action;
  final VoidCallback? onAction;
  const _SectionHeader({required this.title, this.count, this.action, this.onAction});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ivory)),
      if (count != null && count! > 0) ...[
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(color: AppColors.gold.withAlpha(40), borderRadius: BorderRadius.circular(99)),
          child: Text('$count', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.goldSoft)),
        ),
      ],
      const Spacer(),
      if (action != null) TextButton(onPressed: onAction, child: Text(action!, style: const TextStyle(color: AppColors.goldSoft, fontWeight: FontWeight.w600, fontSize: 13))),
    ],
  );
}

class _QuickBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickBtn({required this.icon, required this.label, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => Expanded(
    child: PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.carbonSoft.withAlpha(235),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.ivory), textAlign: TextAlign.center),
        ]),
      ),
    ),
  );
}

class _AppointmentCard extends StatelessWidget {
  final Appointment appt;
  final VoidCallback onFinish;
  const _AppointmentCard({required this.appt, required this.onFinish});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Hero(tag: 'appt-name-${appt.id}', child: Text(appt.client?.displayName ?? 'Clienta', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
            Hero(tag: 'appt-time-${appt.id}', child: Text('${formatTime(appt.startsAt)} · ${formatGs(appt.totalAmountGs)}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted))),
          ])),
          StatusBadge.payment(appt.paymentStatus),
        ]),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: ElevatedButton(onPressed: onFinish, child: const Text('Finalizar / Cobrar'))),
      ]),
    ),
  );
}

class _ReminderCard extends StatelessWidget {
  final PaymentReminder reminder;
  final VoidCallback onCobrar;
  final VoidCallback onDebt;
  const _ReminderCard({required this.reminder, required this.onCobrar, required this.onDebt});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(reminder.client?.displayName ?? 'Clienta', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            Row(children: [
              const Icon(Icons.access_time_rounded, size: 12, color: AppColors.textMuted),
              const SizedBox(width: 4),
              MoneyText(reminder.amountGs, variant: MoneyVariant.pending, fontSize: 13),
              if (reminder.note != null) Text(' · ${reminder.note}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ]),
          ])),
          StatusBadge.payment(PaymentStatus.reminder),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: ElevatedButton(onPressed: onCobrar, style: ElevatedButton.styleFrom(backgroundColor: AppColors.income), child: const Text('Cobrar'))),
          const SizedBox(width: 8),
          Expanded(child: ElevatedButton(onPressed: onDebt, style: ElevatedButton.styleFrom(backgroundColor: AppColors.expense), child: const Text('→ Deuda'))),
        ]),
      ]),
    ),
  );
}

class _DebtCard extends StatelessWidget {
  final Debt debt;
  final VoidCallback onAbono;
  const _DebtCard({required this.debt, required this.onAbono});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(debt.client?.displayName ?? 'Clienta', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            Row(children: [
              MoneyText(debt.remainingAmountGs, variant: MoneyVariant.expense, fontSize: 13),
              Text(' de ${formatGs(debt.originalAmountGs)}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ]),
          ])),
          StatusBadge.debt(debt.status),
        ]),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: ElevatedButton(onPressed: onAbono, child: const Text('Registrar Abono'))),
      ]),
    ),
  );
}

class _AccountSelector extends StatelessWidget {
  final List<FinAccount> accounts;
  final String? selected;
  final ValueChanged<String?> onChanged;
  const _AccountSelector({required this.accounts, required this.selected, required this.onChanged});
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

class _FinishModal extends ConsumerWidget {
  final Appointment appt;
  final int initialAmount;
  final bool loading;
  final ValueChanged<int> onAmountChanged;
  final void Function(String status, String? accountId) onOption;
  final VoidCallback onClose;
  const _FinishModal({required this.appt, required this.initialAmount, required this.loading, required this.onAmountChanged, required this.onOption, required this.onClose});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(finAccountsProvider).valueOrNull ?? [];
    return _ModalShell(
      title: 'Finalizar: ${appt.client?.displayName ?? ''}',
      onClose: onClose,
      child: _FinishModalBody(initialAmount: initialAmount, loading: loading, accounts: accounts, onAmountChanged: onAmountChanged, onOption: onOption),
    );
  }
}

class _FinishModalBody extends StatefulWidget {
  final int initialAmount;
  final bool loading;
  final List<FinAccount> accounts;
  final ValueChanged<int> onAmountChanged;
  final void Function(String status, String? accountId) onOption;
  const _FinishModalBody({required this.initialAmount, required this.loading, required this.accounts, required this.onAmountChanged, required this.onOption});
  @override
  State<_FinishModalBody> createState() => _FinishModalBodyState();
}

class _FinishModalBodyState extends State<_FinishModalBody> {
  String? _accountId;
  @override
  void initState() {
    super.initState();
    if (widget.accounts.isNotEmpty) {
      _accountId = widget.accounts.firstWhere((a) => a.type == AccountType.cash, orElse: () => widget.accounts.first).id;
    }
  }
  @override
  Widget build(BuildContext context) => Column(children: [
    GsInput(value: widget.initialAmount, onChanged: widget.onAmountChanged, autoFocus: true),
    if (widget.initialAmount <= 0) const Text('Ingresá el monto cobrado en Gs.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
    if (widget.accounts.isNotEmpty) ...[
      const SizedBox(height: 10),
      _AccountSelector(accounts: widget.accounts, selected: _accountId, onChanged: (v) => setState(() => _accountId = v)),
    ],
    const SizedBox(height: 8),
    SizedBox(width: double.infinity, child: ElevatedButton(
      onPressed: widget.initialAmount > 0 && !widget.loading ? () => widget.onOption('paid', _accountId) : null,
      style: ElevatedButton.styleFrom(backgroundColor: AppColors.income),
      child: const Text('Pagó total'),
    )),
    const SizedBox(height: 6),
    SizedBox(width: double.infinity, child: ElevatedButton(
      onPressed: widget.initialAmount > 0 && !widget.loading ? () => widget.onOption('reminder', null) : null,
      child: const Text('Paga después'),
    )),
    const SizedBox(height: 6),
    SizedBox(width: double.infinity, child: ElevatedButton(
      onPressed: widget.initialAmount > 0 && !widget.loading ? () => widget.onOption('debt', null) : null,
      style: ElevatedButton.styleFrom(backgroundColor: AppColors.expense),
      child: const Text('No pagó (Deuda)'),
    )),
  ]);
}

class _AmountModal extends ConsumerStatefulWidget {
  final String title;
  final String subtitle;
  final int amount;
  final bool loading;
  final ValueChanged<int> onAmountChanged;
  final void Function(String? accountId) onConfirm;
  final VoidCallback onClose;
  final String confirmLabel;
  const _AmountModal({required this.title, required this.subtitle, required this.amount, required this.loading, required this.onAmountChanged, required this.onConfirm, required this.onClose, required this.confirmLabel});
  @override
  ConsumerState<_AmountModal> createState() => _AmountModalState();
}

class _AmountModalState extends ConsumerState<_AmountModal> {
  String? _accountId;
  @override
  void initState() {
    super.initState();
    final accounts = ref.read(finAccountsProvider).valueOrNull ?? [];
    if (accounts.isNotEmpty) _accountId = accounts.firstWhere((a) => a.type == AccountType.cash, orElse: () => accounts.first).id;
  }
  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(finAccountsProvider).valueOrNull ?? [];
    return _ModalShell(title: widget.title, onClose: widget.onClose, child: Column(children: [
      Text(widget.subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      const SizedBox(height: 8),
      GsInput(value: widget.amount, onChanged: widget.onAmountChanged, autoFocus: true),
      if (accounts.isNotEmpty) ...[
        const SizedBox(height: 10),
        _AccountSelector(accounts: accounts, selected: _accountId, onChanged: (v) => setState(() => _accountId = v)),
      ],
      const SizedBox(height: 8),
      SizedBox(width: double.infinity, child: ElevatedButton(
        onPressed: widget.amount > 0 && !widget.loading ? () => widget.onConfirm(_accountId) : null,
        child: widget.loading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(widget.confirmLabel),
      )),
    ]));
  }
}

class _SimpleModal extends ConsumerStatefulWidget {
  final String title;
  final String subtitle;
  final bool loading;
  final VoidCallback onClose;
  final void Function(String? accountId) onCobrar;
  final VoidCallback onDebt;
  const _SimpleModal({required this.title, required this.subtitle, required this.loading, required this.onClose, required this.onCobrar, required this.onDebt});
  @override
  ConsumerState<_SimpleModal> createState() => _SimpleModalState();
}

class _SimpleModalState extends ConsumerState<_SimpleModal> {
  String? _accountId;
  @override
  void initState() {
    super.initState();
    final accounts = ref.read(finAccountsProvider).valueOrNull ?? [];
    if (accounts.isNotEmpty) _accountId = accounts.firstWhere((a) => a.type == AccountType.cash, orElse: () => accounts.first).id;
  }
  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(finAccountsProvider).valueOrNull ?? [];
    return _ModalShell(title: widget.title, onClose: widget.onClose, child: Column(children: [
      Text(widget.subtitle, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
      if (accounts.isNotEmpty) ...[
        const SizedBox(height: 10),
        _AccountSelector(accounts: accounts, selected: _accountId, onChanged: (v) => setState(() => _accountId = v)),
      ],
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: ElevatedButton(
          onPressed: widget.loading ? null : () => widget.onCobrar(_accountId),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.income),
          child: const Text('Cobrar'),
        ))),
        Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: ElevatedButton(
          onPressed: widget.loading ? null : widget.onDebt,
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.expense),
          child: const Text('→ Deuda'),
        ))),
      ]),
    ]));
  }
}

class _QuickTxModal extends ConsumerWidget {
  final TransactionType type;
  final int amount;
  final String? accountId;
  final bool loading;
  final ValueChanged<int> onAmountChanged;
  final ValueChanged<String?> onAccountChanged;
  final VoidCallback onConfirm;
  final VoidCallback onClose;
  const _QuickTxModal({required this.type, required this.amount, required this.accountId, required this.loading, required this.onAmountChanged, required this.onAccountChanged, required this.onConfirm, required this.onClose});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(finAccountsProvider).valueOrNull ?? [];
    return _ModalShell(
      title: type == TransactionType.income ? 'Cobro rápido' : 'Nuevo gasto',
      onClose: onClose,
      child: Column(children: [
        const Text('Se guardará con la hora exacta del dispositivo.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        const SizedBox(height: 8),
        GsInput(value: amount, onChanged: onAmountChanged, autoFocus: true),
        if (accounts.isNotEmpty) ...[
          const SizedBox(height: 10),
          _AccountSelector(accounts: accounts, selected: accountId, onChanged: onAccountChanged),
        ],
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: amount > 0 && accountId != null && !loading ? onConfirm : null,
          child: loading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Guardar'),
        )),
      ]),
    );
  }
}

class _ModalShell extends StatelessWidget {
  final String title;
  final VoidCallback onClose;
  final Widget child;
  const _ModalShell({required this.title, required this.onClose, required this.child});
  @override
  Widget build(BuildContext context) => GlassSheet(
    padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
        IconButton(onPressed: onClose, icon: const Icon(Icons.close)),
      ]),
      const SizedBox(height: 8),
      child,
    ]),
  );
}
