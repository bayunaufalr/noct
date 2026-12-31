import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kiosk_mode/kiosk_mode.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'app_branding.dart';
import 'app_theme.dart';
import 'firebase_options.dart';
import 'services/app_language_service.dart';
import 'services/noct_account_service.dart';
import 'services/noct_mode_service.dart';
import 'theme/volt_theme.dart';
import 'widgets/app_version_gate.dart';
import 'widgets/blue_status_bar.dart';
import 'widgets/noct_auth_gate.dart';
import 'widgets/noct_splash_gate.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> _requestApplicationExit() async {
  // Dialog yang dibuat dari Navigator berada di belakang layar gerbang versi.
  // Saat diblokir, tombol keluar harus langsung berfungsi.
  if (appVersionGateBlocked.value) {
    await SystemNavigator.pop();
    return;
  }
  var kioskIsEnabled = false;
  try {
    kioskIsEnabled = await getKioskMode() == KioskMode.enabled;
  } catch (_) {
    // Jika status tidak dapat diperiksa, dialog keluar tetap ditampilkan.
  }

  final currentContext = appNavigatorKey.currentContext;
  if (currentContext == null || !currentContext.mounted) return;

  final leave = await showDialog<bool>(
    context: currentContext,
    builder: (dialogContext) => AlertDialog(
      title: const Text(
        'Keluar dari Ujian?',
        textAlign: TextAlign.left,
        style: TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.w800,
        ),
      ),
      content: const Text(
        'Apakah anda yakin ingin keluar dari aplikasi ujian?',
        textAlign: TextAlign.left,
        style: TextStyle(color: Colors.black),
      ),
      actionsAlignment: MainAxisAlignment.end,
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 20, 12),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFF2E7D32)),
          child: const Text('TIDAK', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFF2E7D32)),
          child: const Text('YA, KELUAR', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );

  if (leave != true) return;
  if (kioskIsEnabled) {
    final context = appNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kiosk Mode sedang aktif. Hubungi pengawas untuk keluar.'),
        ),
      );
    }
    return;
  }
  await SystemNavigator.pop();
}

Future<void> _goBack() async {
  // Gerbang versi berada di atas seluruh halaman Navigator. Ketika versi
  // ditolak, jangan membuka dialog di belakang lapisan tersebut.
  if (appVersionGateBlocked.value) {
    await SystemNavigator.pop();
    return;
  }
  final navigator = appNavigatorKey.currentState;
  if (navigator != null && navigator.canPop()) {
    await navigator.maybePop();
    return;
  }
  await _requestApplicationExit();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Status bar dan navigasi tetap terlihat di seluruh aplikasi.
  // Mode layar penuh hanya diaktifkan oleh ExamPage selama ujian berlangsung.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  await initializeDateFormatting('id_ID');
  await loadVoltThemeMode();
  await AppLanguageService.load();
  await NoctModeController.initialize();
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }

  var firebaseReady = false;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    await NoctAccountService.initialize();
    firebaseReady = true;
  } catch (error) {
    debugPrint('Firebase belum terkonfigurasi: $error');
  }

  runApp(NoctApp(onlineReady: firebaseReady));
}

class NoctApp extends StatelessWidget {
  const NoctApp({super.key, required this.onlineReady});
  final bool onlineReady;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: AppLanguageService.localeNotifier,
      builder: (context, locale, _) => MaterialApp(
      navigatorKey: appNavigatorKey,
      locale: locale,
      supportedLocales: const [Locale('id'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      title: AppBranding.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: warnaLatar,
        colorScheme: ColorScheme.fromSeed(seedColor: warnaUtama, primary: warnaUtama, surface: Colors.white),
        appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: Color(0xFF202124), elevation: 0, centerTitle: false),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: Color(0xFFD9E0EA))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: Color(0xFFD9E0EA))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: warnaUtama, width: 1.5)),
        ),
      ),
      builder: (context, child) => ValueListenableBuilder<NoctAppMode>(
        valueListenable: NoctModeController.mode,
        builder: (context, activeMode, _) => Column(
          children: [
            Expanded(
              child: onlineReady
                  ? AppVersionGate(child: child ?? const SizedBox.shrink())
                  : child ?? const SizedBox.shrink(),
            ),
            if (activeMode == NoctAppMode.learning)
              const BlueStatusBar(
                showExit: true,
                onExit: _requestApplicationExit,
                onBack: _goBack,
              ),
          ],
        ),
      ),
      home: NoctSplashGate(
        child: onlineReady ? const NoctAuthGate() : const SetupRequiredPage(),
      ),
      ),
    );
  }
}

class SetupRequiredPage extends StatelessWidget {
  const SetupRequiredPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Image.asset(AppBranding.logoAsset, width: 180),
            const SizedBox(height: 24),
            Text('${AppBranding.appName} belum terhubung ke Firebase', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19)),
            const SizedBox(height: 10),
            const Text('Lengkapi konfigurasi Firebase Android/Web melalui dart-define, lalu build ulang aplikasi.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, height: 1.5)),
          ]),
        ),
      ),
    );
  }
}
