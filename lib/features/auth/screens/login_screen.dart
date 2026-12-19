import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';

String _traducirError(String msg) {
  final m = msg.toLowerCase();
  if (m.contains('invalid login') || m.contains('invalid credentials')) return 'Email o contraseña incorrectos.';
  if (m.contains('email not confirmed')) return 'Confirmá tu email antes de ingresar.';
  if (m.contains('missing email') || m.contains('missing phone')) return 'Ingresá tu email.';
  if (m.contains('user not found')) return 'No existe una cuenta con ese email.';
  if (m.contains('too many requests')) return 'Demasiados intentos. Esperá unos minutos.';
  if (m.contains('network') || m.contains('socket') || m.contains('host')) return 'Sin conexión. Verificá tu internet.';
  return 'Error al ingresar. Intentá de nuevo.';
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _signIn() async {
    final email = _email.text.trim();
    if (email.isEmpty) { setState(() => _error = 'Ingresá tu email.'); return; }
    if (_pass.text.isEmpty) { setState(() => _error = 'Ingresá tu contraseña.'); return; }
    setState(() { _loading = true; _error = null; });
    try {
      await Supabase.instance.client.auth.signInWithPassword(email: email, password: _pass.text);
      if (mounted) context.go('/');
    } on AuthException catch (e) {
      setState(() => _error = _traducirError(e.message));
    } catch (e) {
      setState(() => _error = _traducirError(e.toString()));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() { _email.dispose(); _pass.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AutofillGroup(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 72, 24, 32),
              decoration: const BoxDecoration(
                color: AppColors.carbon,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SuBeauty', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.8, color: AppColors.goldSoft)),
                  SizedBox(height: 6),
                  Text('Gestión del salón en Gs.', style: TextStyle(color: AppColors.textMuted, fontSize: 14)),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(color: AppColors.textDark),
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        floatingLabelBehavior: FloatingLabelBehavior.never,
                        hintText: 'correo@ejemplo.com',
                        hintStyle: TextStyle(color: AppColors.textMuted),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _pass,
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _signIn(),
                      style: const TextStyle(color: AppColors.textDark),
                      decoration: const InputDecoration(
                        labelText: 'Contraseña',
                        floatingLabelBehavior: FloatingLabelBehavior.never,
                        hintText: '••••••••',
                        hintStyle: TextStyle(color: AppColors.textMuted),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(_error!, style: const TextStyle(color: AppColors.expense, fontSize: 12)),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _signIn,
                        child: _loading
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('Ingresar'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => context.go('/register'),
                      child: const Text('Crear cuenta nueva', style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
