# Status integrasi NOCT

## Shell aplikasi utama
- `NoctAuthGate` mengarahkan akun berdasarkan profil dan mode yang dipilih.
- Mode Olahraga memiliki shell lima tab ala VoltStride.
- Mode Belajar mempertahankan dashboard dan fungsi CBT.
- Mode aktif disimpan lokal agar tetap diingat saat aplikasi dibuka kembali.
- Akun tersimpan memakai instance Firebase Auth bernama per akun; password tidak disimpan.

## Modul VoltStride di proyek utama
Semua file Dart VoltStride yang bukan halaman Firebase setup/login/splash lama sudah tersedia di `lib/features/`, `lib/screens/`, `lib/services/`, `lib/models/`, dan `lib/theme/`. Login dan Firebase setup dialihkan ke layanan NOCT bersama; splash diganti splash NOCT. Native HR BLE, step events, alarm/reminder, settings, dan ekspor file diintegrasikan pada MainActivity NOCT.

## Modul CBT dipertahankan
Dashboard siswa, admin/guru, exam engine, question input/content, version gate, school roles, assignment, notification, discussion, monitoring, access logging, kiosk/immersive exam, admin workspace, dan panel Streamlit dipertahankan. Firestore Rules dari PATCH 07 tetap memisahkan data olahraga per UID.

## Status pengujian
- Patch ini belum dijalankan pada Flutter SDK dalam lingkungan pembuat ZIP.
- Pengguna perlu menjalankan `flutter pub get`, `flutter analyze`, dan `flutter test`.
- Build APK dan Web dilakukan melalui GitHub Actions saja.
- BLE, pedometer, native reminder, GPS background, kiosk dan security native harus diuji pada perangkat Android nyata.
- Web perlu diuji pada workflow Web terpisah.
