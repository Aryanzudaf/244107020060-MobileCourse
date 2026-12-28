# Versioning dan Artefak Rilis — Minggu 13

## Versi berikutnya

| Sebelum | Sesudah | Alasan |
| --- | --- | --- |
| `1.0.0+1` | **`1.1.0+2`** | Fitur kompatibel bertambah (pencarian Minggu 9, asisten AI Minggu 10, optimasi performa Minggu 11, perbaikan kualitas Minggu 12) → **minor** naik; build number naik satu untuk unggahan berikutnya |

`pubspec.yaml` adalah satu-satunya sumber versi:

```yaml
version: 1.1.0+2
```

- `1.1.0` menjadi `versionName` Android.
- `2` menjadi `versionCode` Android.
- Workflow **tidak** memakai `--build-name`/`--build-number`, sehingga artefak selalu
  mengikuti `pubspec.yaml` dan tidak ada dua sumber kebenaran.

## Aturan kenaikan berikutnya

| Perubahan | Contoh versi | Build number |
| --- | --- | --- |
| Perbaikan bug tanpa perubahan API/perilaku besar | `1.1.1+3` | +1 |
| Fitur baru yang kompatibel | `1.2.0+4` | +1 |
| Perubahan tidak kompatibel / arsitektur besar | `2.0.0+5` | +1 |

Build number **wajib** naik untuk setiap unggahan baru ke Google Play, meskipun
`versionName` tidak berubah.

## Tag dan alur rilis

1. Pastikan workflow CI hijau untuk commit kandidat.
2. Naikkan versi di `pubspec.yaml`, lalu commit.
3. Setelah CI pada commit tersebut hijau, buat tag anotasi, misalnya:

   ```bash
   git tag -a v1.1.0 -m "campus_notify 1.1.0 (build 2)"
   git push origin main --follow-tags
   ```

4. Unduh artefak `android-builds` dari run workflow yang dibuat dari tag/commit
   tersebut dan catat SHA-256-nya.
5. Build number berikutnya dinaikkan sebelum unggahan berikutnya.

Tag **belum dibuat** pada pengerjaan ini karena instruksi kerja melarang
commit/push/tag tanpa permintaan eksplisit. Versi di `pubspec.yaml` sudah
disiapkan sebagai kandidat berikutnya.

## Hubungan versi dengan artefak

| Artefak | Isi versi | Kegunaan |
| --- | --- | --- |
| `app-release.apk` | `versionName=1.1.0`, `versionCode=2` | Instalasi/uji internal |
| `app-release.aab` | `versionName=1.1.0`, `versionCode=2` | Kandidat unggah Google Play |
| `build-info.txt` | commit, ref, event, run ID, versi, Flutter | Menghubungkan artefak dengan source dan run CI |

## Catatan signing

Build release saat ini masih memakai **debug signing key** dari template Flutter
(`signingConfig = signingConfigs.getByName("debug")`). Artinya:

- APK/AAB dapat dibangun dan diuji, tetapi **belum layak dipublikasikan**.
- Untuk Play Store, buat upload keystore, simpan sebagai GitHub Actions Secrets
  (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`,
  `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`), lalu dekode/injeksikan hanya pada
  job rilis yang dibatasi (tag + environment dengan approval).
- Jangan pernah menaruh keystore, password, atau `key.properties` di repository
  maupun di workflow yang berjalan untuk pull request dari fork.
