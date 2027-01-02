# Metodologi latihan lokal NOCT – Patch 16

## Prinsip

NOCT tidak menggunakan API AI atau API berbayar untuk menghitung target lari dan progres. Perhitungan dilakukan secara lokal dari data sesi yang sudah direkam dan hasil tes yang dicatat pengguna.

## Target lari 12 menit

Target contoh 3.000 meter dalam 12 menit setara dengan:

- Pace rata-rata: 240 detik/km atau 4:00/km.
- Kecepatan rata-rata: 15 km/jam.
- Progres: hasil jarak tes 12 menit dibandingkan dengan jarak target, dibatasi maksimum 100%.

Hasil tes 12 menit yang dicatat manual lebih diutamakan. Jika belum ada hasil tes, aplikasi dapat menampilkan estimasi ekuivalensi dari sesi lari 10–30 menit menggunakan relasi jarak-waktu Riegel. Estimasi harus tetap diberi label perkiraan dan bukan hasil tes resmi, bukan VO2max, dan bukan jaminan pencapaian target.

Untuk hasil tes yang lebih dapat dibandingkan, lakukan pengukuran pada lintasan datar dengan jarak yang sudah diketahui. GPS ponsel dapat meleset pada lintasan pendek dan tikungan.

## Program lari

Template dasar menggunakan sesi lari mudah, fartlek terkendali, dan interval aerobik bertahap. Interval tidak diarahkan menjadi sprint maksimal atau tes sampai kelelahan. Pengguna dapat mengubah durasi kerja, pemulihan, jumlah pengulangan, pemanasan, pendinginan, dan jadwal pengingat.

Program ini bukan salinan protokol Norwegian 4x4. Tujuannya memberi struktur interval yang dapat disesuaikan tanpa memaksa target denyut jantung maksimum atau menjanjikan peningkatan VO2max tertentu.

## Pembatas detak jantung

Pembatas hanya dapat diaktifkan ketika perangkat Bluetooth heart-rate terhubung. Ambang BPM dimasukkan manual oleh pengguna. Ketika sensor terputus, pembatas otomatis dinonaktifkan dan pembacaan BPM lama dikosongkan agar angka lama tidak dianggap masih live. Peringatan adalah pengingat untuk mengurangi atau menghentikan usaha, bukan perangkat medis.

## Latihan kekuatan

Program dapat dibuat sendiri atau sesi bebas. Setiap gerakan menyimpan jenis target repetisi/waktu, set, dan istirahat. Sesi selesai masuk ke `users/{uid}/workoutSessions` dan ditampilkan pada halaman Riwayat Aktivitas bersama sesi kardio.

Template awal menekankan teknik dan kontrol gerakan. Untuk pengguna muda, panduan AAP menyarankan memulai dengan beban rendah dan 1–2 set berisi 8–12 repetisi saat teknik dikembangkan; peningkatan beban dilakukan bertahap dengan teknik yang konsisten. Latihan kekuatan perlu dipisahkan oleh hari pemulihan dan disesuaikan dengan kemampuan.

## Target kekuatan

Progres awal dihitung dari jumlah sesi kekuatan yang selesai dalam 7 hari terakhir dibandingkan target mingguan yang dipilih (1–3 sesi). Ini mengukur konsistensi, bukan klaim peningkatan kekuatan maksimum.

## Pengingat

- Rencana belajar: pengingat lokal menyertakan nama kegiatan, mata pelajaran/topik, durasi, dan catatan.
- Program lari: pengingat lokal mengikuti jadwal satu kali pada waktu yang dipilih.
- Program kekuatan: pengingat lokal mingguan berdasarkan hari dan jam yang dipilih.
- Pacer dan peringatan HR yang sudah ada tetap dipertahankan.

Pengingat lokal memerlukan izin notifikasi pada perangkat Android. Build Web tidak menggunakan plugin notifikasi lokal Android.

## Shuttle run

Shuttle run 20 meter tidak ditambahkan sebagai rekaman GPS otomatis. GPS ponsel dapat menyimpang ketika berputar pada jarak pendek; pencatatan berbasis GPS berisiko menghasilkan jarak dan jumlah putaran yang tidak akurat.

## Referensi

- American Academy of Pediatrics, *Resistance Training for Children and Adolescents*: https://publications.aap.org/pediatrics/article/145/6/e20201011/76942
- WHO, *Guidelines on Physical Activity and Sedentary Behaviour*: https://iris.who.int/bitstream/handle/10665/336656/9789240015128-eng.pdf
- NTNU CERG, *Training advice and programs*: https://www.ntnu.no/cerg/treningsrad
- Cooper 12-minute test procedure (400 m track and measured distance): https://www.ifss.kit.edu/RDC/downloads/Testitems_En.pdf
