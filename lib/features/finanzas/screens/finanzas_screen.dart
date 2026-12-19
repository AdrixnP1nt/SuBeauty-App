import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/models.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/gs_input.dart';

enum _Range { hoy, semana, mes }

final _rangeProvider = StateProvider<_Range>((_) => _Range.hoy);

final _categoriesProvider = FutureProvider<List<ExpenseCategory>>((ref) async {
  final res = await supabase.from('expense_categories').select().eq('is_active', true).order('is_default', ascending: false);
  return (res as List).map((e) => ExpenseCategory.fromMap(e as Map<String, dynamic>)).toList();
});

final _transactionsProvider = FutureProvider.family<List<Transaction>, _Range>((ref, range) async {
  final now = DateTime.now();
  final from = switch (range) {
    _Range.hoy => startOfDay(now),
    _Range.semana => startOfDay(now).subtract(const Duration(days: 6)),
    _Range.mes => DateTime(now.year, now.month - 1, now.day),
  };
  final to = endOfDay(now);
  final res = await supabase
      .from('transactions')
      .select('*, expense_categories(name)')
      .gte('created_at', from.toUtc().toIso8601String())
      .lte('created_at', to.toUtc().toIso8601String())
      .order('created_at', ascending: false);
  return (res as List).map((e) => Transaction.fromMap(e as Map<String, dynamic>)).toList();
});

class FinanzasScreen extends ConsumerStatefulWidget {
  const FinanzasScreen({super.key});

  @override
  ConsumerState<FinanzasScreen> createState() => _FinanzasScreenState();
}

class _FinanzasScreenState extends ConsumerState<FinanzasScreen> {
  int _amount = 0;
  String? _categoryId;
  final _descCtrl = TextEditingController();
  final _newCatCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() { _descCtrl.dispose(); _newCatCtrl.dispose(); super.dispose(); }

  void _refresh() {
    for (final r in _Range.values) ref.invalidate(_transactionsProvider(r));
  }

  Future<void> _saveExpense() async {
    if (_amount <= 0) return;
    setState(() => _saving = true);
    try {
      await supabase.from('transactions').insert({
        'type': 'expense',
        'amount_gs': _amount,
        'category_id': _categoryId,
        'description': _descCtrl.text.isEmpty ? null : _descCtrl.text,
        'device_recorded_at': DateTime.now().toUtc().toIso8601String(),
        'device_timezone': 'America/Asuncion',
      });
      setState(() { _amount = 0; _descCtrl.clear(); _categoryId = null; });
      _refresh();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _createCategory() async {
    final name = _newCatCtrl.text.trim();
    if (name.isEmpty) return;
    await supabase.from('expense_categories').insert({'name': name});
    _newCatCtrl.clear();
    ref.invalidate(_categoriesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final range = ref.watch(_rangeProvider);
    final txAsync = ref.watch(_transactionsProvider(range));
    final catsAsync = ref.watch(_categoriesProvider);
    final txs = txAsync.valueOrNull ?? [];
    final cats = catsAsync.valueOrNull ?? [];

    int totalIncome = 0, totalExpense = 0;
    final byCat = <String, int>{};
    for (final t in txs) {
      if (t.type == TransactionType.income) totalIncome += t.amountGs;
      else {
        totalExpense += t.amountGs;
        final key = t.category?.name ?? 'Sin categoría';
        byCat[key] = (byCat[key] ?? 0) + t.amountGs;
      }
    }
    final balance = totalIncome - totalExpense;
    final breakdown = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Finanzas', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textDark)),
              const Text('Caja real en Guaraníes', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              const SizedBox(height: 16),

              // Formulario de gasto
              Card(child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Nuevo gasto', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  GsInput(value: _amount, onChanged: (v) => setState(() => _amount = v)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 6, runSpacing: 6, children: cats.map((c) => FilterChip(
                    label: Text(c.name),
                    selected: _categoryId == c.id,
                    onSelected: (v) => setState(() => _categoryId = v ? c.id : null),
                  )).toList()),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: TextField(controller: _newCatCtrl, decoration: const InputDecoration(labelText: 'Nueva categoría', isDense: true))),
                    const SizedBox(width: 8),
                    ElevatedButton(onPressed: _createCategory, child: const Text('+ Cat.')),
                  ]),
                  const SizedBox(height: 8),
                  TextField(controller: _descCtrl, decoration: const InputDecoration(labelText: 'Nota (opcional)', isDense: true)),
                  const SizedBox(height: 4),
                  Text('Se guardará con hora exacta del dispositivo: ${formatTime(DateTime.now())}', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  const SizedBox(height: 10),
                  SizedBox(width: double.infinity, child: ElevatedButton(
                    onPressed: _amount > 0 && !_saving ? _saveExpense : null,
                    child: _saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Guardar gasto'),
                  )),
                ]),
              )),
              const SizedBox(height: 12),

              // Filtro de rango
              Row(children: _Range.values.map((r) {
                final selected = range == r;
                final label = switch (r) { _Range.hoy => 'Hoy', _Range.semana => 'Semana', _Range.mes => 'Mes' };
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(label: Text(label), selected: selected, onSelected: (_) => ref.read(_rangeProvider.notifier).state = r),
                );
              }).toList()),
              const SizedBox(height: 12),

              // KPIs
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.carbon, borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    _Kpi(label: 'Total Ganado', value: '+${formatGs(totalIncome)}', color: AppColors.gold),
                    _Kpi(label: 'Total Gastado', value: '-${formatGs(totalExpense)}', color: AppColors.expense),
                  ]),
                  const SizedBox(height: 8),
                  _Kpi(label: 'Balance Neto', value: formatGs(balance), color: AppColors.white),
                  const SizedBox(height: 4),
                  const Text('Los recordatorios y deudas no suman al Balance Neto.', style: TextStyle(color: Color(0xFFB9AFA6), fontSize: 10)),
                ]),
              ),
              const SizedBox(height: 16),

              // Desglose
              if (breakdown.isNotEmpty) ...[
                const Text('Gastos por categoría', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                const SizedBox(height: 8),
                ...breakdown.map((e) => Card(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Expanded(child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600))),
                    Text('${formatGs(e.value)} · ${totalExpense > 0 ? ((e.value / totalExpense) * 100).round() : 0}%', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ]),
                ))),
                const SizedBox(height: 16),
              ],

              // Movimientos
              const Text('Movimientos recientes', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textDark)),
              const SizedBox(height: 8),
              ...txs.take(20).map((t) => Card(child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.category?.name ?? t.description ?? (t.type == TransactionType.income ? 'Ingreso' : 'Gasto'), style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                    Text(formatTime(t.deviceRecordedAt), style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  ])),
                  Text(
                    '${t.type == TransactionType.income ? '+' : '-'}${formatGs(t.amountGs)}',
                    style: TextStyle(fontWeight: FontWeight.w800, color: t.type == TransactionType.income ? AppColors.income : AppColors.expense),
                  ),
                ]),
              ))),
            ],
          ),
        ),
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Kpi({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
    Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800)),
  ]);
}
