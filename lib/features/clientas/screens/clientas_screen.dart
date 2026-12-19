import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/models/models.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/widgets/gs_input.dart';
import '../../finanzas/screens/finanzas_screen.dart' show monthTransactionsProvider, finAccountsProvider;
import '../../home/providers/home_providers.dart';

final _profileProvider = FutureProvider<Profile?>((ref) async {
  final uid = Supabase.instance.client.auth.currentUser?.id;
  if (uid == null) return null;
  final res = await supabase.from('profiles').select().eq('id', uid).single();
  return Profile.fromMap(res as Map<String, dynamic>);
});

final _clientsProvider = StateProvider<String>((_) => '');

final _clientListProvider = FutureProvider.family<List<Client>, String>((ref, search) async {
  var q = supabase.from('clients').select();
  if (search.isNotEmpty) q = q.ilike('full_name', '%$search%');
  final res = await q.order('full_name');
  return (res as List).map((e) => Client.fromMap(e as Map<String, dynamic>)).toList();
});

final _serviceListProvider = FutureProvider<List<Service>>((ref) async {
  final res = await supabase.from('services').select().order('name');
  return (res as List).map((e) => Service.fromMap(e as Map<String, dynamic>)).toList();
});

class ClientasScreen extends ConsumerStatefulWidget {
  const ClientasScreen({super.key});

  @override
  ConsumerState<ClientasScreen> createState() => _ClientasScreenState();
}

class _ClientasScreenState extends ConsumerState<ClientasScreen> {
  int _tab = 0;

  // Client form
  Client? _editingClient;
  final _cName = TextEditingController();
  final _cNick = TextEditingController();
  final _cPhone = TextEditingController();
  final _cNotes = TextEditingController();
  bool _showClientForm = false;

  // Service form
  Service? _editingService;
  final _sName = TextEditingController();
  int _sPrice = 0;
  final _sDur = TextEditingController(text: '30');
  bool _showServiceForm = false;

  bool _saving = false;

  @override
  void dispose() { _cName.dispose(); _cNick.dispose(); _cPhone.dispose(); _cNotes.dispose(); _sName.dispose(); _sDur.dispose(); super.dispose(); }

  void _openClient([Client? c]) {
    _editingClient = c;
    _cName.text = c?.fullName ?? '';
    _cNick.text = c?.nickname ?? '';
    _cPhone.text = c?.phone ?? '';
    _cNotes.text = c?.notes ?? '';
    setState(() => _showClientForm = true);
  }

  void _openService([Service? s]) {
    _editingService = s;
    _sName.text = s?.name ?? '';
    _sPrice = s?.priceGs ?? 0;
    _sDur.text = s?.durationMinutes.toString() ?? '30';
    setState(() => _showServiceForm = true);
  }

  Future<void> _saveClient() async {
    setState(() => _saving = true);
    try {
      final data = {'full_name': _cName.text.trim(), 'nickname': _cNick.text.trim().isEmpty ? null : _cNick.text.trim(), 'phone': _cPhone.text.trim().isEmpty ? null : _cPhone.text.trim(), 'notes': _cNotes.text.trim().isEmpty ? null : _cNotes.text.trim()};
      if (_editingClient != null) await supabase.from('clients').update(data).eq('id', _editingClient!.id);
      else await supabase.from('clients').insert(data);
      ref.invalidate(_clientListProvider);
      setState(() { _showClientForm = false; });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveService() async {
    setState(() => _saving = true);
    try {
      final data = {'name': _sName.text.trim(), 'price_gs': _sPrice, 'duration_minutes': int.tryParse(_sDur.text) ?? 30};
      if (_editingService != null) await supabase.from('services').update(data).eq('id', _editingService!.id);
      else await supabase.from('services').insert(data);
      ref.invalidate(_serviceListProvider);
      setState(() { _showServiceForm = false; });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    await supabase.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(_profileProvider);
    final isAdmin = profileAsync.valueOrNull?.role == UserRole.admin;
    final search = ref.watch(_clientsProvider);
    final clientsAsync = ref.watch(_clientListProvider(search));
    final servicesAsync = ref.watch(_serviceListProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(isAdmin ? 'Clientas / Admin' : 'Clientas', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                Text(isAdmin ? 'Panel de administración' : 'Fichas del salón', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                const SizedBox(height: 12),
                Row(children: [
                  _TabChip(label: 'Clientas', selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
                  const SizedBox(width: 8),
                  _TabChip(label: 'Servicios', selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
                  if (isAdmin) ...[
                    const SizedBox(width: 8),
                    _TabChip(label: '⚙️ Admin', selected: _tab == 2, onTap: () => setState(() => _tab = 2)),
                  ],
                ]),
              ]),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _tab == 0
                  ? Column(children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          decoration: const InputDecoration(labelText: 'Buscar clienta...', isDense: true, prefixIcon: Icon(Icons.search)),
                          onChanged: (v) => ref.read(_clientsProvider.notifier).state = v,
                        ),
                      ),
                      if (isAdmin) Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => _openClient(), child: const Text('+ Nueva clienta'))),
                      ),
                      Expanded(child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: (clientsAsync.valueOrNull ?? []).map((c) => Card(
                          child: ListTile(
                            title: Text('${c.fullName}${c.nickname != null ? ' (${c.nickname})' : ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: c.phone != null ? Text(c.phone!) : null,
                            trailing: isAdmin ? TextButton(onPressed: () => _openClient(c), child: const Text('Editar', style: TextStyle(color: AppColors.gold))) : null,
                          ),
                        )).toList(),
                      )),
                    ])
                  : _tab == 1 ? Column(children: [
                      if (isAdmin) Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => _openService(), child: const Text('+ Nuevo servicio'))),
                      ),
                      Expanded(child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: (servicesAsync.valueOrNull ?? []).map((s) => Card(
                          child: ListTile(
                            title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text('${s.durationMinutes} min · ${formatGs(s.priceGs)}'),
                            trailing: isAdmin ? TextButton(onPressed: () => _openService(s), child: const Text('Editar', style: TextStyle(color: AppColors.gold))) : null,
                          ),
                        )).toList(),
                      )),
                    ])
                  : _AdminPanel(onAction: () {
                      ref.invalidate(_clientListProvider);
                      ref.invalidate(_serviceListProvider);
                      ref.invalidate(_profileProvider);
                    }),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _signOut,
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.carbonSoft),
                  child: const Text('Cerrar sesión'),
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
    if (_showClientForm) return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      decoration: const BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: Text(_editingClient != null ? 'Editar clienta' : 'Nueva clienta', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          IconButton(onPressed: () => setState(() => _showClientForm = false), icon: const Icon(Icons.close)),
        ]),
        TextField(controller: _cName, decoration: const InputDecoration(labelText: 'Nombre y apellido')),
        const SizedBox(height: 8),
        TextField(controller: _cNick, decoration: const InputDecoration(labelText: 'Apodo (opcional)')),
        const SizedBox(height: 8),
        TextField(controller: _cPhone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono (opcional)')),
        const SizedBox(height: 8),
        TextField(controller: _cNotes, decoration: const InputDecoration(labelText: 'Notas (opcional)')),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: _cName.text.trim().isNotEmpty && !_saving ? _saveClient : null,
          child: _saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Guardar'),
        )),
      ])),
    );

    if (_showServiceForm) return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      decoration: const BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: Text(_editingService != null ? 'Editar servicio' : 'Nuevo servicio', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          IconButton(onPressed: () => setState(() => _showServiceForm = false), icon: const Icon(Icons.close)),
        ]),
        TextField(controller: _sName, decoration: const InputDecoration(labelText: 'Nombre del servicio')),
        const SizedBox(height: 8),
        GsInput(value: _sPrice, onChanged: (v) => setState(() => _sPrice = v)),
        const SizedBox(height: 8),
        TextField(controller: _sDur, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Duración en minutos')),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: _sName.text.trim().isNotEmpty && _sPrice > 0 && !_saving ? _saveService : null,
          child: _saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Guardar'),
        )),
      ])),
    );

    return null;
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TabChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? AppColors.gold : AppColors.cream,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.gold),
      ),
      child: Text(label, style: TextStyle(color: selected ? AppColors.white : AppColors.textDark, fontWeight: FontWeight.w600, fontSize: 13)),
    ),
  );
}

class _AdminPanel extends ConsumerStatefulWidget {
  final VoidCallback onAction;
  const _AdminPanel({required this.onAction});
  @override
  ConsumerState<_AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends ConsumerState<_AdminPanel> {
  bool _deleting = false;

  Future<void> _deleteAll(String table, String label) async {
    // Confirmar escribiendo "ELIMINAR" para evitar borrados accidentales
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: Colors.transparent,
          title: Text('Eliminar $label', style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w700, fontSize: 15)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Esta acción borrará TODOS los registros de "$label" de forma permanente e irreversible.', style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            const SizedBox(height: 12),
            const Text('Escribí ELIMINAR para confirmar:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDark)),
            const SizedBox(height: 8),
            TextField(
              controller: ctrl,
              onChanged: (_) => setS(() {}),
              decoration: const InputDecoration(
                hintText: 'ELIMINAR',
                floatingLabelBehavior: FloatingLabelBehavior.never,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w700),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted))),
            TextButton(
              onPressed: ctrl.text.trim() == 'ELIMINAR' ? () => Navigator.pop(ctx, true) : null,
              child: Text('Confirmar', style: TextStyle(color: ctrl.text.trim() == 'ELIMINAR' ? AppColors.expense : AppColors.textMuted, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (ok != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await supabase.rpc('admin_delete_all', params: {'p_table': table});
      widget.onAction();
      ref.invalidate(todayAppointmentsProvider);
      ref.invalidate(pendingRemindersProvider);
      ref.invalidate(activeDebtsProvider);
      final now = DateTime.now();
      for (var i = 0; i < 12; i++) {
        ref.invalidate(monthTransactionsProvider(DateTime(now.year, now.month - i)));
      }
      ref.invalidate(finAccountsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$label eliminados.')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      (icon: Icons.calendar_today, label: 'Agendas (citas)', table: 'appointments', color: AppColors.gold),
      (icon: Icons.account_balance_wallet, label: 'Finanzas (transacciones)', table: 'transactions', color: AppColors.income),
      (icon: Icons.receipt_long, label: 'Recordatorios', table: 'payment_reminders', color: AppColors.textMuted),
      (icon: Icons.money_off, label: 'Deudas', table: 'debts', color: AppColors.expense),
      (icon: Icons.people, label: 'Clientas', table: 'clients', color: AppColors.gold),
      (icon: Icons.content_cut, label: 'Servicios', table: 'services', color: AppColors.income),
      (icon: Icons.note, label: 'Notas financieras', table: 'fin_notes', color: AppColors.textMuted),
    ];

    return Expanded(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.expense.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.expense.withAlpha(80)),
            ),
            child: const Row(children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.expense),
              SizedBox(width: 10),
              Expanded(child: Text('Panel exclusivo del administrador. Las eliminaciones son permanentes.', style: TextStyle(color: AppColors.expense, fontSize: 12, fontWeight: FontWeight.w600))),
            ]),
          ),
          ...items.map((item) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(item.icon, color: item.color),
              title: Text(item.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              trailing: _deleting
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      color: AppColors.expense,
                      tooltip: 'Eliminar todo',
                      onPressed: () => _deleteAll(item.table, item.label),
                    ),
            ),
          )),
        ],
      ),
    );
  }
}
