import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/notification_provider.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/gs_input.dart';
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
  // Modal states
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

  @override
  void dispose() { _noteCtrl.dispose(); super.dispose(); }

  void _refresh() {
    ref.invalidate(todayAppointmentsProvider);
    ref.invalidate(pendingRemindersProvider);
    ref.invalidate(activeDebtsProvider);
  }

  void _refreshFinances() {
    final now = DateTime.now();
    ref.invalidate(monthTransactionsProvider(DateTime(now.year, now.month)));
    ref.invalidate(finAccountsProvider);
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

  Future<void> _completeAppointment(String id, String payStatus, int amount) async {
    setState(() => _loadingAction = true);
    try {
      await supabase.rpc('complete_appointment', params: {
        'p_appointment_id': id,
        'p_payment_status': payStatus,
        'p_amount_gs': amount,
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

  Future<void> _settleReminder(String id) async {
    setState(() => _loadingAction = true);
    try {
      await supabase.rpc('settle_payment_reminder', params: {'p_reminder_id': id});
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

  Future<void> _applyDebtPayment(String id, int amount) async {
    setState(() => _loadingAction = true);
    try {
      await supabase.rpc('apply_debt_payment', params: {'p_debt_id': id, 'p_amount_gs': amount});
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
    setState(() => _loadingAction = true);
    try {
      await supabase.from('payment_reminders').insert({
        'client_id': _reminderClientId,
        'amount_gs': _reminderAmount,
        'note': _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        'created_by': supabase.auth.currentUser?.id,
      });
      _refresh();
      _noteCtrl.clear();
      if (mounted) {
        setState(() {
          _showNewReminder = false;
          _reminderClientId = '';
          _reminderAmount = 0;
        });
      }
      _showMsg('Recordatorio creado.');
    } catch (e) {
      _showMsg('Error al crear recordatorio: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loadingAction = false);
    }
  }

  Future<void> _registerQuickTx() async {
    setState(() => _loadingAction = true);
    try {
      await supabase.from('transactions').insert({
        'type': _quickType == TransactionType.income ? 'income' : 'expense',
        'amount_gs': _quickAmount,
        'description': _quickType == TransactionType.income ? 'Cobro rápido' : 'Gasto rápido',
        'device_recorded_at': DateTime.now().toUtc().toIso8601String(),
        'device_timezone': 'America/Asuncion',
        'created_by': supabase.auth.currentUser?.id,
      });
      _refreshFinances();
      _showMsg(_quickType == TransactionType.income ? 'Cobro registrado.' : 'Gasto registrado.');
    } catch (e) {
      _showMsg('Error al guardar movimiento: $e', isError: true);
    } finally {
      if (mounted) setState(() { _loadingAction = false; _showQuickTx = false; _quickAmount = 0; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final todayAsync = ref.watch(todayAppointmentsProvider);
    final remindersAsync = ref.watch(pendingRemindersProvider);
    final debtsAsync = ref.watch(activeDebtsProvider);

    final today = todayAsync.valueOrNull ?? [];
    final reminders = remindersAsync.valueOrNull ?? [];
    final debts = debtsAsync.valueOrNull ?? [];
    final totalPorCobrar = reminders.fold(0, (s, r) => s + r.amountGs);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Header
              Text('Inicio', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              Text(formatDate(DateTime.now()), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              const SizedBox(height: 12),

              // KPI card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.carbonSoft.withAlpha(240),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.gold.withAlpha(90)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('RESUMEN DE HOY', style: TextStyle(color: AppColors.goldSoft, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
                  const SizedBox(height: 6),
                  Text('${today.length} turno${today.length == 1 ? '' : 's'} · ${reminders.length} por cobrar · ${formatGs(totalPorCobrar)}',
                      style: const TextStyle(color: AppColors.ivory, fontSize: 15, fontWeight: FontWeight.w600)),
                ]),
              ),
              const SizedBox(height: 12),

              // Acciones rápidas
              Row(children: [
                _QuickBtn(icon: Icons.add_circle_outline, label: 'Agendar Turno', color: AppColors.gold, onTap: () => context.go('/agenda')),
                const SizedBox(width: 8),
                _QuickBtn(icon: Icons.payments_outlined, label: 'Cobro Rápido', color: AppColors.income, onTap: () => setState(() { _quickType = TransactionType.income; _showQuickTx = true; })),
                const SizedBox(width: 8),
                _QuickBtn(icon: Icons.arrow_downward, label: 'Nuevo Gasto', color: AppColors.expense, onTap: () => setState(() { _quickType = TransactionType.expense; _showQuickTx = true; })),
              ]),
              const SizedBox(height: 20),

              // Turnos de hoy
              _SectionHeader(title: 'Turnos de Hoy'),
              ...today.map((a) => _AppointmentCard(
                appt: a,
                onFinish: () => setState(() { _finishing = a; _finishAmount = a.totalAmountGs; }),
              )),
              if (today.isEmpty) const _EmptyState(text: 'Sin turnos para hoy.'),
              const SizedBox(height: 20),

              // Recordatorios
              _SectionHeader(
                title: 'Recordatorios de Pago',
                action: '+ Nuevo',
                onAction: () {
                  ref.invalidate(agendaClientsProvider);
                  setState(() => _showNewReminder = true);
                },
              ),
              ...reminders.map((r) => _ReminderCard(
                reminder: r,
                onCobrar: () => setState(() { _payingReminder = r; }),
                onDebt: () => _convertToDebt(r.id),
              )),
              if (reminders.isEmpty) const _EmptyState(text: 'Sin recordatorios pendientes.'),
              const SizedBox(height: 20),

              // Deudas
              _SectionHeader(title: 'Deudas Activas'),
              ...debts.map((d) => _DebtCard(
                debt: d,
                onAbono: () => setState(() { _payingDebt = d; _payAmount = 0; }),
              )),
              if (debts.isEmpty) const _EmptyState(text: 'Sin deudas activas.'),
            ],
          ),
        ),
      ),

      // Modales como bottom sheets
      bottomSheet: _buildBottomSheet(),
    );
  }

  Widget? _buildBottomSheet() {
    if (_finishing != null) return _FinishModal(
      appt: _finishing!,
      initialAmount: _finishAmount,
      loading: _loadingAction,
      onAmountChanged: (v) => setState(() => _finishAmount = v),
      onOption: (status) => _completeAppointment(_finishing!.id, status, _finishAmount),
      onClose: () => setState(() => _finishing = null),
    );

    if (_payingReminder != null) return _SimpleModal(
      title: 'Recordatorio: ${_payingReminder!.client?.displayName ?? ''}',
      subtitle: formatGs(_payingReminder!.amountGs),
      loading: _loadingAction,
      onClose: () => setState(() => _payingReminder = null),
      actions: [
        _ModalAction(label: 'Cobrar', color: AppColors.income, onTap: () => _settleReminder(_payingReminder!.id)),
        _ModalAction(label: 'Pasar a Deuda', color: AppColors.expense, onTap: () => _convertToDebt(_payingReminder!.id)),
      ],
    );

    if (_payingDebt != null) return _AmountModal(
      title: 'Abono: ${_payingDebt!.client?.displayName ?? ''}',
      subtitle: 'Pendiente ${formatGs(_payingDebt!.remainingAmountGs)}',
      amount: _payAmount,
      loading: _loadingAction,
      onAmountChanged: (v) => setState(() => _payAmount = v),
      onConfirm: () => _applyDebtPayment(_payingDebt!.id, _payAmount),
      onClose: () => setState(() => _payingDebt = null),
      confirmLabel: 'Aplicar abono',
    );

    if (_showNewReminder) {
      final clients = ref.watch(agendaClientsProvider).valueOrNull ?? [];
      return _ModalShell(
        title: 'Nuevo recordatorio',
        onClose: () => setState(() {
          _showNewReminder = false;
          _reminderClientId = '';
          _reminderAmount = 0;
          _noteCtrl.clear();
        }),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _reminderClientId.isEmpty ? null : _reminderClientId,
                decoration: const InputDecoration(labelText: 'Clienta'),
                items: clients
                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.displayName)))
                    .toList(),
                onChanged: (v) => setState(() => _reminderClientId = v ?? ''),
              ),
              const SizedBox(height: 8),
              GsInput(value: _reminderAmount, onChanged: (v) => setState(() => _reminderAmount = v)),
              const SizedBox(height: 8),
              TextField(controller: _noteCtrl, decoration: const InputDecoration(labelText: 'Nota (opcional)')),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _reminderClientId.isNotEmpty && _reminderAmount > 0 && !_loadingAction
                      ? _createReminder
                      : null,
                  child: _loadingAction
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Guardar'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_showQuickTx) return _AmountModal(
      title: _quickType == TransactionType.income ? 'Cobro rápido' : 'Nuevo gasto',
      subtitle: 'Se guardará con la hora exacta del dispositivo.',
      amount: _quickAmount,
      loading: _loadingAction,
      onAmountChanged: (v) => setState(() => _quickAmount = v),
      onConfirm: _registerQuickTx,
      onClose: () => setState(() { _showQuickTx = false; _quickAmount = 0; }),
      confirmLabel: 'Guardar',
    );

    return null;
  }
}

// ─── Widgets locales ───────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const _SectionHeader({required this.title, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark)),
        if (action != null) TextButton(onPressed: onAction, child: Text(action!, style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w600))),
      ],
    ),
  );
}

class _EmptyState extends StatelessWidget {
  final String text;
  const _EmptyState({required this.text});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(text, style: const TextStyle(color: AppColors.textMuted), textAlign: TextAlign.center),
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
    child: GestureDetector(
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
            Text(appt.client?.displayName ?? 'Clienta', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            Text('${formatTime(appt.startsAt)} · ${formatGs(appt.totalAmountGs)}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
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
        Text(reminder.client?.displayName ?? 'Clienta', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        Text('${formatGs(reminder.amountGs)}${reminder.note != null ? ' · ${reminder.note}' : ''}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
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
            Text(debt.client?.displayName ?? 'Clienta', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            Text('Pendiente ${formatGs(debt.remainingAmountGs)} de ${formatGs(debt.originalAmountGs)} · cada ${debt.reminderIntervalDays} días',
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ])),
          StatusBadge.debt(debt.status),
        ]),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: ElevatedButton(onPressed: onAbono, child: const Text('Registrar Abono'))),
      ]),
    ),
  );
}

class _FinishModal extends StatelessWidget {
  final Appointment appt;
  final int initialAmount;
  final bool loading;
  final ValueChanged<int> onAmountChanged;
  final ValueChanged<String> onOption;
  final VoidCallback onClose;
  const _FinishModal({required this.appt, required this.initialAmount, required this.loading, required this.onAmountChanged, required this.onOption, required this.onClose});

  @override
  Widget build(BuildContext context) => _ModalShell(
    title: 'Finalizar: ${appt.client?.displayName ?? ''}',
    onClose: onClose,
    child: Column(children: [
      GsInput(value: initialAmount, onChanged: onAmountChanged, autoFocus: true),
      if (initialAmount <= 0) const Text('Ingresá el monto cobrado en Gs.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
      const SizedBox(height: 8),
      SizedBox(width: double.infinity, child: ElevatedButton(
        onPressed: initialAmount > 0 && !loading ? () => onOption('paid') : null,
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.income),
        child: const Text('Pagó total'),
      )),
      const SizedBox(height: 6),
      SizedBox(width: double.infinity, child: ElevatedButton(
        onPressed: initialAmount > 0 && !loading ? () => onOption('reminder') : null,
        child: const Text('Paga después'),
      )),
      const SizedBox(height: 6),
      SizedBox(width: double.infinity, child: ElevatedButton(
        onPressed: initialAmount > 0 && !loading ? () => onOption('debt') : null,
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.expense),
        child: const Text('No pagó (Deuda)'),
      )),
    ]),
  );
}

class _AmountModal extends StatelessWidget {
  final String title;
  final String subtitle;
  final int amount;
  final bool loading;
  final ValueChanged<int> onAmountChanged;
  final VoidCallback onConfirm;
  final VoidCallback onClose;
  final String confirmLabel;
  const _AmountModal({required this.title, required this.subtitle, required this.amount, required this.loading, required this.onAmountChanged, required this.onConfirm, required this.onClose, required this.confirmLabel});

  @override
  Widget build(BuildContext context) => _ModalShell(
    title: title,
    onClose: onClose,
    child: Column(children: [
      Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      const SizedBox(height: 8),
      GsInput(value: amount, onChanged: onAmountChanged, autoFocus: true),
      const SizedBox(height: 8),
      SizedBox(width: double.infinity, child: ElevatedButton(
        onPressed: amount > 0 && !loading ? onConfirm : null,
        child: loading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(confirmLabel),
      )),
    ]),
  );
}

class _SimpleModal extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool loading;
  final VoidCallback onClose;
  final List<_ModalAction> actions;
  const _SimpleModal({required this.title, required this.subtitle, required this.loading, required this.onClose, required this.actions});

  @override
  Widget build(BuildContext context) => _ModalShell(
    title: title,
    onClose: onClose,
    child: Column(children: [
      Text(subtitle, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
      const SizedBox(height: 12),
      Row(children: actions.map((a) => Expanded(child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ElevatedButton(
          onPressed: loading ? null : a.onTap,
          style: ElevatedButton.styleFrom(backgroundColor: a.color),
          child: Text(a.label),
        ),
      ))).toList()),
    ]),
  );
}

class _ModalAction {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ModalAction({required this.label, required this.color, required this.onTap});
}

class _ModalShell extends StatelessWidget {
  final String title;
  final VoidCallback onClose;
  final Widget child;
  const _ModalShell({required this.title, required this.onClose, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
    decoration: const BoxDecoration(
      color: AppColors.carbonSoft,
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      border: Border(top: BorderSide(color: AppColors.borderSubtle)),
    ),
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
