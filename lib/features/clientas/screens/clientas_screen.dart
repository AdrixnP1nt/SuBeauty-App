import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/notification_provider.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/widgets/app_section_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/glass.dart';
import '../../../core/widgets/gs_input.dart';
import '../../../core/widgets/money_text.dart';
import '../../agenda/screens/agenda_screen.dart' show agendaClientsProvider, agendaServicesProvider, agendaAppointmentsForDayProvider;
import '../../finanzas/screens/finanzas_screen.dart' show monthTransactionsProvider, finAccountsProvider;
import '../../home/providers/home_providers.dart';

final _profileProvider = FutureProvider<Profile?>((ref) async {
  final uid = Supabase.instance.client.auth.currentUser?.id;
  if (uid == null) return null;
  final res = await supabase.from('profiles').select().eq('id', uid).single();
  return Profile.fromMap(res);
});

final _clientSearchProvider = StateProvider<String>((_) => '');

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

enum _Tab { clientas, servicios, ajustes }

class ClientasScreen extends ConsumerStatefulWidget {
  const ClientasScreen({super.key});
  @override
  ConsumerState<ClientasScreen> createState() => _ClientasScreenState();
}

class _ClientasScreenState extends ConsumerState<ClientasScreen> {
  _Tab _tab = _Tab.clientas;

  Client? _editingClient;
  final _cName = TextEditingController();
  final _cNick = TextEditingController();
  final _cPhone = TextEditingController();
  final _cNotes = TextEditingController();
  final _cHairNotes = TextEditingController();
  bool _showClientForm = false;

  Service? _editingService;
  final _sName = TextEditingController();
  int _sPrice = 0;
  final _sDur = TextEditingController(text: '30');
  bool _showServiceForm = false;

  bool _saving = false;

  @override
  void dispose() {
    _cName.dispose(); _cNick.dispose(); _cPhone.dispose(); _cNotes.dispose(); _cHairNotes.dispose();
    _sName.dispose(); _sDur.dispose();
    super.dispose();
  }

  void _openClient([Client? c]) {
    _editingClient = c;
    _cName.text = c?.fullName ?? '';
    _cNick.text = c?.nickname ?? '';
    _cPhone.text = c?.phone ?? '';
    _cNotes.text = c?.notes ?? '';
    _cHairNotes.text = c?.hairNotes ?? '';
    setState(() => _showClientForm = true);
  }

  void _openService([Service? s]) {
    _editingService = s;
    _sName.text = s?.name ?? '';
    _sPrice = s?.priceGs ?? 0;
    _sDur.text = s?.durationMinutes.toString() ?? '30';
    setState(() => _showServiceForm = true);
  }

  void _showMsg(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.expense : AppColors.income,
    ));
  }

  Future<void> _saveClient() async {
    setState(() => _saving = true);
    try {
      final data = {
        'full_name': _cName.text.trim(),
        'nickname': _cNick.text.trim().isEmpty ? null : _cNick.text.trim(),
        'phone': _cPhone.text.trim().isEmpty ? null : _cPhone.text.trim(),
        'notes': _cNotes.text.trim().isEmpty ? null : _cNotes.text.trim(),
        'hair_notes': _cHairNotes.text.trim().isEmpty ? null : _cHairNotes.text.trim(),
      };
      if (_editingClient != null) {
        await supabase.from('clients').update(data).eq('id', _editingClient!.id);
      } else {
        await supabase.from('clients').insert(data);
      }
      final search = ref.read(_clientSearchProvider);
      ref.invalidate(_clientListProvider(search));
      ref.invalidate(agendaClientsProvider);
      if (mounted) setState(() => _showClientForm = false);
      _showMsg(_editingClient != null ? 'Clienta actualizada.' : 'Clienta registrada.');
    } catch (e) {
      _showMsg('Error al guardar: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveService() async {
    setState(() => _saving = true);
    try {
      final dur = int.tryParse(_sDur.text.trim()) ?? 30;
      if (dur <= 0) { _showMsg('La duración debe ser mayor a 0.', isError: true); return; }
      final name = _sName.text.trim();
      if (_editingService == null || _editingService!.name != name) {
        final existing = await supabase.from('services').select('id').ilike('name', name).limit(1);
        if ((existing as List).isNotEmpty) { _showMsg('Ya existe un servicio con ese nombre.', isError: true); return; }
      }
      final data = {'name': name, 'price_gs': _sPrice, 'duration_minutes': dur};
      if (_editingService != null) {
        await supabase.from('services').update(data).eq('id', _editingService!.id);
      } else {
        await supabase.from('services').insert(data);
      }
      ref.invalidate(_serviceListProvider);
      ref.invalidate(agendaServicesProvider);
      if (mounted) setState(() => _showServiceForm = false);
      _showMsg(_editingService != null ? 'Servicio actualizado.' : 'Servicio creado.');
    } catch (e) {
      _showMsg('Error al guardar servicio: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    try { await supabase.auth.signOut(); } catch (_) {}
    try { await ref.read(localNotificationServiceProvider).cancelAgendaNotifications(); } catch (_) {}
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(_profileProvider);
    final isAdmin = profileAsync.valueOrNull?.role == UserRole.admin;
    final search = ref.watch(_clientSearchProvider);
    final clientsAsync = ref.watch(_clientListProvider(search));
    final servicesAsync = ref.watch(_serviceListProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Gestión', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ivory, letterSpacing: -0.4)),
                const Text('Clientas, servicios y ajustes', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                const SizedBox(height: 14),
                Row(children: [
                  _TabChip(label: 'Clientas', selected: _tab == _Tab.clientas, onTap: () => setState(() => _tab = _Tab.clientas)),
                  const SizedBox(width: 8),
                  _TabChip(label: 'Servicios', selected: _tab == _Tab.servicios, onTap: () => setState(() => _tab = _Tab.servicios)),
                  const SizedBox(width: 8),
                  _TabChip(label: 'Ajustes', selected: _tab == _Tab.ajustes, onTap: () => setState(() => _tab = _Tab.ajustes)),
                ]),
              ]),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(
                  key: ValueKey(_tab),
                  child: switch (_tab) {
                    _Tab.clientas => _ClientasTab(
                        isAdmin: isAdmin,
                        search: search,
                        clientsAsync: clientsAsync,
                        onSearchChanged: (v) => ref.read(_clientSearchProvider.notifier).state = v,
                        onAdd: () => _openClient(),
                        onEdit: (c) => _openClient(c),
                      ),
                    _Tab.servicios => _ServiciosTab(
                        isAdmin: isAdmin,
                        servicesAsync: servicesAsync,
                        onAdd: () => _openService(),
                        onEdit: (s) => _openService(s),
                      ),
                    _Tab.ajustes => _AjustesTab(
                        isAdmin: isAdmin,
                        onSignOut: _signOut,
                        onAction: () {
                          final s = ref.read(_clientSearchProvider);
                          ref.invalidate(_clientListProvider(s));
                          ref.invalidate(_serviceListProvider);
                          ref.invalidate(_profileProvider);
                        },
                      ),
                  },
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
    if (_showClientForm) return GlassSheet(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: Text(_editingClient != null ? 'Editar clienta' : 'Nueva clienta', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          IconButton(onPressed: () => setState(() => _showClientForm = false), icon: const Icon(Icons.close)),
        ]),
        const SizedBox(height: 4),
        TextField(controller: _cName, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Nombre y apellido')),
        const SizedBox(height: 8),
        TextField(controller: _cNick, decoration: const InputDecoration(labelText: 'Apodo (opcional)')),
        const SizedBox(height: 8),
        TextField(controller: _cPhone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono')),
        const SizedBox(height: 8),
        TextField(controller: _cHairNotes, maxLines: 2, decoration: const InputDecoration(labelText: 'Notas técnicas (cabello, coloración, alergias…)')),
        const SizedBox(height: 8),
        TextField(controller: _cNotes, decoration: const InputDecoration(labelText: 'Notas generales (opcional)')),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: _cName.text.trim().isNotEmpty && !_saving ? _saveClient : null,
          child: _saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Guardar'),
        )),
      ])),
    );

    if (_showServiceForm) return GlassSheet(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: Text(_editingService != null ? 'Editar servicio' : 'Nuevo servicio', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          IconButton(onPressed: () => setState(() => _showServiceForm = false), icon: const Icon(Icons.close)),
        ]),
        const SizedBox(height: 4),
        TextField(controller: _sName, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Nombre del servicio')),
        const SizedBox(height: 8),
        GsInput(value: _sPrice, onChanged: (v) => setState(() => _sPrice = v)),
        const SizedBox(height: 8),
        TextField(controller: _sDur, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Duración en minutos')),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: _sName.text.trim().isNotEmpty && _sPrice > 0 && !_saving ? _saveService : null,
          child: _saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Guardar'),
        )),
      ])),
    );

    return null;
  }
}

// ─── Tab Clientas ─────────────────────────────────────────────────────────

class _ClientasTab extends StatelessWidget {
  final bool isAdmin;
  final String search;
  final AsyncValue<List<Client>> clientsAsync;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onAdd;
  final ValueChanged<Client> onEdit;
  const _ClientasTab({required this.isAdmin, required this.search, required this.clientsAsync, required this.onSearchChanged, required this.onAdd, required this.onEdit});

  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        decoration: const InputDecoration(labelText: 'Buscar clienta', prefixIcon: Icon(Icons.search, size: 18), isDense: true),
        onChanged: onSearchChanged,
      ),
    ),
    if (isAdmin) Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: SizedBox(width: double.infinity, child: ElevatedButton.icon(
        onPressed: onAdd,
        icon: const Icon(Icons.person_add_rounded, size: 18),
        label: const Text('Nueva clienta'),
      )),
    ),
    Expanded(child: clientsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
      error: (e, _) => EmptyStateView(icon: Icons.error_outline, title: 'Error', message: e.toString()),
      data: (clients) => clients.isEmpty
          ? EmptyStateView(
              icon: Icons.people_outline_rounded,
              title: 'Sin clientas',
              message: 'Registrá tu primera clienta.',
              actionLabel: isAdmin ? 'Agregar clienta' : null,
              onAction: isAdmin ? onAdd : null,
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: clients.length,
              itemBuilder: (_, i) {
                final c = clients[i];
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    leading: CircleAvatar(
                      backgroundColor: AppColors.gold.withAlpha(40),
                      child: Text(c.displayName.characters.first.toUpperCase(), style: const TextStyle(color: AppColors.goldSoft, fontWeight: FontWeight.w700)),
                    ),
                    title: Text(c.displayName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: c.phone != null ? Text(c.phone!, style: const TextStyle(fontSize: 12)) : null,
                    trailing: c.pendingBalanceGs > 0
                        ? MoneyText(c.pendingBalanceGs, variant: MoneyVariant.pending, fontSize: 12)
                        : (isAdmin ? TextButton(onPressed: () => onEdit(c), child: const Text('Editar')) : null),
                    onTap: isAdmin ? () => onEdit(c) : null,
                  ),
                );
              },
            ),
    )),
  ]);
}

// ─── Tab Servicios ────────────────────────────────────────────────────────

class _ServiciosTab extends StatelessWidget {
  final bool isAdmin;
  final AsyncValue<List<Service>> servicesAsync;
  final VoidCallback onAdd;
  final ValueChanged<Service> onEdit;
  const _ServiciosTab({required this.isAdmin, required this.servicesAsync, required this.onAdd, required this.onEdit});

  @override
  Widget build(BuildContext context) => Column(children: [
    if (isAdmin) Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: SizedBox(width: double.infinity, child: ElevatedButton.icon(
        onPressed: onAdd,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Nuevo servicio'),
      )),
    ),
    Expanded(child: servicesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
      error: (e, _) => EmptyStateView(icon: Icons.error_outline, title: 'Error', message: e.toString()),
      data: (services) => services.isEmpty
          ? EmptyStateView(
              icon: Icons.content_cut_rounded,
              title: 'Sin servicios',
              message: 'Creá el catálogo de servicios del salón.',
              actionLabel: isAdmin ? 'Agregar servicio' : null,
              onAction: isAdmin ? onAdd : null,
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: services.length,
              itemBuilder: (_, i) {
                final s = services[i];
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text('${s.durationMinutes} min', style: const TextStyle(fontSize: 12)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(formatGs(s.priceGs), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.goldSoft)),
                      if (isAdmin) ...[
                        const SizedBox(width: 8),
                        TextButton(onPressed: () => onEdit(s), child: const Text('Editar')),
                      ],
                    ]),
                  ),
                );
              },
            ),
    )),
  ]);
}

// ─── Tab Ajustes ──────────────────────────────────────────────────────────

class _AjustesTab extends ConsumerStatefulWidget {
  final bool isAdmin;
  final VoidCallback onSignOut;
  final VoidCallback onAction;
  const _AjustesTab({required this.isAdmin, required this.onSignOut, required this.onAction});
  @override
  ConsumerState<_AjustesTab> createState() => _AjustesTabState();
}

class _AjustesTabState extends ConsumerState<_AjustesTab> {
  bool _deleting = false;

  Future<void> _deleteAll(String table, String label) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: AppColors.carbonSoft,
          title: Text('Eliminar $label', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Se borrarán TODOS los registros de "$label". Esta acción es irreversible.', style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            const SizedBox(height: 12),
            const Text('Escribí ELIMINAR para confirmar:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: ctrl,
              onChanged: (_) => setS(() {}),
              decoration: const InputDecoration(hintText: 'ELIMINAR', isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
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
      ref.invalidate(agendaClientsProvider);
      ref.invalidate(agendaServicesProvider);
      ref.invalidate(agendaAppointmentsForDayProvider);
      final now = DateTime.now();
      for (var i = 0; i < 12; i++) ref.invalidate(monthTransactionsProvider(DateTime(now.year, now.month - i)));
      ref.invalidate(finAccountsProvider);
      if (table == 'appointments') await syncDailyAgendaNotifications();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$label eliminados.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifEnabled = ref.watch(dailyAgendaNotifEnabledProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        // ── Notificaciones ───────────────────────────────────────────────
        AppSectionCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            SwitchListTile(
              secondary: const Icon(Icons.notifications_active_outlined, color: AppColors.goldSoft),
              title: const Text('Aviso diario a las 07:30', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: const Text('Resumen de turnos del día', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              value: notifEnabled,
              activeThumbColor: AppColors.gold,
              onChanged: (v) => ref.read(dailyAgendaNotifEnabledProvider.notifier).setEnabled(v),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SizedBox(width: double.infinity, child: OutlinedButton.icon(
                onPressed: () async {
                  await sendTestDailyAgendaNotification();
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notificación de prueba enviada.')));
                },
                icon: const Icon(Icons.send_outlined, size: 16),
                label: const Text('Probar notificación'),
              )),
            ),
          ]),
        ),
        const SizedBox(height: 20),

        // ── Zona de peligro (solo admin) ─────────────────────────────────
        if (widget.isAdmin) ...[
          const Text('Zona de administración', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ivory)),
          const SizedBox(height: 4),
          AppSectionCard(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.expense, size: 18),
              const SizedBox(width: 10),
              const Expanded(child: Text('Las eliminaciones son permanentes e irreversibles.', style: TextStyle(color: AppColors.expense, fontSize: 12))),
            ]),
          ),
          const SizedBox(height: 8),
          ...[
            (Icons.calendar_today, 'Turnos', 'appointments'),
            (Icons.account_balance_wallet, 'Movimientos financieros', 'transactions'),
            (Icons.receipt_long, 'Recordatorios', 'payment_reminders'),
            (Icons.money_off, 'Deudas', 'debts'),
            (Icons.people, 'Clientas', 'clients'),
            (Icons.content_cut, 'Servicios', 'services'),
            (Icons.note, 'Notas financieras', 'fin_notes'),
          ].map((item) => Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: ListTile(
              dense: true,
              leading: Icon(item.$1, color: AppColors.textMuted, size: 20),
              title: Text(item.$2, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              trailing: _deleting
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : IconButton(icon: const Icon(Icons.delete_outline, size: 18), color: AppColors.expense, tooltip: 'Eliminar todo', onPressed: () => _deleteAll(item.$3, item.$2)),
            ),
          )),
          const SizedBox(height: 20),
        ],

        // ── Cerrar sesión ────────────────────────────────────────────────
        OutlinedButton.icon(
          onPressed: widget.onSignOut,
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: const Text('Cerrar sesión'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textMuted,
            side: const BorderSide(color: AppColors.borderSubtle),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }
}

// ─── Widgets reutilizables ────────────────────────────────────────────────

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TabChip({required this.label, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) => PressableScale(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? AppColors.gold : AppColors.carbonSoft.withAlpha(235),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: selected ? AppColors.goldSoft : AppColors.borderSubtle),
      ),
      child: Text(label, style: TextStyle(color: selected ? AppColors.bgDeep : AppColors.ivory, fontWeight: FontWeight.w600, fontSize: 13)),
    ),
  );
}
