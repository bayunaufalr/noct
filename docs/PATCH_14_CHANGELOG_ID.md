# NOCT PATCH 14 — Ringkasan Perubahan

## UI dan navigasi
- Mode Belajar memakai shell navigasi global yang selaras dengan VoltStride.
- Bilah bawah hanya menampilkan Beranda, Rekam, dan Saya; panah membuka menu tambahan ke arah atas.
- Tombol Rekam tetap paling menonjol dan membuka aksi yang relevan dengan mode aktif.
- Latihan kekuatan dan Timer tetap berada di dalam mode Olahraga, bukan mode/aplikasi baru.
- Switch Belajar/Olahraga ditempatkan di bagian paling atas tab Saya pada kedua mode, mengikuti referensi segmented control.
- Tema Belajar dan Olahraga memakai palet hitam-putih, ivory, dan charcoal yang adaptif untuk terang/gelap.
- Perbaikan tata letak kartu program latihan agar tujuan dan otot target sejajar dua kolom, sedangkan metadata dibungkus.

## CBT dan alur navigasi
- Dashboard siswa memakai callback shell untuk Penugasan, Notifikasi, dan Diskusi; tindakan ini tidak mendorong route baru atau memanggil pop Navigator.
- Tab komunikasi diberi key berdasarkan tab pilihan agar tab tujuan selalu terbuka dengan benar.
- Pengiriman tugas mendukung nama field target kelas camelCase dan snake_case.
- Rencana belajar pribadi tersedia pada mode Belajar.
- Halaman dashboard, detail ujian, hasil, input soal, penugasan, notifikasi, diskusi, dan workspace admin memakai warna ColorScheme VoltStride.

## Akun
- Pemulihan akun tersimpan memvalidasi UID sebelum mengganti sesi aktif.
- Jika pemulihan sesi gagal, pointer akun aktif dikembalikan ke akun sebelumnya.
- Logout dari tab Saya beralih ke sesi tamu tanpa menghapus sesi Firebase akun tersimpan.
- Password tidak disimpan di SharedPreferences.

## Firestore
- Rules mendukung alias field profil/konten camelCase dan snake_case sambil mempertahankan pembatasan per sekolah, kelas, dan mata pelajaran.
- Rules olahraga tetap membatasi data berdasarkan UID.
- Permission-denied tetap perlu diverifikasi terhadap field dan dokumen Firestore aktual. Query klien memakai field canonical, jadi dokumen legacy yang hanya memiliki snake_case perlu dimigrasikan atau query-nya disesuaikan. Jangan membuka akses baca untuk semua pengguna yang login.

## Versi
- `2.4.7+47`
- Dokumen remote: `appConfig/noctVersion`
