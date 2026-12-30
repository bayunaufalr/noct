# Panduan signing key NOCT (Android)

## Identitas aplikasi NOCT

- Package/Application ID NOCT: `com.bayunaufalr.noct`.
- Package/Application ID Versatile CBT lama: `com.versatile.cbt`.
- Keduanya adalah aplikasi Android berbeda dan dapat dipasang berdampingan.
- Keystore Versatile CBT lama tidak diperlukan untuk menandatangani NOCT.
- Buat satu keystore permanen khusus NOCT dan gunakan keystore yang sama untuk setiap pembaruan NOCT. Jika keystore NOCT hilang, pembaruan di atas instalasi NOCT yang sudah ada dapat terhalang.

## Buat key baru

Jalankan dari PowerShell pada laptop Windows yang memiliki Java `keytool`. Simpan key di drive D:, bukan di repository:

```powershell
New-Item -ItemType Directory -Force "D:\NOCT\keys" | Out-Null
keytool -genkeypair -v `
  -keystore "D:\NOCT\keys\noct-release.jks" `
  -alias noct-release `
  -keyalg RSA `
  -keysize 2048 `
  -validity 10000
```

Simpan password, alias, dan file `.jks` secara privat. Jangan kirim password melalui chat dan jangan commit file key ke repository.

## Tambahkan GitHub Actions Secrets

Ubah file ke Base64 melalui PowerShell:

```powershell
$bytes = [System.IO.File]::ReadAllBytes("D:\NOCT\keys\noct-release.jks")
[Convert]::ToBase64String($bytes) | Set-Clipboard
```

Buka repository `bayunaufalr/noct` → Settings → Secrets and variables → Actions. Tambahkan:

- `NOCT_KEYSTORE_BASE64`: isi Clipboard.
- `NOCT_KEYSTORE_PASSWORD`: password keystore.
- `NOCT_KEY_ALIAS`: `noct-release`.
- `NOCT_KEY_PASSWORD`: password private key.

Workflow Android akan membuat file signing sementara pada runner GitHub Actions. Jangan commit `android/key.properties` atau `android/app/noct-release.jks`.

## Artifact

- Tanpa secrets signing: workflow hanya menghasilkan APK debug untuk pengujian.
- Dengan seluruh secrets signing: workflow juga menghasilkan APK release bertanda tangan NOCT.

Simpan setidaknya dua salinan backup keystore dan password di tempat privat yang aman. Jangan pernah membuat ulang key untuk update aplikasi yang sama.
