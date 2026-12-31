# NOCT — fondasi dan integrasi mode Belajar/Olahraga

NOCT menyatukan aplikasi Versatile CBT dan modul Olahraga VoltStride dalam satu aplikasi Flutter. Mode Belajar mempertahankan UI dan alur CBT dengan palet teal lembut. Mode Olahraga memakai shell dan modul VoltStride dengan adaptasi maroon/ivory/charcoal.

## Akun dan mode
- Satu Firebase project bersama, role sekolah tetap diperiksa lewat profil Firestore.
- Login memakai email/password tanpa input kode sekolah.
- Multi-akun menyimpan metadata akun dan membiarkan Firebase SDK menyimpan sesi. Password tidak disimpan.
- Mode Belajar/Olahraga disimpan di SharedPreferences.

## Modul
- CBT: dashboard siswa/staf, ujian, monitoring, komunikasi, assignment, pengelolaan akun/sekolah, kiosk dan version gate.
- Olahraga: dashboard, GPS run/walk/cycle/interval/HIIT, route planner, HR BLE, steps, riwayat, grafik, progres, training plans, reminders, timer, akun dan ekspor.
- NOCT strength planner: program custom, multiple muscle groups, equipment, days, sets/reps/time/rest, timer dan checklist.

Lihat `docs/INVENTAR_FITUR_NOCT_PATCH10_ID.md` untuk daftar fitur dan batas Android/Web/AI/Strava.
