import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'app_branding.dart';
import 'firebase_options.dart';
import 'services/app_language_service.dart';
import 'services/noct_account_service.dart';
import 'services/noct_mode_service.dart';
import 'theme/volt_theme.dart';
import 'widgets/app_version_gate.dart';
import 'widgets/noct_auth_gate.dart';
import 'widgets/noct_splash_gate.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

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
      builder: (context, locale, _) => ValueListenableBuilder<ThemeMode>(
        valueListenable: voltThemeModeNotifier,
        builder: (context, themeMode, _) => MaterialApp(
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
          theme: buildVoltTheme(brightness: Brightness.light),
          darkTheme: buildVoltTheme(brightness: Brightness.dark),
          themeMode: themeMode,
          builder: (context, child) => onlineReady
              ? AppVersionGate(child: child ?? const SizedBox.shrink())
              : child ?? const SizedBox.shrink(),
          home: NoctSplashGate(
            child: onlineReady ? const NoctAuthGate() : const SetupRequiredPage(),
          ),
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
