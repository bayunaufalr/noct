import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'account_service.dart';

class SportRegistrationPage extends StatefulWidget {
  const SportRegistrationPage({super.key});

  @override
  State<SportRegistrationPage> createState() => _SportRegistrationPageState();
}

class _SportRegistrationPageState extends State<SportRegistrationPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    if (name.isEmpty || email.isEmpty || password.length < 8) {
      setState(() => _error = 'Isi nama dan email, lalu gunakan password minimal 8 karakter.');
      return;
    }
    if (password != _confirm.text) {
      setState(() => _error = 'Konfirmasi password tidak sama.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await AccountService.daftarAkun(nama: name, email: email, kataSandi: password);
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = pesanErrorAkun(error));
    } catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Buat akun Olahraga')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.fitness_center_rounded, size: 42, color: colors.primary),
                  const SizedBox(height: 14),
                  Text('Akun Olahraga NOCT', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  const Text('Akun ini hanya membuat profil olahraga. Akun siswa, guru, dan administrator tetap dikelola melalui sistem CBT.', textAlign: TextAlign.center),
                  const SizedBox(height: 22),
                  TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Nama lengkap')),
                  const SizedBox(height: 12),
                  TextField(controller: _email, keyboardType: TextInputType.emailAddress, autocorrect: false, decoration: const InputDecoration(labelText: 'Email')),
                  const SizedBox(height: 12),
                  TextField(controller: _password, obscureText: _hidePassword, decoration: InputDecoration(labelText: 'Password (minimal 8 karakter)', suffixIcon: IconButton(onPressed: () => setState(() => _hidePassword = !_hidePassword), icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
                  const SizedBox(height: 12),
                  TextField(controller: _confirm, obscureText: _hidePassword, decoration: const InputDecoration(labelText: 'Konfirmasi password')),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: colors.error)),
                  ],
                  const SizedBox(height: 18),
                  FilledButton(onPressed: _busy ? null : _register, child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('BUAT AKUN')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
