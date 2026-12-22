import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/models.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/app_section_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/glass.dart';
import '../../../core/widgets/gs_input.dart';
import '../../../core/widgets/money_text.dart';

// ─── Providers ────────────────────────────────────────────────────────────

final _selectedMonthProvider = StateProvider<DateTime>((_) {
  final n = DateTime.now();
  return DateTime(n.year, n.month);
});

final _finanzasCategoriesProvider = FutureProvider<List<ExpenseCategory>>((ref) async {
  final res = await supabase
      .from('expense_categories')
      .select()
      .eq('is_active', true)
      .order('is_default', ascending: false);
  return (res as List).map((e) => ExpenseCategory.fromMap(e as Map<String, dynamic>)).toList();
});

final finAccountsProvider = FutureProvider<List<FinAccount>>((ref) async {
  final res = await supabase.from('fin_accounts').select().eq('is_active', true).order('type');
  return (res as List).map((e) => FinAccount.fromMap(e as Map<String, dynamic>)).toList();
});

final _finNotesProvider = FutureProvider.family<List<FinNote>, DateTime>((ref, month) async {
  final from = DateTime(month.year, month.month);
  final to = DateTime(month.year, month.month + 1);
  final res = await supabase
      .from('fin_notes')
      .select()
      .gte('date', from.toIso8601String().substring(0, 10))
      .lt('date', to.toIso8601String().substring(0, 10))
      .order('pinned', ascending: false)
      .order('date', ascending: false);
  return (res as List).map((e) => FinNote.fromMap(e as Map<String, dynamic>)).toList();
});

final monthTransactionsProvider = FutureProvider.family<List<Transaction>, DateTime>((ref, month) async {
  final from = DateTime(month.year, month.month);
  final to = DateTime(month.year, month.month + 1);
  final res = await supabase
      .from('transactions')
      .select('*, expense_categories(name, id), fin_accounts!account_id(id,name,type,balance_gs), fin_accounts_to:fin_accounts!to_account_id(id,name,type,balance_gs)')
      .gte('device_recorded_at', from.toUtc().toIso8601String())
      .lt('device_recorded_at', to.toUtc().toIso8601String())
      .order('device_recorded_at', ascending: false);
  return (res as List).map((e) => Transaction.fromMap(e as Map<String, dynamic>)).toList();
});

final _salonServicesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await supabase.from('services').select('id, name, price_gs').eq('is_active', true).order('name');
  return (res as List).cast<Map<String, dynamic>>();
});

// ─── Pantalla principal ───────────────────────────────────────────────────

enum _FinTab { diario, calendario, mensual, total, nota }

class FinanzasScreen extends ConsumerStatefulWidget {
  const FinanzasScreen({super.key});
  @override
  ConsumerState<FinanzasScreen> createState() => _FinanzasScreenState();
}

class _FinanzasScreenState extends ConsumerState<FinanzasScreen> {
  _FinTab _tab = _FinTab.diario;
  TransactionType? _filterType;

  void _refresh() {
    final month = ref.read(_selectedMonthProvider);
    ref.invalidate(monthTransactionsProvider(month));
    ref.invalidate(_finNotesProvider(month));
    ref.invalidate(finAccountsProvider);
  }

  void _prevMonth() {
    final m = ref.read(_selectedMonthProvider);
    ref.read(_selectedMonthProvider.notifier).state = DateTime(m.year, m.month - 1);
  }

  void _nextMonth() {
    final m = ref.read(_selectedMonthProvider);
    ref.read(_selectedMonthProvider.notifier).state = DateTime(m.year, m.month + 1);
  }

  String _monthLabel(DateTime m) {
    const meses = ['ene.','feb.','mar.','abr.','may.','jun.','jul.','ago.','sep.','oct.','nov.','dic.'];
    return '${meses[m.month - 1]} ${m.year}';
  }

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(_selectedMonthProvider);
    final txAsync = ref.watch(monthTransactionsProvider(month));
    final txs = txAsync.valueOrNull ?? [];

    final totalIncome = txs.where((t) => t.type == TransactionType.income).fold<int>(0, (s, t) => s + t.amountGs);
    final totalExpense = txs.where((t) => t.type == TransactionType.expense).fold<int>(0, (s, t) => s + t.amountGs);
    final balance = totalIncome - totalExpense;
    final filteredTxs = _filterType == null ? txs : txs.where((t) => t.type == _filterType).toList();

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
                // Título + controles de mes
                Row(children: [
                  const Text('Finanzas', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ivory, letterSpacing: -0.4)),
                  const Spacer(),
                  IconButton(onPressed: _prevMonth, icon: const Icon(Icons.chevron_left, color: AppColors.ivory), visualDensity: VisualDensity.compact),
                  PressableScale(
                    onTap: () {},
                    child: Text(_monthLabel(month), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.goldSoft)),
                  ),
                  IconButton(onPressed: _nextMonth, icon: const Icon(Icons.chevron_right, color: AppColors.ivory), visualDensity: VisualDensity.compact),
                  IconButton(onPressed: () => _showAddSheet(context), icon: const Icon(Icons.add_rounded, color: AppColors.ivory), visualDensity: VisualDensity.compact),
                  IconButton(
                    onPressed: () => _showFilterSheet(context),
                    icon: Icon(Icons.filter_alt_outlined, color: _filterType != null ? AppColors.gold : AppColors.ivory),
                    visualDensity: VisualDensity.compact,
                  ),
                ]),
                const SizedBox(height: 10),
                // KPIs
                AppSectionCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  margin: EdgeInsets.zero,
                  child: Row(children: [
                    _KpiCell(label: 'Ingresos', value: formatGs(totalIncome), color: AppColors.income),
                    _KpiDivider(),
                    _KpiCell(label: 'Gastos', value: formatGs(totalExpense), color: AppColors.expense),
                    _KpiDivider(),
                    _KpiCell(label: 'Balance', value: formatGs(balance), color: balance >= 0 ? AppColors.goldSoft : AppColors.expense),
                  ]),
                ),
                const SizedBox(height: 10),
                // Tabs
                Row(children: _FinTab.values.map((t) {
                  final label = switch (t) {
                    _FinTab.diario => 'Diario',
                    _FinTab.calendario => 'Calendario',
                    _FinTab.mensual => 'Mensual',
                    _FinTab.total => 'Total',
                    _FinTab.nota => 'Nota',
                  };
                  final sel = _tab == t;
                  return Expanded(child: PressableScale(
                    onTap: () => setState(() => _tab = t),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: sel ? AppColors.gold : AppColors.borderSubtle, width: sel ? 2 : 1)),
                      ),
                      child: Text(label, textAlign: TextAlign.center, style: TextStyle(
                        fontSize: 12,
                        fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
                        color: sel ? AppColors.goldSoft : AppColors.textMuted,
                      )),
                    ),
                  ));
                }).toList()),
              ]),
            ),
            const SizedBox(height: 4),

            // ── Contenido ────────────────────────────────────────────────
            Expanded(
              child: RefreshIndicator(
                color: AppColors.gold,
                backgroundColor: AppColors.carbonSoft,
                onRefresh: () async => _refresh(),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: KeyedSubtree(
                    key: ValueKey(_tab),
                    child: switch (_tab) {
                      _FinTab.diario     => _DiarioTab(txs: filteredTxs),
                      _FinTab.calendario => _CalendarioTab(txs: filteredTxs, month: month),
                      _FinTab.mensual    => _MensualTab(month: month),
                      _FinTab.total      => _TotalTab(txs: filteredTxs, month: month),
                      _FinTab.nota       => _NotaTab(month: month, onRefresh: _refresh),
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddTransactionSheet(onSaved: _refresh),
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => GlassSheet(
        radius: 20,
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Filtrar por tipo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ivory)),
          const SizedBox(height: 12),
          ...[
            (null, 'Todos'),
            (TransactionType.income, 'Solo ingresos'),
            (TransactionType.expense, 'Solo gastos'),
            (TransactionType.transfer, 'Solo transferencias'),
          ].map((item) => ListTile(
            dense: true,
            title: Text(item.$2, style: const TextStyle(color: AppColors.ivory)),
            leading: Radio<TransactionType?>(
              value: item.$1,
              groupValue: _filterType,
              activeColor: AppColors.gold,
              onChanged: (v) { setState(() => _filterType = v); Navigator.pop(context); },
            ),
            onTap: () { setState(() => _filterType = item.$1); Navigator.pop(context); },
          )),
        ]),
      ),
    );
  }
}

// ─── Widgets de KPI (reutilizados en home también) ────────────────────────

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

// ─── Tab: Diario ──────────────────────────────────────────────────────────

class _DiarioTab extends StatelessWidget {
  final List<Transaction> txs;
  const _DiarioTab({required this.txs});

  @override
  Widget build(BuildContext context) {
    if (txs.isEmpty) return const EmptyStateView(icon: Icons.bar_chart_outlined, title: 'Sin movimientos', message: 'No hay registros para este mes.');

    final Map<String, List<Transaction>> byDay = {};
    for (final t in txs) {
      byDay.putIfAbsent(formatDate(t.deviceRecordedAt), () => []).add(t);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: byDay.entries.map((e) {
        final dayTxs = e.value;
        final dayIncome  = dayTxs.where((t) => t.type == TransactionType.income).fold<int>(0, (s, t) => s + t.amountGs);
        final dayExpense = dayTxs.where((t) => t.type == TransactionType.expense).fold<int>(0, (s, t) => s + t.amountGs);
        final dt = dayTxs.first.deviceRecordedAt.toLocal();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: AppColors.gold.withAlpha(40), borderRadius: BorderRadius.circular(6)),
                child: Text('${dt.day}', style: const TextStyle(color: AppColors.goldSoft, fontWeight: FontWeight.w700, fontSize: 14)),
              ),
              const SizedBox(width: 8),
              Text(_diaCorto(dt), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              Text('  ${dt.month}/${dt.year}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              const Spacer(),
              if (dayIncome > 0) MoneyText(dayIncome, variant: MoneyVariant.income, fontSize: 12),
              if (dayIncome > 0 && dayExpense > 0) const SizedBox(width: 8),
              if (dayExpense > 0) MoneyText(dayExpense, variant: MoneyVariant.expense, fontSize: 12),
            ]),
          ),
          ...dayTxs.map((t) => _TxRow(tx: t)),
          const Divider(height: 1),
        ]);
      }).toList(),
    );
  }

  static String _diaCorto(DateTime d) => switch (d.weekday) {
    1 => 'lun', 2 => 'mar', 3 => 'mié', 4 => 'jue',
    5 => 'vie', 6 => 'sáb', _ => 'dom',
  };
}

class _TxRow extends StatelessWidget {
  final Transaction tx;
  const _TxRow({required this.tx});

  @override
  Widget build(BuildContext context) {
    final isIncome   = tx.type == TransactionType.income;
    final isTransfer = tx.type == TransactionType.transfer;
    final variant    = isIncome ? MoneyVariant.income : isTransfer ? MoneyVariant.neutral : MoneyVariant.expense;
    final label = tx.category?.name ?? tx.description ?? (isIncome ? 'Ingreso' : isTransfer ? 'Transferencia' : 'Gasto');
    final sub   = isTransfer ? '${tx.account?.name ?? ''} → ${tx.toAccount?.name ?? ''}' : tx.account?.name ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: (isIncome ? AppColors.income : isTransfer ? AppColors.textMuted : AppColors.expense).withAlpha(28),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isIncome ? Icons.arrow_upward_rounded : isTransfer ? Icons.swap_horiz_rounded : Icons.arrow_downward_rounded,
            size: 18,
            color: isIncome ? AppColors.income : isTransfer ? AppColors.textMuted : AppColors.expense,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: AppColors.ivory, fontSize: 14, fontWeight: FontWeight.w500)),
          if (sub.isNotEmpty) Text(sub, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
        ])),
        MoneyText(tx.amountGs, variant: variant, fontSize: 14),
      ]),
    );
  }
}

// ─── Tab: Calendario ─────────────────────────────────────────────────────

class _CalendarioTab extends StatelessWidget {
  final List<Transaction> txs;
  final DateTime month;
  const _CalendarioTab({required this.txs, required this.month});

  @override
  Widget build(BuildContext context) {
    final Map<int, ({int income, int expense})> byDay = {};
    for (final t in txs) {
      final d = t.deviceRecordedAt.toLocal().day;
      final cur = byDay[d] ?? (income: 0, expense: 0);
      byDay[d] = t.type == TransactionType.income
          ? (income: cur.income + t.amountGs, expense: cur.expense)
          : (income: cur.income, expense: cur.expense + t.amountGs);
    }

    final firstWeekday = DateTime(month.year, month.month, 1).weekday % 7;
    final daysInMonth  = DateTime(month.year, month.month + 1, 0).day;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: ['Dom','Lun','Mar','Mié','Jue','Vie','Sáb']
              .map((d) => SizedBox(width: 44, child: Text(d, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 11))))
              .toList(),
        ),
      ),
      Expanded(
        child: GridView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, childAspectRatio: 0.75),
          itemCount: firstWeekday + daysInMonth,
          itemBuilder: (_, i) {
            if (i < firstWeekday) return const SizedBox.shrink();
            final day  = i - firstWeekday + 1;
            final data = byDay[day];
            final isSun = DateTime(month.year, month.month, day).weekday == 7;
            return Container(
              margin: const EdgeInsets.all(1),
              decoration: BoxDecoration(
                color: AppColors.carbonSoft.withAlpha(180),
                border: Border.all(color: AppColors.borderSubtle),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.all(3),
                  child: Text('$day', style: TextStyle(fontSize: 11, color: isSun ? AppColors.expense : AppColors.ivory, fontWeight: FontWeight.w600)),
                ),
                if (data != null && data.income > 0)
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: Text('+${_compact(data.income)}', style: const TextStyle(fontSize: 8, color: AppColors.income))),
                if (data != null && data.expense > 0)
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: Text('-${_compact(data.expense)}', style: const TextStyle(fontSize: 8, color: AppColors.expense))),
              ]),
            );
          },
        ),
      ),
    ]);
  }

  static String _compact(int v) => v >= 1000000 ? '${(v/1000000).toStringAsFixed(1)}M' : v >= 1000 ? '${(v/1000).toStringAsFixed(0)}K' : '$v';
}

// ─── Tab: Mensual ─────────────────────────────────────────────────────────

class _MensualTab extends ConsumerWidget {
  final DateTime month;
  const _MensualTab({required this.month});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final months = List.generate(12, (i) => DateTime(month.year, month.month - i));
    const meses = ['Ene','Feb','Mar','Abr','May','Jun','Jul','Ago','Sep','Oct','Nov','Dic'];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: months.length,
      itemBuilder: (_, i) {
        final m   = months[i];
        final txs = ref.watch(monthTransactionsProvider(m)).valueOrNull ?? [];
        final inc = txs.where((t) => t.type == TransactionType.income).fold<int>(0, (s, t) => s + t.amountGs);
        final exp = txs.where((t) => t.type == TransactionType.expense).fold<int>(0, (s, t) => s + t.amountGs);
        return AppSectionCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          margin: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            Expanded(child: Text('${meses[m.month - 1]} ${m.year}', style: const TextStyle(color: AppColors.ivory, fontWeight: FontWeight.w500))),
            if (inc > 0) MoneyText(inc, variant: MoneyVariant.income, fontSize: 13),
            if (inc > 0 && exp > 0) const SizedBox(width: 12),
            if (exp > 0) MoneyText(exp, variant: MoneyVariant.expense, fontSize: 13),
          ]),
        );
      },
    );
  }
}

// ─── Tab: Total ───────────────────────────────────────────────────────────

class _TotalTab extends ConsumerWidget {
  final List<Transaction> txs;
  final DateTime month;
  const _TotalTab({required this.txs, required this.month});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts    = ref.watch(finAccountsProvider).valueOrNull ?? [];
    final totalCapital = accounts.where((a) => a.type != AccountType.card).fold<int>(0, (s, a) => s + a.balanceGs);
    final totalDebt    = accounts.where((a) => a.type == AccountType.card).fold<int>(0, (s, a) => s + a.balanceGs);

    final byCat = <String, int>{};
    for (final t in txs.where((t) => t.type == TransactionType.expense)) {
      final k = t.category?.name ?? 'Sin categoría';
      byCat[k] = (byCat[k] ?? 0) + t.amountGs;
    }
    final breakdown = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final totalExp = breakdown.fold<int>(0, (s, e) => s + e.value);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Text('Cuentas', style: TextStyle(color: AppColors.ivory, fontWeight: FontWeight.w700, fontSize: 15)),
        const SizedBox(height: 8),
        AppSectionCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            ...accounts.map((a) => ListTile(
              dense: true,
              title: Text('${a.icon} ${a.name}', style: const TextStyle(color: AppColors.ivory)),
              trailing: a.type == AccountType.card
                  ? Text('A pagar: ${formatGs(a.balanceGs)}', style: const TextStyle(color: AppColors.expense, fontSize: 12))
                  : MoneyText(a.balanceGs, variant: MoneyVariant.income, fontSize: 13),
            )),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                const Expanded(child: Text('Capital', style: TextStyle(color: AppColors.textMuted))),
                MoneyText(totalCapital, variant: MoneyVariant.income),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(children: [
                const Expanded(child: Text('A deber', style: TextStyle(color: AppColors.textMuted))),
                MoneyText(totalDebt, variant: MoneyVariant.expense),
              ]),
            ),
          ]),
        ),
        if (breakdown.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('Gastos por categoría', style: TextStyle(color: AppColors.ivory, fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 8),
          ...breakdown.map((e) => AppSectionCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            margin: const EdgeInsets.only(bottom: 4),
            child: Row(children: [
              Expanded(child: Text(e.key, style: const TextStyle(color: AppColors.ivory, fontWeight: FontWeight.w500))),
              Text('${formatGs(e.value)}  ${totalExp > 0 ? ((e.value / totalExp) * 100).round() : 0}%', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ]),
          )),
        ],
        const SizedBox(height: 12),
        const Text('Los recordatorios y deudas no suman al Balance Neto.', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
      ],
    );
  }
}

// ─── Tab: Nota ────────────────────────────────────────────────────────────

class _NotaTab extends ConsumerStatefulWidget {
  final DateTime month;
  final VoidCallback onRefresh;
  const _NotaTab({required this.month, required this.onRefresh});
  @override
  ConsumerState<_NotaTab> createState() => _NotaTabState();
}

class _NotaTabState extends ConsumerState<_NotaTab> {
  void _addNote() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NoteSheet(onSaved: widget.onRefresh),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(_finNotesProvider(widget.month)).valueOrNull ?? [];

    return Stack(children: [
      notes.isEmpty
          ? const EmptyStateView(icon: Icons.note_outlined, title: 'Sin notas', message: 'Creá tu primera nota para este mes.')
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
              children: notes.map((n) => AppSectionCard(
                margin: const EdgeInsets.only(bottom: 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.gold.withAlpha(40), borderRadius: BorderRadius.circular(6)),
                      child: Text(n.date.toString().substring(0, 10), style: const TextStyle(color: AppColors.goldSoft, fontSize: 11)),
                    ),
                    if (n.title != null) ...[
                      const SizedBox(width: 8),
                      Expanded(child: Text(n.title!, style: const TextStyle(color: AppColors.ivory, fontWeight: FontWeight.w700))),
                    ],
                  ]),
                  if (n.body != null) ...[
                    const SizedBox(height: 6),
                    Text(n.body!, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                  ],
                ]),
              )).toList(),
            ),
      Positioned(
        bottom: 24, right: 24,
        child: PressableScale(
          onTap: _addNote,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.carbonSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: const Icon(Icons.note_add_outlined, color: AppColors.goldSoft, size: 24),
          ),
        ),
      ),
    ]);
  }
}

// ─── Sheet: agregar transacción ───────────────────────────────────────────

class _AddTransactionSheet extends ConsumerStatefulWidget {
  final VoidCallback onSaved;
  const _AddTransactionSheet({required this.onSaved});
  @override
  ConsumerState<_AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<_AddTransactionSheet> {
  TransactionType _type = TransactionType.expense;
  int _amount = 0;
  String? _categoryId;
  String? _accountId;
  String? _toAccountId;
  String? _selectedServiceId;
  bool _customIncome = false;
  final _customIncomeCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _newCatCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  bool _saving = false;
  bool _savingCat = false;

  @override
  void dispose() { _customIncomeCtrl.dispose(); _noteCtrl.dispose(); _newCatCtrl.dispose(); super.dispose(); }

  String? _validate() {
    if (_amount <= 0) return 'Ingresá un monto válido.';
    if (_accountId == null) return 'Elegí una cuenta.';
    if (_type == TransactionType.transfer && _toAccountId == null) return 'Elegí la cuenta de destino.';
    if (_type == TransactionType.transfer && _accountId == _toAccountId) return 'La cuenta origen y destino no pueden ser la misma.';
    return null;
  }

  Future<void> _save() async {
    final err = _validate();
    if (err != null) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err))); return; }
    setState(() => _saving = true);
    try {
      String? desc = _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim();
      if (_type == TransactionType.income && _customIncome && _customIncomeCtrl.text.trim().isNotEmpty) {
        desc = _customIncomeCtrl.text.trim();
      }
      await supabase.from('transactions').insert({
        'type': switch (_type) {
          TransactionType.income => 'income',
          TransactionType.expense => 'expense',
          TransactionType.transfer => 'transfer',
        },
        'amount_gs': _amount,
        'category_id': _type == TransactionType.transfer ? null : _categoryId,
        'account_id': _accountId,
        'to_account_id': _type == TransactionType.transfer ? _toAccountId : null,
        'description': desc,
        'device_recorded_at': _date.toUtc().toIso8601String(),
        'device_timezone': 'America/Asuncion',
      });
      widget.onSaved();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addCategory() async {
    final name = _newCatCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _savingCat = true);
    try {
      await supabase.from('expense_categories').insert({'name': name, 'is_default': false});
      _newCatCtrl.clear();
      ref.invalidate(_finanzasCategoriesProvider);
    } finally {
      if (mounted) setState(() => _savingCat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats     = ref.watch(_finanzasCategoriesProvider).valueOrNull ?? [];
    final accounts = ref.watch(finAccountsProvider).valueOrNull ?? [];
    final services = ref.watch(_salonServicesProvider).valueOrNull ?? [];

    return GlassSheet(
      padding: EdgeInsets.fromLTRB(0, 0, 0, MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Center(child: Container(
          margin: const EdgeInsets.only(top: 10, bottom: 4),
          width: 36, height: 4,
          decoration: BoxDecoration(color: AppColors.textMuted.withAlpha(100), borderRadius: BorderRadius.circular(2)),
        )),
        Row(children: [
          _TypeBtn(label: 'Ingreso', selected: _type == TransactionType.income, color: AppColors.income,
            onTap: () => setState(() { _type = TransactionType.income; _selectedServiceId = null; _customIncome = false; })),
          _TypeBtn(label: 'Gasto', selected: _type == TransactionType.expense, color: AppColors.expense,
            onTap: () => setState(() => _type = TransactionType.expense)),
          _TypeBtn(label: 'Transferencia', selected: _type == TransactionType.transfer, color: AppColors.textMuted,
            onTap: () => setState(() => _type = TransactionType.transfer)),
        ]),
        Flexible(child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // Fecha
            PressableScale(
              onTap: () async {
                final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime(2030));
                if (d != null) setState(() => _date = DateTime(d.year, d.month, d.day, _date.hour, _date.minute));
              },
              child: Row(children: [
                const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textMuted),
                const SizedBox(width: 6),
                Text(formatDate(_date), style: const TextStyle(color: AppColors.ivory, fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(width: 8),
                Text(formatTime(_date), style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
              ]),
            ),
            const SizedBox(height: 14),

            GsInput(value: _amount, onChanged: (v) => setState(() => _amount = v), autoFocus: true),
            const SizedBox(height: 16),

            // Ingresos
            if (_type == TransactionType.income) ...[
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Servicio del salón', style: TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                GestureDetector(
                  onTap: () => setState(() { _customIncome = !_customIncome; _selectedServiceId = null; }),
                  child: Text(_customIncome ? '← Elegir servicio' : '+ Personalizado', style: const TextStyle(color: AppColors.gold, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ]),
              const SizedBox(height: 8),
              if (!_customIncome)
                services.isEmpty
                    ? AppSectionCard(
                        padding: const EdgeInsets.all(12),
                        child: const Row(children: [
                          Icon(Icons.info_outline, color: AppColors.textMuted, size: 16),
                          SizedBox(width: 8),
                          Expanded(child: Text('Agregá servicios en la sección Servicios para verlos acá.', style: TextStyle(color: AppColors.textMuted, fontSize: 12))),
                        ]),
                      )
                    : SizedBox(
                        height: 72,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: services.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final s = services[i];
                            final sel = _selectedServiceId == s['id'];
                            return PressableScale(
                              onTap: () => setState(() { _selectedServiceId = sel ? null : s['id'] as String; if (!sel) _amount = s['price_gs'] as int; }),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: 110,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: sel ? AppColors.gold : AppColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: sel ? AppColors.goldSoft : AppColors.borderSubtle),
                                ),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                                  Text(s['name'] as String, style: TextStyle(color: sel ? AppColors.bgDeep : AppColors.ivory, fontSize: 12, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 2),
                                  Text(formatGs(s['price_gs'] as int), style: TextStyle(color: sel ? AppColors.bgDeep.withAlpha(190) : AppColors.textMuted, fontSize: 11)),
                                ]),
                              ),
                            );
                          },
                        ),
                      )
              else
                TextField(controller: _customIncomeCtrl, decoration: const InputDecoration(labelText: 'Descripción del ingreso', isDense: true)),
              const SizedBox(height: 16),
            ],

            // Gastos
            if (_type == TransactionType.expense) ...[
              const Text('Categoría', style: TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 6, crossAxisSpacing: 6, childAspectRatio: 3.2),
                itemCount: cats.length,
                itemBuilder: (_, i) {
                  final c = cats[i];
                  final sel = _categoryId == c.id;
                  return PressableScale(
                    onTap: () => setState(() => _categoryId = sel ? null : c.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.gold : AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: sel ? AppColors.goldSoft : AppColors.borderSubtle),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      child: Text(c.name, style: TextStyle(fontSize: 12, color: sel ? AppColors.bgDeep : AppColors.ivory, fontWeight: sel ? FontWeight.w700 : FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(controller: _newCatCtrl, decoration: const InputDecoration(labelText: 'Nueva categoría', isDense: true))),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _savingCat ? null : _addCategory,
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                  child: _savingCat ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('+ Cat.'),
                ),
              ]),
              const SizedBox(height: 16),
            ],

            // Cuenta
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Cuenta', style: TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
              if (_accountId == null) const Text('* Obligatorio', style: TextStyle(color: AppColors.expense, fontSize: 10)),
            ]),
            const SizedBox(height: 8),
            Row(children: accounts.map((a) {
              final sel = _accountId == a.id;
              return Expanded(child: PressableScale(
                onTap: () => setState(() => _accountId = sel ? null : a.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: sel ? AppColors.gold : AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: sel ? AppColors.goldSoft : AppColors.borderSubtle),
                  ),
                  child: Column(children: [
                    Text(a.icon, style: const TextStyle(fontSize: 20)),
                    const SizedBox(height: 2),
                    Text(a.name, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: sel ? AppColors.bgDeep : AppColors.ivory)),
                  ]),
                ),
              ));
            }).toList()),

            // Transferencia destino
            if (_type == TransactionType.transfer) ...[
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('A cuenta', style: TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                if (_toAccountId == null) const Text('* Obligatorio', style: TextStyle(color: AppColors.expense, fontSize: 10)),
              ]),
              const SizedBox(height: 8),
              Row(children: accounts.map((a) {
                final sel = _toAccountId == a.id;
                return Expanded(child: PressableScale(
                  onTap: () => setState(() => _toAccountId = sel ? null : a.id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: sel ? AppColors.gold : AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: sel ? AppColors.goldSoft : AppColors.borderSubtle),
                    ),
                    child: Column(children: [
                      Text(a.icon, style: const TextStyle(fontSize: 20)),
                      const SizedBox(height: 2),
                      Text(a.name, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: sel ? AppColors.bgDeep : AppColors.ivory)),
                    ]),
                  ),
                ));
              }).toList()),
            ],

            const SizedBox(height: 14),
            TextField(controller: _noteCtrl, decoration: const InputDecoration(labelText: 'Nota (opcional)', isDense: true)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Guardar'),
              )),
              const SizedBox(width: 10),
              OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
            ]),
          ]),
        )),
      ]),
    );
  }
}

class _TypeBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _TypeBtn({required this.label, required this.selected, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => Expanded(
    child: PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: selected ? color : Colors.transparent, width: 2)),
          color: selected ? color.withAlpha(20) : Colors.transparent,
        ),
        child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: selected ? color : AppColors.textMuted, fontWeight: selected ? FontWeight.w700 : FontWeight.w400, fontSize: 13)),
      ),
    ),
  );
}

class _NoteSheet extends StatefulWidget {
  final VoidCallback onSaved;
  const _NoteSheet({required this.onSaved});
  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl  = TextEditingController();
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() { _titleCtrl.dispose(); _bodyCtrl.dispose(); super.dispose(); }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await supabase.from('fin_notes').insert({
        'title': _titleCtrl.text.trim().isEmpty ? null : _titleCtrl.text.trim(),
        'body': _bodyCtrl.text.trim().isEmpty ? null : _bodyCtrl.text.trim(),
        'date': _date.toIso8601String().substring(0, 10),
      });
      widget.onSaved();
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => GlassSheet(
    radius: 20,
    padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      PressableScale(
        onTap: () async {
          final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime(2030));
          if (d != null) setState(() => _date = d);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.borderSubtle)),
          child: Text(formatDate(_date), style: const TextStyle(color: AppColors.ivory, fontSize: 12)),
        ),
      ),
      const SizedBox(height: 12),
      TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'Título'), autofocus: true),
      const SizedBox(height: 8),
      TextField(controller: _bodyCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'Nota')),
      const SizedBox(height: 16),
      SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _saving ? null : _save, child: const Text('Guardar nota'))),
    ]),
  );
}
