import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan daftar akun di perangkat tanpa menyimpan password.
/// Setiap akun memakai instance FirebaseApp bernama sendiri sehingga sesi
/// Firebase Auth masing-masing dapat dipulihkan oleh SDK Firebase.
class SavedNoctAccount {
  const SavedNoctAccount({
    required this.appName,
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
  });

  final String appName;
  final String uid;
  final String email;
  final String displayName;
  final String role;

  Map<String, dynamic> toJson() => {
        'appName': appName,
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'role': role,
      };

  factory SavedNoctAccount.fromJson(Map<String, dynamic> json) {
    return SavedNoctAccount(
      appName: json['appName']?.toString() ?? Firebase.app().name,
      uid: json['uid']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
    );
  }
}

class NoctAccountService {
  NoctAccountService._();

  static const String _accountsKey = 'noct.saved_accounts.v1';
  static const String _activeAppKey = 'noct.active_firebase_app.v1';
  static const String _guestAppName = 'noct-guest-session';

  static SharedPreferences? _preferences;
  static FirebaseApp? _activeApp;
  static List<SavedNoctAccount> _savedAccounts = [];

  /// Berubah setiap kali akun aktif berpindah atau status login berubah.
  static final ValueNotifier<int> sessionRevision = ValueNotifier<int>(0);

  static FirebaseApp get activeApp => _activeApp ?? Firebase.app();
  static String get activeAppName => activeApp.name;
  static FirebaseAuth get auth => FirebaseAuth.instanceFor(app: activeApp);
  static FirebaseFirestore get db =>
      FirebaseFirestore.instanceFor(app: activeApp);
  static List<SavedNoctAccount> get savedAccounts =>
      List<SavedNoctAccount>.unmodifiable(_savedAccounts);

  static Future<void> initialize() async {
    _preferences = await SharedPreferences.getInstance();
    _loadSavedAccounts();

    final defaultApp = Firebase.app();
    final requestedAppName =
        _preferences?.getString(_activeAppKey) ?? defaultApp.name;
    _activeApp = await _findOrCreateApp(requestedAppName);

    final currentUser = auth.currentUser;
    if (currentUser != null) {
      await _upsertAccount(
        uid: currentUser.uid,
        email: currentUser.email ?? '',
        displayName: currentUser.displayName ?? '',
        role: '',
        appName: activeAppName,
      );
    }
    sessionRevision.value++;
  }

  static void _loadSavedAccounts() {
    final raw = _preferences?.getString(_accountsKey);
    if (raw == null || raw.isEmpty) {
      _savedAccounts = [];
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        _savedAccounts = [];
        return;
      }
      _savedAccounts = decoded
          .whereType<Map>()
          .map((item) => SavedNoctAccount.fromJson(
                Map<String, dynamic>.from(item),
              ))
          .where((item) => item.email.isNotEmpty && item.appName.isNotEmpty)
          .toList();
    } catch (_) {
      _savedAccounts = [];
    }
  }

  static Future<void> _persistAccounts() async {
    await _preferences?.setString(
      _accountsKey,
      jsonEncode(_savedAccounts.map((item) => item.toJson()).toList()),
    );
  }

  static Future<FirebaseApp> _findOrCreateApp(String appName) async {
    final defaultApp = Firebase.app();
    if (appName == defaultApp.name || appName == '[DEFAULT]') {
      return defaultApp;
    }
    for (final app in Firebase.apps) {
      if (app.name == appName) return app;
    }
    try {
      return await Firebase.initializeApp(
        name: appName,
        options: defaultApp.options,
      );
    } on FirebaseException catch (error) {
      if (error.code == 'duplicate-app') {
        return Firebase.app(appName);
      }
      rethrow;
    }
  }

  static String _appNameForEmail(String email) {
    final digest = sha256.convert(utf8.encode(email)).toString();
    return 'noct-account-${digest.substring(0, 18)}';
  }

  static Future<void> _setActiveApp(
    FirebaseApp app, {
    bool notify = true,
  }) async {
    _activeApp = app;
    await _preferences?.setString(_activeAppKey, app.name);
    if (notify) sessionRevision.value++;
  }

  /// Login pertama memakai Firebase App default. Akun berikutnya memakai
  /// Firebase App bernama stabil berdasarkan email. Password tidak disimpan.
  static Future<UserCredential> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw ArgumentError('E-mail dan password wajib diisi.');
    }

    final existing = _savedAccounts.where(
      (account) => account.email.toLowerCase() == normalizedEmail,
    );
    final appName = existing.isNotEmpty
        ? existing.first.appName
        : (_savedAccounts.isEmpty &&
                FirebaseAuth.instance.currentUser == null
            ? Firebase.app().name
            : _appNameForEmail(normalizedEmail));

    final app = await _findOrCreateApp(appName);
    // Beri tahu NoctAuthGate bahwa instance Firebase yang diawasi berubah.
    // Stream baru akan tetap menampilkan login sampai Firebase mengirim user.
    await _setActiveApp(app, notify: true);

    try {
      final credential = await auth.signInWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      return credential;
    } catch (_) {
      rethrow;
    }
  }

  /// Membuat akun baru pada FirebaseApp terpisah jika perangkat sudah
  /// menyimpan akun lain. Ini menjaga sesi akun yang sedang aktif tetap utuh.
  static Future<UserCredential> createAccountWithPassword({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw ArgumentError('E-mail dan password wajib diisi.');
    }
    final existing = _savedAccounts.where(
      (account) => account.email.toLowerCase() == normalizedEmail,
    );
    final appName = existing.isNotEmpty
        ? existing.first.appName
        : (_savedAccounts.isEmpty && FirebaseAuth.instance.currentUser == null
            ? Firebase.app().name
            : _appNameForEmail(normalizedEmail));
    final app = await _findOrCreateApp(appName);
    await _setActiveApp(app, notify: true);
    return auth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );
  }

  /// Mengaktifkan akun yang sesi Firebase-nya masih tersimpan di perangkat.
  /// Mengembalikan false jika akun pernah logout / sesi tidak lagi tersedia.
  static Future<bool> activateSavedAccount(
    SavedNoctAccount account,
  ) async {
    final previousApp = activeApp;
    final app = await _findOrCreateApp(account.appName);
    await _setActiveApp(app, notify: false);

    User? user = auth.currentUser;
    if (user == null) {
      try {
        user = await auth
            .authStateChanges()
            .where((candidate) => candidate != null)
            .first
            .timeout(const Duration(seconds: 20));
      } catch (_) {
        user = null;
      }
    }

    if (user == null || user.uid != account.uid) {
      // Pemulihan akun gagal: kembalikan pointer ke sesi yang sedang aktif.
      // Jangan biarkan aplikasi tertinggal pada FirebaseApp kosong.
      await _setActiveApp(previousApp, notify: false);
      return false;
    }

    sessionRevision.value++;
    return true;
  }

  static Future<void> rememberProfile(Map<String, dynamic> profile) async {
    final user = auth.currentUser;
    if (user == null) return;
    await _upsertAccount(
      uid: user.uid,
      email: user.email ?? profile['email']?.toString() ?? '',
      displayName: profile['full_name']?.toString() ??
          user.displayName ??
          '',
      role: profile['role']?.toString() ?? '',
      appName: activeAppName,
    );
  }

  static Future<void> _upsertAccount({
    required String uid,
    required String email,
    required String displayName,
    required String role,
    required String appName,
  }) async {
    if (email.trim().isEmpty) return;
    final account = SavedNoctAccount(
      appName: appName,
      uid: uid,
      email: email.trim().toLowerCase(),
      displayName: displayName.trim().isEmpty ? email.trim() : displayName.trim(),
      role: role,
    );
    _savedAccounts.removeWhere(
      (item) => item.appName == appName || item.email == account.email,
    );
    _savedAccounts.insert(0, account);
    await _persistAccounts();
  }

  static void notifySessionChanged() {
    sessionRevision.value++;
  }

  /// Menonaktifkan akun yang sedang dipakai tanpa menghapus sesi Firebase-nya.
  /// Ini membuat pengguna dapat memilih kembali akun tersimpan tanpa memasukkan
  /// email/password setiap kali berpindah. Penghapusan sesi permanen hanya
  /// dilakukan melalui forgetAccount().
  static Future<void> signOutActive() async {
    final guestApp = await _findOrCreateApp(_guestAppName);
    await _setActiveApp(guestApp, notify: true);
  }

  /// Menghapus kartu akun dari perangkat. Tidak menghapus akun Firebase.
  static Future<void> forgetAccount(SavedNoctAccount account) async {
    final app = await _findOrCreateApp(account.appName);
    await FirebaseAuth.instanceFor(app: app).signOut();
    _savedAccounts.removeWhere((item) => item.appName == account.appName);
    await _persistAccounts();
    if (_activeApp?.name == account.appName) {
      _activeApp = Firebase.app();
      await _preferences?.setString(_activeAppKey, Firebase.app().name);
    }
    sessionRevision.value++;
  }

  static bool get isWeb => kIsWeb;
}
