// lib/ui/screens/login_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _loginCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _loading = false, _obscure = true;
  String? _error;

  @override
  void dispose() { _loginCtrl.dispose(); _passCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D47A1), Color(0xFF1565C0), Color(0xFF1A78C2)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(child: Center(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            Container(
              width: 90, height: 90,
              decoration: BoxDecoration(
                  color: Colors.white24, borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white38, width: 2)),
              child: const Icon(Icons.school, color: Colors.white, size: 46),
            ),
            const SizedBox(height: 16),
            const Text('EduTrack', style: TextStyle(color: Colors.white,
                fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
            const SizedBox(height: 4),
            const Text('Система учёта посещаемости', style: TextStyle(
                color: Colors.white70, fontSize: 14)),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [BoxShadow(color: Colors.black26,
                      blurRadius: 24, offset: Offset(0, 8))]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Вход в систему', style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 20),
                const Text('Логин', style: TextStyle(fontSize: 12,
                    fontWeight: FontWeight.w600, color: Colors.black54)),
                const SizedBox(height: 6),
                TextField(
                  controller: _loginCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                      hintText: 'Введите логин',
                      prefixIcon: Icon(Icons.person_outline)),
                ),
                const SizedBox(height: 14),
                const Text('Пароль', style: TextStyle(fontSize: 12,
                    fontWeight: FontWeight.w600, color: Colors.black54)),
                const SizedBox(height: 6),
                TextField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _login(),
                  decoration: InputDecoration(
                    hintText: '••••',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(8)),
                    child: Row(children: [
                      const Icon(Icons.error_outline, color: AppColors.danger, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_error!, style: const TextStyle(
                          color: AppColors.danger, fontSize: 12))),
                    ]),
                  ),
                ],
                const SizedBox(height: 8),
                // Подсказка для первого входа
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                      color: const Color(0xFFE3F2FD),
                      borderRadius: BorderRadius.circular(8)),
                  child: const Row(children: [
                    Icon(Icons.info_outline, size: 14, color: AppColors.primary),
                    SizedBox(width: 8),
                    Expanded(child: Text(
                      'По умолчанию: логин admin, пароль admin123',
                      style: TextStyle(fontSize: 11, color: AppColors.primary),
                    )),
                  ]),
                ),
                const SizedBox(height: 16),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(
                  onPressed: _loading ? null : _login,
                  icon: _loading
                      ? const SizedBox(width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.login),
                  label: Text(_loading ? 'Вход...' : 'Войти'),
                )),

              ]),
            ),
          ]),
        ))),
      ),
    );
  }

  Future<void> _login() async {
    final l = _loginCtrl.text.trim(), p = _passCtrl.text.trim();
    if (l.isEmpty || p.isEmpty) { setState(() => _error = 'Заполните все поля'); return; }
    setState(() { _loading = true; _error = null; });
    final err = await context.read<AppProvider>().login(l, p);
    if (!mounted) return;
    setState(() { _loading = false; _error = err; });
  }
}
