import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../screens/learning_root_shell.dart';
import '../screens/sport_dashboard_page.dart';
import '../screens/student_login_page.dart';
import '../services/backend_service.dart';
import '../services/noct_account_service.dart';
import '../services/noct_mode_service.dart';
import '../theme/volt_theme.dart';

class NoctAuthGate extends StatelessWidget {
  const NoctAuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: NoctAccountService.sessionRevision,
      builder: (context, revision, _) {
        final auth = NoctAccountService.auth;
        return StreamBuilder<User?>(
          key: ValueKey('${NoctAccountService.activeAppName}:$revision'),
          stream: auth.authStateChanges(),
          initialData: auth.currentUser,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const _NoctLoadingPage();
            }
            final user = snapshot.data;
            if (user == null) {
              final platformBrightness = MediaQuery.platformBrightnessOf(context);
              return ValueListenableBuilder<ThemeMode>(
                valueListenable: voltThemeModeNotifier,
                builder: (context, themeMode, _) {
                  final brightness = themeMode == ThemeMode.system
                      ? platformBrightness
                      : themeMode == ThemeMode.dark
                          ? Brightness.dark
                          : Brightness.light;
                  final theme = buildVoltTheme(brightness: brightness);
                  final overlay = SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    systemNavigationBarColor: theme.scaffoldBackgroundColor,
                    statusBarIconBrightness: brightness == Brightness.dark
                        ? Brightness.light
                        : Brightness.dark,
                    systemNavigationBarIconBrightness:
                        brightness == Brightness.dark
                            ? Brightness.light
                            : Brightness.dark,
                    systemNavigationBarDividerColor: Colors.transparent,
                  );
                  return AnnotatedRegion<SystemUiOverlayStyle>(
                    value: overlay,
                    child: Theme(data: theme, child: const StudentLoginPage()),
                  );
                },
              );
            }
            return _AuthenticatedEntry(
              key: ValueKey('${NoctAccountService.activeAppName}:${user.uid}'),
            );
          },
        );
      },
    );
  }
}

class _AuthenticatedEntry extends StatefulWidget {
  const _AuthenticatedEntry({super.key});

  @override
  State<_AuthenticatedEntry> createState() => _AuthenticatedEntryState();
}

class _AuthenticatedEntryState extends State<_AuthenticatedEntry> {
  late Future<Map<String, dynamic>> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
  }

  Future<Map<String, dynamic>> _loadProfile() async {
    final profile = await BackendService.loadMyProfile();
    await NoctAccountService.rememberProfile(profile);
    return profile;
  }

  void _retry() {
    setState(() => _profileFuture = _loadProfile());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _NoctLoadingPage();
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return _ProfileLoadError(
            message: snapshot.error?.toString() ??
                'Profil akun tidak dapat dimuat.',
            onRetry: _retry,
            onSignOut: BackendService.signOut,
          );
        }

        final profile = snapshot.data!;
        return ValueListenableBuilder<NoctAppMode>(
          valueListenable: NoctModeController.mode,
          builder: (context, mode, _) {
            final Widget destination =
                mode == NoctAppMode.sport || profile['role'] == 'fitness_user'
                    ? SportDashboardPage(profile: profile)
                    : LearningRootShell(profile: profile);
            return ValueListenableBuilder<ThemeMode>(
              valueListenable: voltThemeModeNotifier,
              builder: (context, themeMode, _) {
                final platformBrightness = MediaQuery.platformBrightnessOf(context);
                final brightness = themeMode == ThemeMode.system
                    ? platformBrightness
                    : themeMode == ThemeMode.dark
                        ? Brightness.dark
                        : Brightness.light;
                final theme = buildVoltTheme(brightness: brightness);
                final overlay = SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: theme.scaffoldBackgroundColor,
                  statusBarIconBrightness: brightness == Brightness.dark
                      ? Brightness.light
                      : Brightness.dark,
                  systemNavigationBarIconBrightness:
                      brightness == Brightness.dark
                          ? Brightness.light
                          : Brightness.dark,
                  systemNavigationBarDividerColor: Colors.transparent,
                );
                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: overlay,
                  child: Theme(data: theme, child: destination),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _NoctLoadingPage extends StatelessWidget {
  const _NoctLoadingPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text('Menyiapkan NOCT...'),
          ],
        ),
      ),
    );
  }
}

class _ProfileLoadError extends StatelessWidget {
  const _ProfileLoadError({
    required this.message,
    required this.onRetry,
    required this.onSignOut,
  });

  final String message;
  final VoidCallback onRetry;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person_search_outlined, size: 48),
                const SizedBox(height: 12),
                const Text(
                  'Profil tidak dapat dimuat',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 18),
                FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
                TextButton(
                  onPressed: () async => onSignOut(),
                  child: const Text('Pilih akun lain'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
