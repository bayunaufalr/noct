import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_branding.dart';
import '../features/account/account_service.dart';
import '../features/account/sport_registration_page.dart';
import '../services/backend_service.dart';
import '../services/noct_account_service.dart';

class StudentLoginPage extends StatefulWidget {
  const StudentLoginPage({
    super.key,
    this.showAccountChooser = false,
  });

  final bool showAccountChooser;

  @override
  State<StudentLoginPage> createState() => _StudentLoginPageState();
}

class _StudentLoginPageState extends State<StudentLoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _busy = false;
  bool _hidePassword = true;
  bool _showLoginForm = false;
  String? _error;
  List<SavedNoctAccount> _accounts = [];

  @override
  void initState() {
    super.initState();
    _accounts = NoctAccountService.savedAccounts;
    _showLoginForm = _accounts.isEmpty && !widget.showAccountChooser;
    if (_accounts.isNotEmpty) _showLoginForm = false;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _refreshAccounts() async {
    if (!mounted) return;
    setState(() => _accounts = NoctAccountService.savedAccounts);
  }

  Future<void> _chooseAccount(SavedNoctAccount account) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final restored = await NoctAccountService.activateSavedAccount(account);
      if (!mounted) return;
      if (restored) {
        // Halaman pemilih akun dibuka dari tab Saya. Tutup satu halaman ini
        // saja; jangan mengosongkan stack Navigator atau memicu alur keluar.
        if (widget.showAccountChooser && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        return;
      }
      setState(() {
        _emailController.text = account.email;
        _showLoginForm = true;
        _error = 'Sesi akun ini sudah berakhir. Masukkan password untuk mengaktifkannya kembali.';
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _emailController.text = account.email;
          _showLoginForm = true;
          _error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Alamat e-mail dan password wajib diisi.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await BackendService.signInAccount(email: email, password: password);
      if (!mounted) return;
      if (widget.showAccountChooser && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      // Jika ini halaman login utama, NoctAuthGate berpindah otomatis
      // mengikuti authStateChanges dan sessionRevision.

    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
      }
      await _refreshAccounts();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final controller = TextEditingController(text: _emailController.text.trim());
    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Atur ulang password'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email akun'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Kirim tautan')),
        ],
      ),
    );
    final normalized = email?.trim() ?? '';
    controller.dispose();
    if (normalized.isEmpty) return;
    try {
      await AccountService.kirimLinkAturUlangSandi(normalized);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Jika email terdaftar, tautan reset password akan dikirim. Periksa Inbox dan Spam.')));
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = pesanErrorAkun(error));
    } catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _openRegistration() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const SportRegistrationPage()),
    );
  }

  void _showAddAccount() {
    setState(() {
      _showLoginForm = true;
      _error = null;
      _emailController.clear();
      _passwordController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasAccounts = _accounts.isNotEmpty;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colors.surfaceContainerLow,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Image.asset(AppBranding.logoAsset, width: 48, height: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(AppBranding.appName, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                              SizedBox(height: 2),
                              Text('Belajar dan Olahraga', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Text(
                      hasAccounts && !_showLoginForm ? 'Pilih akun' : (hasAccounts ? 'Tambah akun' : 'Masuk ke NOCT'),
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: colors.onSurface),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hasAccounts && !_showLoginForm
                          ? 'Pilih akun yang sudah tersimpan. Anda tidak perlu memasukkan email dan password lagi selama sesinya masih aktif.'
                          : 'Masuk satu kali. NOCT akan mempertahankan sesi akun Anda sampai Anda keluar.',
                      style: TextStyle(fontSize: 12, height: 1.5, color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 20),
                    if (hasAccounts && !_showLoginForm) ...[
                      ..._accounts.map(_accountCard),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _showAddAccount,
                          icon: const Icon(Icons.person_add_alt_1),
                          label: const Text('Tambah akun lain'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(width: double.infinity, child: TextButton.icon(onPressed: _busy ? null : _openRegistration, icon: const Icon(Icons.person_add_alt_1), label: const Text('Buat akun Olahraga NOCT'))),
                    ] else ...[
                      if (hasAccounts)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                      _showLoginForm = false;
                                      _error = null;
                                    }),
                            icon: const Icon(Icons.arrow_back, size: 17),
                            label: const Text('Kembali ke daftar akun'),
                          ),
                        ),
                      const Text('Alamat e-mail', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 7),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.username, AutofillHints.email],
                        decoration: const InputDecoration(
                          hintText: 'nama@email.com',
                          prefixIcon: Icon(Icons.mail_outline),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text('Password', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 7),
                      TextField(
                        controller: _passwordController,
                        obscureText: _hidePassword,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _busy ? null : _login(),
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          hintText: 'Masukkan password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _hidePassword ? 'Tampilkan password' : 'Sembunyikan password',
                            onPressed: () => setState(() => _hidePassword = !_hidePassword),
                            icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          ),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: colors.errorContainer,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Text(_error!, style: TextStyle(color: colors.onErrorContainer, fontSize: 12, height: 1.4)),
                        ),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _busy ? null : _login,
                          style: FilledButton.styleFrom(
                            backgroundColor: colors.primary,
                            minimumSize: const Size.fromHeight(49),
                          ),
                          child: _busy
                              ? SizedBox(width: 19, height: 19, child: CircularProgressIndicator(strokeWidth: 2, color: colors.onPrimary))
                              : Text(hasAccounts ? 'SIMPAN DAN MASUK' : 'MASUK'),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _busy ? null : _forgotPassword,
                          child: const Text('Lupa password?'),
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _openRegistration,
                          icon: const Icon(Icons.person_add_alt_1),
                          label: const Text('Buat akun Olahraga NOCT'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      'Akun menggunakan identitas Firebase NOCT. Kode sekolah tidak diperlukan pada layar login; informasi sekolah dibaca dari profil akun.',
                      style: TextStyle(fontSize: 10.5, height: 1.5, color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _accountCard(SavedNoctAccount account) {
    final initial = account.displayName.isNotEmpty
        ? account.displayName.substring(0, 1).toUpperCase()
        : account.email.substring(0, 1).toUpperCase();
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ListTile(
        onTap: _busy ? null : () => _chooseAccount(account),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Text(initial, style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer, fontWeight: FontWeight.w800)),
        ),
        title: Text(account.displayName.isEmpty ? account.email : account.displayName, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('${account.email}${account.role.isEmpty ? '' : ' • ${_roleName(account.role)}'}', style: const TextStyle(fontSize: 11)),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  String _roleName(String role) {
    switch (role) {
      case 'student':
        return 'Siswa';
      case 'fitness_user':
        return 'Olahraga';
      case 'teacher':
        return 'Guru';
      case 'admin':
      case 'super_admin':
      case 'platform_admin':
        return 'Administrator';
      default:
        return role;
    }
  }
}
