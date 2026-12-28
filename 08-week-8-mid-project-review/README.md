# 08 Week 8: Mid Project Review & Code Review

Minggu 8 bukan pembuatan aplikasi baru. Objek review adalah proyek
Minggu 5–7, dan di minggu ini yang dikerjakan adalah **review,
perbaikan, dan pembuktian bahwa fondasi paruh semester layak
dilanjutkan**: migrasi API yang deprecated, gate format/analyze/test,
empat perbaikan dari temuan review, dan dokumentasi keputusan
AI-vs-manusia.

Nama: Aryan Zuda F (NIM 244107020060, Kelas TI-3D)

## Status paruh semester

| Item | Kondisi awal Minggu 8 | Kondisi akhir |
| :--- | :--- | :--- |
| `flutter analyze` | 5 issue `deprecated_member_use` | **No issues found!** |
| `dart format --set-exit-if-changed lib test` | exit 1 (12/31 file) | **exit 0 (0 file)** |
| `flutter test` | 21 lulus | **24 lulus** |
| Push service di jalur produksi | `UnimplementedError` | `FirebasePushService` terpasang |
| Notifikasi lokal foreground | `initialize()` tak pernah dipanggil | dipanggil saat Firebase siap |
| Branch kerja | hanya `main` | rencana GitFlow terdokumentasi (belum di-push) |

Aplikasi tetap berjalan identik dengan akhir Minggu 7 — perbaikan
minggu ini tidak mengubah perilaku yang terlihat, hanya menutup jalur
yang sebelumnya tidak pernah dieksekusi.

## Fitur / hasil utama minggu ini

- **Migrasi `flutter/material.dart` → `material_ui`** setelah SDK 3.50
  menandai API lama deprecated (5 file).
- **Perbaikan jalur produksi**: `main()` non-demo kini meng-override
  `pushServiceProvider` dengan `FirebasePushService`.
- **Notifikasi lokal**: `initLocalNotifications()` dipanggil, dan
  `onTokenRefresh` dibatalkan sebelum `listen()` ulang (tanpa
  `POST /devices` ganda).
- **Guard domain**: `Login` memangkas email sendiri; provider
  pengumuman mengembalikan `LocalFailure` alih-alih memakai `!`.
- **Banner/deep link**: rute awal dari `getInitialMessage()` dipakai
  untuk state terminated.
- **Gate mesin**: `docs/ci.yml` (format + analyze + test) siap dipasang
  di repo aplikasi.

## Stack & alat

- Flutter 3.50.0 / Dart 3.13.5, `material_ui` 1.13.0
- `flutter_riverpod` 3, `go_router` 18, `dio` 5
- `firebase_core`, `firebase_messaging`, `flutter_local_notifications`
- Git (audit riwayat), GitHub Actions (workflow artefak)

## Struktur folder

```text
08-week-8-mid-project-review/
├── README.md                     # laporan ini
├── docs/
│   ├── review-checklist.md       # audit commit, temuan, kesiapan, peta PR
│   ├── ai-review-vs-keputusan.md # prompt AI, bukti, keputusan final
│   ├── pr-template.md            # template PR (masalah → solusi → uji)
│   └── ci.yml                    # workflow format + analyze + test
└── screenshots/
    ├── 01-git-history.png        # git log + branch (kondisi awal)
    ├── 02-format.png             # dart format bersih
    ├── 03-analyze.png            # analyze bersih
    ├── 04-test.png               # 24 test lulus
    └── 05-app-after.png          # aplikasi tetap berjalan setelah refactor
```

Kode yang diperbaiki tetap di [`07-week-7-clean-architecture/`](../07-week-7-clean-architecture)
(proyek yang direview), bukan diduplikasi di sini.

## Cara mereproduksi

```bash
cd 07-week-7-clean-architecture/campus_notify
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Hasil yang harus terlihat: format `0 changed`, analyze
`No issues found!`, test `+24: All tests passed!`.

## Bukti mesin

| **Riwayat Git** ![riwayat](screenshots/01-git-history.png) | **Format** ![format](screenshots/02-format.png) |
| --- | --- |

| **Analyze** ![analyze](screenshots/03-analyze.png) | **Test** ![test](screenshots/04-test.png) |
| --- | --- |

| **Aplikasi setelah perbaikan** ![app](screenshots/05-app-after.png) |
| --- |

## Temuan review yang ditindaklanjuti

| Level | Temuan | Tindakan |
| :--- | :--- | :--- |
| blocker | `pushServiceProvider` default melempar, jalur produksi tidak override | pasang `FirebasePushService` di `main()` |
| blocker | `initLocalNotifications()` tak pernah dipanggil | panggil setelah Firebase siap |
| saran | `onTokenRefresh.listen()` tanpa `cancel()` | simpan subscription, batalkan sebelum listen ulang |
| saran | `result.announcement!` pada kontrak repository | ganti `LocalFailure` + test regresi |
| saran | validasi email di use case, `trim` di widget | normalisasi dipindah ke `Login` + test |
| ditunda | `apiClientProvider` bertipe Dio di presentation | dicatat; rencana `lib/di.dart` Minggu 9 |

Detail bukti dan alasan penolakan saran AI ada di
[`docs/ai-review-vs-keputusan.md`](docs/ai-review-vs-keputusan.md).

## Peta issue / PR

| Issue | Branch (rencana) | Judul PR | Status |
| :--- | :--- | :--- | :--- |
| #01 deprecation Material | `chore/01-material-ui` | `chore(sdk): migrasi material.dart → material_ui` | selesai di working tree |
| #02 format belum jadi gate | `chore/02-format-gate` | `chore(ci): gate format + analyze + test` | selesai |
| #03 push produksi | `fix/03-push-produksi` | `fix(push): pasang FirebasePushService di jalur produksi` | selesai |
| #04 guard domain | `fix/04-domain-guard` | `fix(domain): trim email + tangani kontrak repository kosong` | selesai |

Branch/PR nyata belum dibuat karena sesi ini tidak melakukan `push`.
Target PR setelah push adalah `develop` (bukan `main`), sesuai GitFlow.

## Checklist verifikasi mandiri

- [x] riwayat Git diaudit; 3 pesan commit lama ditulis ulang formatnya.
- [x] minimal 1 temuan review bermakna ditindaklanjuti (di sini: 4) sampai test hijau.
- [x] `flutter analyze` bersih, `dart format` rapi, `flutter test` hijau.
- [x] tabel usulan AI vs keputusan final terdokumentasi di `docs/`.
- [x] template PR + workflow CI tersedia.
- [ ] PR via review sejawat (butuh push + reviewer manusia).

## Refleksi

1. **LGTM buta vs approve bertanggung jawab.** LGTM tanpa checkout dan
   tanpa menjalankan test memindahkan risiko ke pengguna; approve yang
   bertanggung jawab menyertakan bukti (`analyze`, `test`, langkah
   manual) dan menolak merge bila bukti tidak ada.
2. **Kapan *request changes*?** Bila ada bug/kebocoran layer yang bisa
   lolos ke rilis (contoh: `pushServiceProvider` tanpa override) atau
   test tidak membuktikan klaim. Sisanya cukup komentar saran.
3. **Yang ditolak dari review AI.** Memindahkan `apiErrorMessage` ke
   domain (melanggar dependency rule), `late final` router (nitpick
   style), dan `// ignore: deprecated_member_use` (menunda utang).
4. **Satu perbaikan paling berdampak.** Jalur produksi yang memanggil
   provider `UnimplementedError`: aplikasi bisa tampil normal di web
   demo tetapi gagal di perangkat — persis kasus yang tidak pernah
   tersentuh test.

## Referensi

- [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/)
- [Atlassian: GitFlow workflow](https://www.atlassian.com/git/tutorials/comparing-workflows/gitflow-workflow)
- [GitHub: About pull request reviews](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/reviewing-changes-in-pull-requests/about-pull-request-reviews)
- [Flutter: Static analysis](https://docs.flutter.dev/tools/using-ide)
- [paket `material_ui`](https://pub.dev/packages/material_ui)
- [GitHub Actions](https://docs.github.com/en/actions)
