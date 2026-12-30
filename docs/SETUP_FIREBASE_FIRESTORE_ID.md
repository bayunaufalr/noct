# Panduan Firebase dan Firestore NOCT

## 1. Project Firebase

Fondasi NOCT memakai Firebase Project `versatile-cbt` supaya data CBT dan akun yang sudah ada dapat digunakan bersama. Jangan membuat project baru, menghapus aplikasi Firebase lama, atau menjalankan migrasi data sebelum ada rencana migrasi yang disetujui.

## 2. Identitas aplikasi Firebase

Daftarkan dua aplikasi di project `versatile-cbt`:

- Android: package name `com.bayunaufalr.noct` (jangan memakai `com.versatile.cbt`).
- Web: nickname `NOCT Web`.

Versatile CBT yang lama tetap terdaftar sebagai aplikasi Android terpisah. Firebase Android App ID NOCT berbeda dari App ID Versatile CBT meskipun keduanya memakai project yang sama.

Untuk Flutter Web, catat juga Auth domain dari konfigurasi Web Firebase. Gunakan nilai persis yang ditampilkan oleh Firebase, bukan menebak jika project memakai domain khusus.

## 3. GitHub Actions Secrets

Buka repository `bayunaufalr/noct` → Settings → Secrets and variables → Actions → New repository secret. Nama secret harus sama persis:

| Secret | Nilai |
|---|---|
| `NOCT_FIREBASE_API_KEY` | API key pada Firebase Project Settings / konfigurasi aplikasi |
| `NOCT_FIREBASE_ANDROID_APP_ID` | Firebase App ID untuk Android `com.bayunaufalr.noct` |
| `NOCT_FIREBASE_WEB_APP_ID` | Firebase App ID untuk aplikasi Web `NOCT Web` |
| `NOCT_FIREBASE_MESSAGING_SENDER_ID` | Sender ID dari Firebase Project Settings |
| `NOCT_FIREBASE_PROJECT_ID` | `versatile-cbt` |
| `NOCT_FIREBASE_AUTH_DOMAIN` | Auth domain yang ditampilkan pada konfigurasi Firebase Web |

Workflow Android memakai `NOCT_FIREBASE_ANDROID_APP_ID` dan meneruskannya sebagai `NOCT_FIREBASE_APP_ID` saat build. Workflow Web memakai `NOCT_FIREBASE_WEB_APP_ID`. Jangan menukar kedua App ID tersebut.

Konfigurasi Firebase client (API key dan App ID) memang digunakan oleh aplikasi client. Keamanan data tetap ditentukan oleh Firebase Authentication dan Firestore Security Rules. Jangan pernah menaruh Service Account JSON atau private key di APK, Web, source code, atau chat.

## 4. Pemisahan dokumen version gate

Kedua aplikasi menggunakan satu Firebase Project, tetapi wajib memakai dokumen versi berbeda agar rilis NOCT tidak memblokir Versatile CBT lama:

- Versatile CBT: `appConfig/version` (jangan diubah oleh rilis NOCT).
- NOCT: `appConfig/noctVersion`.

File `firestore.version-config.json` pada root repository adalah isi dokumen NOCT `appConfig/noctVersion`, bukan `appConfig/version`.

Setelah aturan Firestore yang mengizinkan pembacaan `noctVersion` diterapkan, buat dokumen `appConfig/noctVersion` dari Firebase Console dengan field:

- `latestVersion` — String `2.4.1`
- `latestBuildNumber` — Number `41` (angka, bukan String)
- `releaseNotes` — String sesuai file `firestore.version-config.json`

Jangan mengubah `appConfig/version` milik Versatile CBT.

## 5. Firestore Rules dan keselamatan data

`firestore.rules` pada repository memuat aturan CBT yang menjadi dasar. Sebelum menerapkan seluruh file melalui CLI, bandingkan dengan Rules yang sedang aktif di Firebase Console. Deploy dari CLI mengganti aturan aktif untuk database yang dituju; jangan menimpa perubahan yang lebih baru di Console secara tidak sengaja.

Perubahan yang diperlukan untuk pemisahan version gate hanya pada blok `/appConfig/{configId}`:

```text
allow get: if configId in ['version', 'noctVersion'];
allow list, create, update, delete: if false;
```

Pertahankan aturan koleksi lain yang sudah aktif. Setelah dipastikan tidak ada perubahan live yang hilang, deploy rules dan indexes memakai Firebase CLI dari root repository atau Firebase Console. Uji akses baca `appConfig/noctVersion` tanpa login dan pastikan klien tidak bisa menulis dokumen tersebut.

**Penting:** Rules pada tahap ini masih merupakan Rules CBT. Aturan koleksi olahraga per pengguna belum ditambahkan karena struktur data olahraga belum dimigrasikan ke Firestore. Jangan menyimpan data olahraga cloud sampai rules kepemilikan `uid` ditambahkan dan diuji.

## 6. Authentication Web

Firebase Console → Authentication → Settings → Authorized domains. Saat Web di-deploy, pastikan domain Hosting NOCT (`versatile-cbt.web.app` atau domain final yang dipilih) ada di daftar Authorized domains. Jangan menambahkan domain yang tidak Anda miliki.

Pastikan Sign-in method Email/Password diaktifkan jika login NOCT memang memakai metode itu.

## 7. Hosting Web

Workflow `build-web.yml` saat ini membuat artifact `noct-web`. Deploy Hosting hanya berjalan bila `NOCT_FIREBASE_TOKEN` tersedia. Untuk tahap awal, bangun artifact lebih dahulu; konfigurasi deployment aman dapat ditambahkan sesudah secret service-account / deployment identity dibuat dengan izin minimum. Jangan menggunakan Service Account JSON di aplikasi client.
