# Metodologi latihan lokal NOCT — Patch 17

## Program interval

Patch menambahkan sesi interval aerobik terarah 4 × 3 menit dengan pemulihan aktif yang sama panjang. Ini bukan protokol Norwegian 4×4 penuh dan tidak menggunakan target denyut jantung maksimum. Gunakan intensitas terkendali dengan talk test (masih dapat mengucapkan frasa pendek), setelah fondasi aktivitas terbentuk, dan dengan arahan pelatih/orang dewasa. Hentikan bila ada pusing, nyeri, atau sesak yang tidak biasa. Program tidak menjanjikan peningkatan VO₂max tertentu.

Protokol Norwegian 4×4 yang dikenal dalam literatur adalah format intensif yang diteliti pada orang dewasa (contoh studi memakai 4 × 4 menit pada sekitar 90–95% HR maksimum dengan pemulihan aktif). Hasil dari sampel dewasa tidak otomatis berlaku untuk remaja; karena itu NOCT tidak menjadikannya program default, tidak menerapkan 90–95% HR maksimum, dan tidak mengatur zona HR maksimum. Custom interval dibatasi maksimal 3 menit kerja, pemulihan minimal sama lama, maksimal 6 ulangan, pemanasan/pendinginan 5–15 menit.

## Target 3.000 meter / 12 menit

Perhitungan matematis:
- Pace rata-rata = 12 menit ÷ 3 km = 4:00 menit/km.
- Kecepatan rata-rata = 3 km ÷ 0,2 jam = 15 km/jam.

Angka ini adalah parameter target, bukan saran untuk menguji kemampuan maksimal setiap hari. Hasil tes 12 menit yang dicatat manual di lintasan terukur lebih dapat dibandingkan. Estimasi ekuivalensi dari sesi latihan 10–30 menit tetap diberi label perkiraan, bukan hasil tes resmi atau VO₂max.

## Progres latihan otot

Dashboard menghitung:
- sesi latihan yang selesai dalam 7 hari terakhir dibanding target mingguan 1–3 sesi;
- jumlah gerakan yang dicentang selesai;
- jumlah set terencana pada gerakan yang dicentang selesai.

Jumlah set adalah data rencana/checklist, bukan ukuran langsung pertumbuhan otot, massa otot, atau kekuatan maksimal. Program mengutamakan teknik, beban yang dapat dikendalikan, serta pemulihan.

## Alarm batas detak jantung (HR)

Alarm hanya dapat diaktifkan saat sensor Bluetooth Heart Rate tersambung dan nilai batas telah diatur. Ketika BPM mencapai batas, aplikasi mengirim peringatan suara/getar/notifikasi. Alarm tidak mengendalikan kecepatan atau menghentikan tubuh secara otomatis dan bukan alat medis. Jika sensor terputus, alarm dinonaktifkan untuk sisa sesi, BPM terakhir dibersihkan, dan pengguna diberi peringatan. Koneksi ulang tidak menyalakan alarm kembali secara diam-diam; pengguna perlu mengaturnya pada sesi berikutnya.

## Pengingat

Pengingat belajar menyimpan judul, topik, durasi, catatan, waktu, dan status pengingat. Pengingat lari dan program kekuatan tetap menggunakan notifikasi lokal perangkat. Pacer dan notifikasi status saat aktivitas tetap dipertahankan. Notifikasi yang dijadwalkan lewat `flutter_local_notifications` tersedia pada platform plugin (terutama APK Android); Web menyimpan jadwal tetapi belum mengirim browser push.

## Rekomendasi umum untuk remaja

WHO menyarankan aktivitas fisik rata-rata 60 menit per hari pada tingkat sedang hingga berat, dengan aktivitas penguatan otot dan tulang setidaknya tiga hari per minggu, serta peningkatan bertahap sesuai usia dan kemampuan. AAP menekankan teknik yang tepat, instruksi/pengawasan yang memenuhi syarat, mulai dengan resistensi rendah, dan progres bertahap pada latihan kekuatan remaja.

Referensi:
- WHO: https://www.ncbi.nlm.nih.gov/books/NBK566046/
- AAP: https://publications.aap.org/pediatrics/article/145/6/e20201011/76942/Resistance-Training-for-Children-and-Adolescents
- Norwegian 4×4 adult research example: https://pubmed.ncbi.nlm.nih.gov/17414804/
- Flutter Local Notifications 19.5.0: https://pub.dev/packages/flutter_local_notifications/versions/19.5.0

## Pengingat latihan
Pusat pengingat menyediakan jadwal mingguan/tanggal tertentu, durasi, interval pengulangan, aktivitas, dan pencatatan selesai/tidak terlaksana. Pengingat latihan kekuatan dapat dipilih sebagai kategori terpisah dari lari.


## Batas program kekuatan yang digunakan
Program baru menggunakan default 2 set × 10 repetisi. Pengaturan menyediakan 1–4 set, 8–12 repetisi, atau 10–60 detik untuk gerakan berbasis waktu, dan istirahat 60–180 detik. AAP menyarankan awal 1–2 set × 8–12 repetisi dengan resistensi rendah sambil mempelajari teknik, kemudian progres bertahap di bawah instruksi/pengawasan yang sesuai.
