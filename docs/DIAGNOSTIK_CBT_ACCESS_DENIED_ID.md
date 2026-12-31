# Diagnostik Access Denied CBT NOCT

PATCH ini menambahkan fallback nama field profil lama `school_code` dan `class_name` pada aplikasi dan Firestore Rules. Pembatasan tenant, kelas, status publikasi, dan mata pelajaran tetap aktif. Rules tidak memberikan akses lintas sekolah atau lintas kelas.

## Field profil siswa `users/{uid}`
- `role`: `student`.
- `schoolCode` atau `school_code`: kode sekolah.
- `className` atau `class_name`: nama kelas.

## Field konten
- `assignments` dan `notifications`: `schoolCode`, `targetClasses` (array string), `isPublished` (boolean true).
- `discussionRooms`: `schoolCode`, `targetClasses` (array string), `isActive` (boolean true).
- `subject` harus sama dengan salah satu mata pelajaran guru jika peran akun `teacher`.

## Pemeriksaan tambahan query dan tab
- Query aplikasi memakai field canonical `schoolCode`, `targetClasses`, `isPublished`, dan `isActive`. Dokumen lama yang hanya memiliki `school_code`, `target_classes`, `is_published`, atau `is_active` perlu dimigrasikan ke field canonical agar ikut masuk hasil query. Firestore Rules dapat mengenali alias ketika mengevaluasi dokumen, tetapi `where()` pada klien tetap harus menggunakan field yang benar-benar disimpan.
- Query guru/admin memakai `schoolCode` dan untuk guru `subject`. Pastikan nilai `subjects` pada profil guru cocok persis dengan `subject` pada dokumen.
- Tab Penugasan, Notifikasi, dan Diskusi sekarang dimuat sebagai tujuan shell; saat beralih tab, controller dipasang ulang sesuai tab yang dipilih.

## Jika permission-denied masih muncul
1. Buka detail error lengkap dari Penugasan, Notifikasi, atau Diskusi.
2. Periksa dokumen `users/{uid}` dan satu dokumen konten terkait.
3. Kirim hanya tipe dan nama field dengan nilai pribadi disamarkan; jangan kirim email, nama, UID, password, API key, atau token.
4. Jika error terjadi hanya pada subkoleksi pesan, kirim field `schoolCode`, `isActive`, `targetClasses` dari parent ruang diskusi dan field pesan `authorId`, `authorRole`, `createdAt`.

Jangan mengubah rules menjadi `allow read: if request.auth != null`; itu akan membuka data tugas, notifikasi, dan diskusi lintas kelas/sekolah.
