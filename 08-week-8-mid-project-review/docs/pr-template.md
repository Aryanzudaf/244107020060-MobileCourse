# Template Pull Request

Judul: `<tipe>(<scope>): <ringkasan satu baris>`

## Masalah

Apa yang rusak/kurang, bukti reproduksinya (langkah, screenshot, atau test
yang gagal). Sebutkan issue: `Closes #<nomor>`.

## Solusi

Perubahan yang diambil dan alasannya. Sebutkan alternatif yang ditolak
bila ada.

## Cara uji

1. Langkah manual singkat.
2. Perintah test yang relevan.

```bash
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test
```

## Bukti

- [ ] `flutter analyze` bersih
- [ ] `dart format` tanpa perubahan
- [ ] `flutter test` hijau (jumlah test: ___)
- [ ] Screenshot sebelum/sesudah (bila UI berubah)
- [ ] Ukuran PR < 300 baris, satu tujuan

## Catatan review

Hal yang saya ragu / ingin ditinjau khusus:
