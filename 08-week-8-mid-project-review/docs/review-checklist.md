# Review Checklist — Mid Project (Minggu 8)

Nama: Aryan Zuda F (NIM 244107020060, Kelas TI-3D)

Objek review: proyek `campus_notify` hasil Minggu 7 (refactor Clean
Architecture) di [`07-week-7-clean-architecture/`](../../07-week-7-clean-architecture).
Minggu 8 tidak membuat aplikasi baru — yang dinilai adalah disiplin
kolaborasi, kebersihan mesin, dan tindak lanjut review.

## 1. Audit riwayat Git (kondisi sebelum review)

```text
bedd07b commit week 7
27125fa feat: minggu 7 clean architecture feature-first
39ddcf3 feat: minggu 6 autentikasi aman + FCM (secure storage, refresh-once, deep link)
95bbf0d commit week4 finished
b92a17a feat: week 3 navigasi GoRouter + ToDo Riverpod + screenshots
```

| Temuan audit | Bukti | Dampak |
| :--- | :--- | :--- |
| Semua commit langsung ke `main` | `git branch` hanya `main` | Tidak ada jalur integrasi; satu salah commit langsung ke rilis |
| Tidak ada `develop` / `feature/*` | `git branch -a` → `main`, `remotes/origin/main` | Tidak ada tempat review sebelum `main` |
| 3 pesan commit tidak konvensional | `commit week 7`, `commit week4 finished`, `feat: minggu 7 ...` | Sulit dicari, sulit di-revert per fitur |
| Kode + laporan digabung satu commit | commit per minggu | Revert laporan ikut me-revert kode |

### Penulisan ulang 3 commit lama

| Sebelum | Sesudah | Alasan |
| :--- | :--- | :--- |
| `commit week 7` | `docs(week-7): laporan clean architecture + screenshot` | 3 file yang diubah memang laporan/gambar, bukan kode |
| `commit week4 finished` | `feat(week-4): daftar post + komentar Dio, 4 state AsyncValue` | Menyebut fitur dan hasil, bukan status "finished" |
| `feat: minggu 7 clean architecture feature-first` | `refactor(campus-notify): pecah lib per fitur presentation/domain/data` | Tipe `refactor` + scope proyek + isi perubahan |

Aturan yang dipakai: `tipe(scope): ringkasan` dengan tipe `feat`, `fix`,
`refactor`, `test`, `docs`, `chore`.

## 2. Pemeriksaan mesin saat mid review

Dijalankan di `07-week-7-clean-architecture/campus_notify` dengan
Flutter 3.50.0 (SDK naik setelah Minggu 7 selesai).

| Perintah | Sebelum review | Sesudah review | Penyebab / tindakan |
| :--- | :--- | :--- | :--- |
| `flutter analyze` | **5 issue** `deprecated_member_use` | `No issues found!` | `package:flutter/material.dart` deprecated sejak 3.47 → migrasi `material_ui` |
| `dart format --set-exit-if-changed lib test` | **exit 1**, 12 dari 31 file berubah | exit 0, 0 file berubah | Formatter tidak pernah dijadikan gate |
| `flutter test` | 21 test lulus | **24 test lulus** | 3 test regresi untuk temuan review |

Artinya: klaim "analyze bersih" pada README Minggu 7 benar **pada SDK
saat itu**, tetapi tidak lagi benar hari ini. Ini alasan CI wajib
menjalankan ketiganya, bukan sekadar percaya catatan README.

## 3. Temuan review kode (dan tindak lanjutnya)

| # | Level | Temuan | Bukti | Keputusan |
| :-- | :--- | :--- | :--- | :--- |
| 1 | blocker | Jalur produksi tidak pernah override `pushServiceProvider`, padahal provider default melempar `UnimplementedError` | `pushServiceProvider` di `push_providers.dart` + `main()` hanya override di cabang `?demo=` | **Diterima** — `main()` non-demo kini memasang `FirebasePushService` |
| 2 | blocker | `initLocalNotifications()` ada tapi tidak pernah dipanggil, sementara `_local.show()` dipakai di foreground | `firebase_push_service.dart` (fungsi tak terpakai) | **Diterima** — dipanggil setelah Firebase siap |
| 3 | saran | `onTokenRefresh.listen(onToken)` tanpa menyimpan/membatalkan subscription | dua kali `setup()` → dua `POST /devices` | **Diterima** — subscription disimpan & di-`cancel()` sebelum listen ulang |
| 4 | saran | `return result.announcement!;` — null-check error bisa lolos ke UI | kontrak "sukses tanpa entity" tidak mungkin ditangani | **Diterima** — diganti `LocalFailure('Data pengumuman kosong.')` + test |
| 5 | saran | Validasi email ada di use case tapi normalisasi (`trim`) ada di widget | `login_page.dart` memanggil `_email.text.trim()` | **Diterima** — `Login` memangkas sendiri + test |
| 6 | saran | `apiClientProvider` (bertipe `Dio`) hidup di `presentation/providers` | grep `package:dio` di presentation → 1 file | **Ditunda** — provider itu composition root yang sudah didokumentasikan Minggu 7; rencana pindah ke `lib/di.dart` di Minggu 9 |
| 7 | info | `onMessageOpenedApp` (background → foreground) belum ditangani; terminated sudah lewat `getInitialMessage` | `firebase_push_service.dart` | **Sebagian** — terminated selesai; background dicatat sebagai issue lanjutan |

Bukti sterilisasi layer setelah perubahan (dijalankan ulang):

```text
grep "package:(flutter|dio|sqflite|firebase|flutter_secure_storage)"
     lib/features/*/domain/**            -> 0 hasil
grep "features/*/(data|presentation)/"   lib/features/*/domain/**
                                             -> 0 hasil
grep "package:(dio|sqflite)"             lib/features/*/presentation/**
                                             -> 1 hasil (provider DI, lihat #6)
```

## 4. Peta issue → branch → PR

Perubahan minggu ini dikerjakan sebagai empat unit kecil (satu tujuan
per unit), bukan satu commit raksasa:

| Issue | Branch yang dipakai | Judul PR | Status |
| :--- | :--- | :--- | :--- |
| #01 SDK 3.50 menandai `flutter/material.dart` deprecated | `chore/01-material-ui` | `chore(sdk): migrasi material.dart → material_ui` | selesai di working tree |
| #02 format belum jadi gate | `chore/02-format-gate` | `chore(ci): gate format + analyze + test` | selesai (workflow disiapkan) |
| #03 jalur produksi tanpa push service | `fix/03-push-produksi` | `fix(push): pasang FirebasePushService di jalur produksi` | selesai |
| #04 kontrak repository & validasi domain | `fix/04-domain-guard` | `fix(domain): trim email + tangani kontrak repository kosong` | selesai |

> Branch dan PR nyata belum dibuat di GitHub karena sesi ini tidak
> melakukan `push` (aturan repo: pemilik yang push). Nama branch di atas
> adalah rencana yang mengikuti GitFlow; setelah push, target PR adalah
> `develop`, bukan `main`.

## 5. Kesiapan tengah semester

| Kriteria | Status | Bukti |
| :--- | :---: | :--- |
| Struktur feature-first + dependency rule | ✅ | 3 grep sterilisasi di atas; domain 0 impor framework |
| `flutter analyze` bersih | ✅ | `No issues found!` |
| `dart format` bersih | ✅ | exit 0, 0 file berubah |
| `flutter test` hijau | ✅ | 24 test (21 lama + 3 regresi) |
| README + screenshot + cara menjalankan | ✅ | [`07-.../README.md`](../../07-week-7-clean-architecture/README.md) |
| CI menolak PR kotor | ✅ (artefak) | [`ci.yml`](ci.yml) — dipasang di repo aplikasi |
| Branch `develop` + PR via review sejawat | ❌ | Butuh push + reviewer; belum bisa dilakukan di sesi ini |
| Semua komentar review ditindaklanjuti | ✅ | Temuan #1–#5 diperbaiki, #6–#7 terdokumentasi |

Kesimpulan: fondasi paruh pertama **layak dilanjutkan**. Yang belum ada
bukan kode, melainkan proses (branch `develop`, PR, reviewer) — dan itu
memang butuh akses remote, bukan perbaikan teknis.

## 6. Hasil verifikasi akhir

```text
flutter analyze                                       -> No issues found!
dart format --output=none --set-exit-if-changed lib test -> 0 changed (exit 0)
flutter test                                          -> 24 tests, All tests passed!
```

Tangkapan layar: `../screenshots/` (riwayat git, format, analyze, test,
aplikasi setelah perbaikan).
