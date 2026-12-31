# Inventaris fitur NOCT — Versatile CBT + VoltStride

Dokumen ini membandingkan fitur dari dua sumber yang diunggah dengan modul yang dibawa ke proyek Flutter utama NOCT. Semua modul Dart VoltStride selain layar login/Firebase setup/splash yang diganti oleh alur NOCT tersedia di `lib/features/`, `lib/screens/` dan `lib/services/`. Sumber asli kedua aplikasi tetap disimpan di `legacy_sources/` sebagai pembanding dan jalur pemulihan.

## A. Versatile CBT — fitur dari sumber CBT

### Akun, peran, dan organisasi
- Login Firebase email/password; formulir NOCT tidak meminta kode sekolah. Untuk akun sekolah, `schoolCode` tetap dibaca dari profil Firestore dan dipakai untuk membatasi tenant.
- Role siswa, guru, admin sekolah, super administrator, dan platform administrator.
- Profil pengguna, perubahan password, persetujuan pencatatan akses, pemeriksaan versi aplikasi, dan sign out.
- Pengelolaan sekolah serta akun siswa/guru oleh pihak yang berwenang.
- Pengaturan hak akses guru berdasarkan mata pelajaran dan sekolah.

### Ujian dan penilaian
- Dashboard siswa untuk melihat ujian yang tersedia, ujian mendatang/aktif, dan riwayat.
- Dashboard admin/guru dengan daftar ujian, histori, hasil, serta monitoring peserta yang sedang mengerjakan.
- Membuat dan mengubah paket/ujian; target kelas, jadwal, durasi, batas percobaan, PIN/password ujian, status publikasi, dan pengaturan hasil sesuai field yang tersedia di sumber.
- Model paket soal dan tipe soal pilihan tunggal, pilihan jamak, benar/salah, mencocokkan pasangan, serta esai/manual sesuai komponen input dan mesin penilaian.
- Dukungan gambar/konten matematika, rumus, pembahasan, dan data kunci jawaban yang dipisahkan dari paket siswa.
- Utilitas admin untuk impor dokumen PDF/DOCX menjadi paket soal serta ekspor JSON, DOCX, dan PDF; struktur JSON contoh tersedia di folder `docs/` dan `examples/`.
- Pengerjaan ujian dengan timer, pemuatan soal, penyimpanan jawaban, pengumpulan jawaban, kalkulasi hasil, dan histori percobaan.
- Penilaian: skor otomatis untuk soal objektif, dukungan nilai parsial atau all-or-nothing pada tipe tertentu, penilaian manual yang dapat menunggu guru, serta estimasi Rasch/IRT ketika butir telah dikalibrasi.
- Pengawasan ujian: pemantauan percobaan, status, sisa waktu, event aktivitas, dan tindakan force-end oleh staf yang berwenang.
- Mode kiosk/immersive dan proteksi ujian. Status bar/navigasi Android tetap normal di luar halaman ujian; halaman ujian yang mengaktifkan mode immersive dan memulihkannya ketika ujian selesai/keluar.

### Komunikasi dan administrasi
- Tugas/assignment, pengumpulan tugas, lampiran, unduh lampiran, penilaian, dan pemberitahuan siswa.
- Ruang diskusi, pesan diskusi, dan panel komunikasi admin/guru.
- Panel admin Streamlit serta utilitas impor soal, scoring, role labels, dan lampiran.
- Firestore Rules dan indeks CBT yang dipertahankan; koleksi dan hak akses tidak boleh diganti dengan aturan publik.

## B. VoltStride — fitur dari sumber asli

### Navigasi dan beranda
- Tiga tombol utama yang selalu terlihat: Beranda, Rekam (aksi utama yang dibuat menonjol), dan Saya. Ikon panah di atas bilah membuka menu ke atas untuk Rute, Lainnya, Riwayat, Latihan Kekuatan, dan Timer.
- Dashboard dengan ringkasan aktivitas minggu ini, kalender ritme latihan, jarak/durasi/elevasi mingguan, aktivitas terbaru, dan sesi rencana hari ini.
- Bilah navigasi NOCT memakai shell yang sama untuk Belajar dan Olahraga, dengan tombol utama lebih proporsional dan area Rekam tetap menonjol di tengah.

### Perekaman aktivitas
- Rekam lari, jalan, sepeda, interval, dan HIIT; pilihan indoor/outdoor.
- GPS, jejak rute, kualitas/akurasi GPS, jarak, waktu berjalan/bergerak, pace, kecepatan, elevasi, split per kilometer, lap 100 meter, dan metrik aktivitas yang tersedia.
- Target jarak/durasi/pace, rencana interval berbasis waktu atau jarak, pengulangan, pemulihan, serta panduan pacer dan notifikasi pace.
- Pengelolaan sesi aktif: rekaman tidak boleh tumpang tindih, dapat diminimalkan lalu dilanjutkan, serta memiliki banner sesi yang masih merekam.
- Sensor denyut jantung Bluetooth Low Energy dan sensor langkah Android, dengan izin perangkat yang sesuai.

### Rute, histori, dan analisis
- Perencana rute pada peta dengan lokasi perangkat dan titik rute.
- Riwayat aktivitas, detail rekaman, tampilan rute di peta, grafik pace/kecepatan/elevasi/denyut jantung, zona detak jantung, split, segmen, dan ringkasan metrik.
- Poster/halaman berbagi aktivitas, ekspor file TCX untuk impor manual ke layanan seperti Strava, dan ekspor/impor cadangan riwayat JSON.
- Penyimpanan riwayat lokal SQLite dan sinkronisasi Cloud Firestore per UID; data lokal tetap disimpan ketika sinkronisasi gagal.
- Grafik kemajuan, personal records, evaluasi aktivitas, prediksi waktu lomba, serta perkiraan pemulihan berdasarkan data aktivitas.

### Rencana latihan, pengingat, dan akun
- Rencana latihan multi-hari dengan tujuan, tanggal mulai, durasi, target, jadwal hari latihan, intensitas, dan evaluasi rencana.
- Ekspor data/prompt anonim dan impor JSON rencana latihan hasil AI. Ini adalah alur bantu AI berbasis file; bukan koneksi otomatis ke penyedia model AI.
- Pengingat jadwal rutin atau tanggal tertentu, status selesai/tidak selesai, pencatatan aktivitas, dan pengulangan notifikasi Android.
- Timer/stopwatch, timer interval, dan timer ronde tinju/agility dengan hitung mundur, ronde, waktu istirahat, jeda, skip, getaran, dan bunyi alarm pada Android.
- Halaman akun VoltStride: foto profil, data tubuh, ringkasan latihan, statistik, histori aktivitas, pengingat/rencana, status sinkronisasi cloud, ekspor subset data latihan, privasi, pengaturan bahasa Indonesia/Inggris, dan tema terang/gelap/sistem. Switch Belajar/Olahraga berada di bagian paling atas tab Saya.

## C. Fitur tambahan NOCT yang bukan fitur asli VoltStride/CBT
- Switch mode Belajar/Olahraga yang disimpan lokal dan tersedia di halaman Saya/profil; untuk admin/guru juga tersedia pada area dashboard.
- Login tanpa mengetik kode sekolah; identitas sekolah tetap diperiksa dari profil untuk akun CBT.
- Sesi Firebase persisten dan daftar beberapa akun di perangkat. Password tidak disimpan. Akun yang masih memiliki sesi aktif dapat dipilih tanpa mengetik ulang password; akun yang benar-benar di-logout perlu login ulang.
- Pendaftaran akun mandiri khusus olahraga dengan role `fitness_user`, tanpa membuat role siswa/guru/admin.
- Penyusun program latihan kekuatan mandiri: tujuan massa otot/kekuatan/kebugaran/lari, pilihan beberapa kelompok otot, opsi pakai/tanpa alat, daftar alat, jadwal mingguan, tambah/hapus/urutkan gerakan, set, repetisi atau durasi, istirahat, perkiraan waktu, edit/hapus preset, timer, checklist sesi, serta penyimpanan sesi per UID.
- Kedua mode memakai palet netral hitam-putih, ivory, dan charcoal seperti gaya VoltStride awal. Mode terang/gelap/sistem dapat diubah dari tab Saya dan diterapkan secara konsisten ke CBT maupun Olahraga.

## D. Batas platform dan integrasi eksternal
- GPS browser memerlukan HTTPS dan izin lokasi. Peta membutuhkan koneksi internet untuk tile peta.
- BLE heart rate kompatibel, pedometer Android, layanan foreground, alarm/notifikasi sistem persisten, getar, penyimpanan Downloads native, deteksi screenshot/overlay, dan kiosk ujian adalah kemampuan Android/perangkat; tidak semua tersedia pada Web. Integrasi layanan kesehatan/vendor wearable khusus seperti Huawei Health tidak boleh dianggap aktif tanpa konektor/vendor SDK dan pengujian tersendiri.
- Pada Web, riwayat lokal disiapkan melalui SQLite WASM/IndexedDB dan berbagi file bergantung dukungan browser.
- Ekspor TCX dapat diimpor manual ke Strava. `StravaApiClient` ada sebagai service sumber, tetapi alur OAuth/sinkronisasi otomatis belum boleh diklaim aktif tanpa konfigurasi dan pengujian tersendiri.
- Alur AI VoltStride menyiapkan prompt/data dan mengimpor JSON hasil AI; belum memanggil model AI otomatis di dalam aplikasi.
- Rekomendasi bekal/makanan sebelum-selama-sesudah latihan dengan gram dan estimasi nutrisi adalah fitur tambahan NOCT yang masih perlu dibangun terpisah; ini bukan fitur yang ditemukan pada sumber VoltStride.

## E. Status integrasi dan pengujian
- Modul VoltStride sudah disalin ke proyek utama dan dihubungkan ke shell Olahraga; mode Belajar memakai shell navigasi utama yang serupa. Tiga tombol utama Beranda/Rekam/Saya selalu terlihat, sedangkan tab lain dibuka melalui menu yang mengembang ke atas. Tiga halaman sumber yang diganti adalah halaman login/Firebase setup/splash lama; fungsinya dialihkan ke login NOCT bersama, pendaftaran olahraga, konfigurasi Firebase bersama, dan splash NOCT.
- Kode native Android memasangkan kanal sensor/pengingat VoltStride dengan kanal keamanan CBT pada MainActivity NOCT.
- File legacy tetap disimpan untuk audit. Fitur Android perlu diuji di perangkat fisik; web perlu diuji lewat workflow Web.
- PATCH 14 belum diklaim lulus `flutter analyze`, `flutter test`, APK build, Web build, atau pengujian perangkat. Setelah ZIP dipasang, jalankan analyze/test lokal seperti biasa; APK dan Web hanya dibangun lewat GitHub Actions.
- `permission-denied` pada Penugasan/Notifikasi/Diskusi masih perlu diverifikasi terhadap data Firestore aktual. Rules mempertahankan batas sekolah/kelas/mapel dan mendukung alias field lama, tetapi query klien tetap memerlukan field canonical. Jangan membuat aturan baca publik sebagai jalan pintas.
