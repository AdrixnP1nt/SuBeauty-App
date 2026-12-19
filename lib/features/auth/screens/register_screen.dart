import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';

String _traducirRegistroError(String msg) {
  final m = msg.toLowerCase();
  if (m.contains('already registered') || m.contains('already exists')) return 'Ya existe una cuenta con ese email.';
  if (m.contains('invalid email')) return 'El formato del email no es válido.';
  if (m.contains('password') && m.contains('short')) return 'La contraseña debe tener al menos 6 caracteres.';
  if (m.contains('network') || m.contains('socket') || m.contains('host')) return 'Sin conexión. Verificá tu internet.';
  return 'Error al crear la cuenta. Intentá de nuevo.';
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _signUp() async {
    setState(() { _loading = true; _error = null; });
    try {
      await Supabase.instance.client.auth.signUp(
        email: _email.text.trim(),
        password: _pass.text,
        data: {'full_name': _name.text.trim(), 'phone': _phone.text.trim()},
      );
      if (mounted) context.go('/');
    } on AuthException catch (e) {
      setState(() => _error = _traducirRegistroError(e.message));
    } catch (e) {
      setState(() => _error = _traducirRegistroError(e.toString()));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() { _name.dispose(); _phone.dispose(); _email.dispose(); _pass.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Crear cuenta'), backgroundColor: AppColors.carbon),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nombre y apellido')),
            const SizedBox(height: 12),
            TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono (opcional)')),
            const SizedBox(height: 12),
            TextField(controller: _email, keyboardType: TextInputType.emailAddress, autocorrect: false, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            TextField(controller: _pass, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña')),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: AppColors.expense, fontSize: 12)),
            ],
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: ElevatedButton(
              onPressed: _loading ? null : _signUp,
              child: _loading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Registrarme'),
            )),
          ],
        ),
      ),
    );
  }
}
