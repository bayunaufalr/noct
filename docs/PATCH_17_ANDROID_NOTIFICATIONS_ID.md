# Pengaturan Android untuk pengingat lokal NOCT

PATCH 17 FIXED sudah menambahkan core library desugaring ke `android/app/build.gradle.kts` tanpa mengganti namespace, applicationId, atau signing. Manifest NOCT pada repo juga sudah memuat izin `RECEIVE_BOOT_COMPLETED` dan dua receiver plugin. Periksa bagian berikut hanya jika file lokal Anda berbeda atau tertimpa oleh perubahan lain.

## 1. `android/app/build.gradle.kts`

Baris berikut sudah ada di PATCH 17 FIXED. Pastikan perubahan ini tetap ada saat merge:

```kotlin
compileOptions {
    isCoreLibraryDesugaringEnabled = true
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}
```

Tambahkan dependency ini ke blok `dependencies {}` (PATCH 17 FIXED sudah membuat blok tersebut jika sebelumnya belum ada):

```kotlin
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

Jangan hapus `dependencies` lain jika blok tersebut sudah ada; sisipkan satu baris `coreLibraryDesugaring(...)` ke dalamnya.

## 2. `android/app/src/main/AndroidManifest.xml`

File Manifest yang dibawa NOCT sudah mempunyai izin dan receiver berikut. Jangan menambahkannya untuk kedua kalinya:

```xml
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
```

Pastikan dua receiver berikut tetap ada di dalam `<application>`:

```xml
<receiver
    android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
<receiver
    android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
    <intent-filter>
        <action android:name="android.intent.action.BOOT_COMPLETED" />
        <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
        <action android:name="android.intent.action.QUICKBOOT_POWERON" />
        <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />
    </intent-filter>
</receiver>
```

Jangan mengganti seluruh Manifest; pertahankan elemen lain yang sudah ada. Permission `POST_NOTIFICATIONS` dikelola plugin dan diminta saat pengguna membuat pengingat.

## 3. Batasan Web

`flutter_local_notifications` 19.5.0 tidak mencantumkan Web sebagai platform yang didukung. Pengingat lokal terjadwal ini tersedia melalui APK Android/iOS yang didukung; halaman Web tetap dapat menyimpan dan menampilkan jadwal, tetapi tidak akan mengirim notifikasi terjadwal dari browser. Browser push membutuhkan integrasi service worker/Firebase Messaging terpisah.

## Rujukan resmi

- Setup Gradle & Manifest: https://pub.dev/packages/flutter_local_notifications/versions/19.5.0
