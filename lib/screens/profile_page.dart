import 'dart:async';

import 'package:flutter/material.dart';

import '../services/backend_service.dart';
import '../theme/volt_theme.dart';
import '../widgets/noct_mode_selector.dart';
import 'student_login_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.profile});
  final Map<String, dynamic> profile;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late bool _kioskEnabled;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _kioskEnabled = widget.profile['kiosk_enabled'] == true;
  }

  Future<void> _changeKiosk(bool enabled) async {
    setState(() {
      _saving = true;
      _kioskEnabled = enabled;
    });
    try {
      await BackendService.setKioskPreference(enabled);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enabled
                ? 'Preferensi Kiosk Mode diaktifkan.'
                : 'Preferensi Kiosk Mode dinonaktifkan.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _kioskEnabled = !enabled);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat menyimpan pengaturan: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun ini?'),
        content: const Text(
          'Akun akan dinonaktifkan dari tampilan saat ini. Sesi tersimpan tetap dijaga agar Anda dapat memilihnya kembali tanpa mengetik ulang password.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('BATAL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('KELUAR'),
          ),
        ],
      ),
    );
    if (confirmed == true) await BackendService.signOut();
  }

  String _roleLabel(String role) => switch (role) {
        'student' => 'Siswa',
        'teacher' => 'Guru',
        'admin' => 'Administrator',
        'super_admin' => 'Administrator sekolah',
        'platform_admin' => 'Administrator platform',
        'fitness_user' => 'Pengguna olahraga',
        _ => 'Pengguna NOCT',
      };

  Widget _themeCard() {
    final colors = Theme.of(context).colorScheme;
    return _sectionCard(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.contrast_rounded, color: colors.onSurface),
                const SizedBox(width: 10),
                const Text(
                  'Tampilan',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: voltThemeModeNotifier,
              builder: (context, mode, _) => DropdownButtonFormField<ThemeMode>(
                initialValue: mode,
                decoration: const InputDecoration(
                  labelText: 'Tema aplikasi',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text('Ikuti perangkat'),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Text('Terang'),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.dark,
                    child: Text('Gelap'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) unawaited(saveVoltThemeMode(value));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({required Widget child}) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: child,
    );
  }

  Widget _infoRow(String label, String value) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final colors = Theme.of(context).colorScheme;
    final name = profile['full_name']?.toString().trim().isNotEmpty == true
        ? profile['full_name'].toString().trim()
        : 'Pengguna NOCT';
    final email = profile['email']?.toString() ?? '';
    final role = profile['role']?.toString() ?? '';
    final schoolLogoUrl = profile['school_logo_url']?.toString().trim() ?? '';
    final identity = profile['student_number']?.toString().trim().isNotEmpty == true
        ? profile['student_number'].toString()
        : profile['username']?.toString() ?? '-';

    return Scaffold(
      appBar: AppBar(title: const Text('Saya')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Switch berada di lapisan terluar tab Saya, sebelum panel profil.
          const NoctModeSelector(),
          const SizedBox(height: 18),
          _sectionCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.surfaceContainerHighest,
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/avatar_default.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.person_outline_rounded,
                        size: 38,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.onSurface,
                            fontSize: 18,
                            height: 1.15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (email.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _roleLabel(role),
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (schoolLogoUrl.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Image.network(
                      schoolLogoUrl,
                      width: 48,
                      height: 48,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _sectionCard(
            child: Column(
              children: [
                _infoRow('ID pengguna', identity),
                Divider(height: 1, color: colors.outlineVariant),
                _infoRow('Sekolah', profile['school_name']?.toString() ?? 'Sekolah'),
                Divider(height: 1, color: colors.outlineVariant),
                _infoRow('Kelas', profile['class_name']?.toString() ?? '-'),
                Divider(height: 1, color: colors.outlineVariant),
                _infoRow('Username', profile['username']?.toString() ?? '-'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _sectionCard(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              leading: Icon(Icons.switch_account_outlined, color: colors.onSurface),
              title: const Text('Kelola akun tersimpan', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(
                'Tambah akun atau pindah ke akun lain yang sesinya masih aktif.',
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const StudentLoginPage(showAccountChooser: true),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _sectionCard(
            child: SwitchListTile.adaptive(
              value: _kioskEnabled,
              onChanged: _saving ? null : _changeKiosk,
              activeThumbColor: colors.onPrimary,
              activeTrackColor: colors.primary,
              inactiveTrackColor: colors.surfaceContainerHighest,
              title: const Text('Kiosk Mode', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(
                'Preferensi layar terkunci ketika ujian mewajibkannya.',
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _themeCard(),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Mode Lock Task penuh memerlukan perangkat yang dikelola administrator perangkat. Pada perangkat pribadi, Android dapat hanya menawarkan Screen Pinning.',
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 10,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _sectionCard(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
              leading: const Icon(Icons.logout_rounded),
              title: const Text('Keluar dari akun', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(
                'Sesi akun tersimpan tetap tersedia untuk dipilih kembali.',
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _logout,
            ),
          ),
        ],
      ),
    );
  }
}
