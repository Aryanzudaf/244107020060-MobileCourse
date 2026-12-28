# Minggu 11 — Performance Optimization

Optimasi performa `campus_notify` (project Minggu 7): memangkas **scope
rebuild** Riverpod dengan `select`, mengisolasi **area repaint** per
item, menghidupkan kembali **`const`** lewat widget yang diekstrak, dan
**meng-cache daftar** repository. Empat teknik diverifikasi dua kali:
lewat test deterministik dan lewat pengukuran A/B pada dua build.

**Aryan Zuda F · NIM 244107020060 · TI-3D**

## Tujuan

- Menemukan bottleneck rebuild/paint pada project yang sudah ada, bukan
  sekadar menambah `const` di mana-mena.
- Menerapkan **minimal 3 teknik** optimasi (terpakai **4**).
- Memverifikasi bahwa optimasi benar-benar bekerja — bukan placebo —
  dengan pengukuran sebelum/sesudah yang skenarionya identik.

## Temuan utama

Ketiga halaman utama meng-`ref.watch` provider **di level `build()`
halaman**, sehingga satu perubahan kecil ikut membangun ulang seluruh
`Scaffold` + `AppBar`:

| Halaman | Yang diwatch di level halaman | Pemicu paling sering |
| --- | --- | --- |
| `/pengumuman` | `announcementQueryProvider` | **tiap ketikan** pencarian |
| `/` | `pushUiProvider` (4 field) | banner masuk / status izin |
| `/asisten-ai` | `aiChatProvider` (4 field) | tiap balasan & status loading |

Selain itu: item daftar tidak punya `RepaintBoundary`, widget statis
dibuat ulang sebagai objek baru tiap rebuild, dan `listAnnouncements()`
membangun `List` baru pada setiap panggilan.

Detail analisis, alasan pemilihan tiap teknik, dan daftar teknik yang
**sengaja tidak** diterapkan (pagination, optimasi gambar) ada di
[`docs/performance-report.md`](docs/performance-report.md).

## Optimasi yang diterapkan

1. **Riverpod `select` + `Consumer` terbatas** — watch dipindah ke
   sub-widget dengan `.select()` pada field yang benar-benar dipakai,
   sehingga mengetik tidak lagi membangun ulang `Scaffold`/`AppBar`.
2. **Ekstrak widget + `const`** — `_AnnouncementTile`,
   `_AnnouncementListBody`, `_PushStatusSection`,
   `_ForegroundBannerSection`, `_HomeActionButtons`, `_ChatMessageList`.
3. **`RepaintBoundary` + `ValueKey(id)`** per item daftar & per bubble
   chat, agar ripple/satu item tidak mengecat ulang seluruh daftar.
4. **Cache repository** — `_cachedList` di `AnnouncementRepositoryImpl`
   mengembalikan instance yang sama alih-alih menyalin daftar tiap
   panggilan.

> `ListView.builder` **bukan** temuan Minggu 11: sudah dipakai sejak
> sebelum optimasi (terbukti dari diff). Klaim yang jujur lebih baik
> daripada klaim yang banyak.

## Isi folder

```text
11-week-11-performance-optimization/
├── README.md
├── lib/                       # Salinan kode final (34 file)
│   ├── main.dart              # + parameter ?perf=N untuk pengukuran
│   ├── core/                  # failures, format
│   └── features/
│       ├── announcements/     # + PerfAnnouncementRepository (?perf=N)
│       ├── auth/
│       ├── ai_chat/
│       └── push/
├── test/                      # Salinan 12 file test (44 test)
│   └── performance_optimization_test.dart   # bukti 4 optimasi
├── docs/
│   ├── performance-report.md  # metode, temuan, optimasi, hasil, refleksi
│   ├── measure.py             # Playwright + CDP: frame time, jank, heap
│   └── charts.py              # render grafik dari hasil ukur
├── screenshots/               # before/after + grafik frame
└── README.md
```

## Cara mengukur ulang

```bash
cd 07-week-7-clean-architecture/campus_notify
flutter build web --release
python -m http.server 8099 --directory build/web

# di terminal lain
python docs/measure.py --url "http://127.0.0.1:8099/?demo=home&perf=300" \
    --label after --out after.json --shots screenshots
python docs/charts.py --before before.json --after after.json --out screenshots
```

Baseline "sebelum" dibangun dengan menimpa 4 file di salinan kerja
memakai versi pra-optimasi yang masih tersimpan di repo (lihat bagian
1.4 laporan). Kedua build memakai skenario, viewport, dan versi Chrome
yang persis sama.

## Hasil pengukuran

## Hasil pengukuran

Uji A/B dua build (baseline pra-optimasi vs optimasi), skenario dan
mesin identik, **median 6 trial per versi**. Angka biaya script per fase:

| Fase | Sebelum | Sesudah | |
| --- | --- | --- | --- |
| Buka daftar (`nav-list`) | 0,367 s | 0,356 s | **−3,0%** |
| Mengetik 13 karakter (`search`) | 1,364 s | 1,448 s | +6,2% |
| Scroll | 0,938 s | 1,041 s | +11,0% (arah bertentangan di batch lain) |
| Kembali ke beranda | 0,280 s | 0,281 s | ≈ netral |

Batch kedua yang independen memberi arah sama untuk `nav-list`
(−8,6%) dan `search` (+7,5%).

**Kesimpulan jujur: perbaikan waktu tidak dapat dibuktikan di
lingkungan ini.** Selisih 2–8% berada di dalam noise — mesin dimuat
proses latar ±35% CPU, sehingga selisih antar trial *dalam versi yang
sama* mencapai 20 ms dan jank ~100% di kedua versi. Selain itu, pada
beban 300 item pembangunan ulang daftar (yang dilakukan kedua versi)
menelan sebagian besar waktu; yang dihemat `.select()` hanya kerangka
halaman.

Yang **terbukti** adalah mekanisme — tanpa bergantung beban mesin:

| Pola | `Scaffold` setelah ketikan | `build()` halaman |
| --- | --- | --- |
| Sebelum (`ref.watch` di level halaman) | **dibangun ulang** | 1 → >1 |
| Sesudah (`Consumer` + `.select()`) | **identik** | tetap |

Grafik lengkap: [`screenshots/frame-timeline.png`](screenshots/frame-timeline.png),
[`metrics-summary.png`](screenshots/metrics-summary.png),
[`before-profile.png`](screenshots/before-profile.png) /
[`after-profile.png`](screenshots/after-profile.png).

> **Keterbatasan yang diakui:** Flame Chart DevTools pada emulator tidak
> tersedia di lingkungan ini (tanpa emulator Android, tanpa toolchain
> Windows desktop). Pengukuran memakai build web Chrome dengan
> `requestAnimationFrame` + CDP — data frame/jank/heap yang sama, tetapi
> rasterisasi CanvasKit bukan rasterisasi GPU perangkat, jadi **angka
> absolut tidak mewakili performa di perangkat**. Detail di bagian 1.5
> laporan.

## Bukti uji

```bash
cd 07-week-7-clean-architecture/campus_notify
flutter analyze
flutter test
```

```text
Analyzing campus_notify...
No issues found! (ran in 63.5s)

00:21 +44: All tests passed!
```

Enam uji di `test/performance_optimization_test.dart`:

| Uji | Bukti |
| --- | --- |
| **Pola lama vs pola optimasi di provider yang sama: probe `Scaffold` dibangun ulang, halaman optimasi tidak** | `select` menyusutkan scope rebuild — dihitung, bukan diukur waktu |
| Ganti query → `Scaffold` & `AppBar` **identik**, daftar tetap terfilter | `select` tidak mematikan fungsi |
| Tombol aksi **identik** setelah banner ditutup | `const` mencegah pembuatan ulang |
| `RepaintBoundary` ber-`ValueKey` ada di id 1, 2, 3 | isolasi repaint per item |
| `identical(first.items, second.items)` → true | cache repository |
| Benchmark 1000× list + search (warm-up, ambil terendah dari 5) | jalur pencarian tetap ringan |

## Menjalankan

```bash
cd 07-week-7-clean-architecture/campus_notify
flutter pub get
flutter run -d chrome            # mode demo (tanpa Firebase)
```

Parameter pengukuran: `?demo=home&perf=300` (sudah login + daftar 300
item sintetis). Tanpa `perf`, aplikasi memakai 3 pengumuman statis
sebagaimana mestinya. Parameter `perf` hanya mengganti repository di
composition root — tidak menyentuh jalur produksi.

## Checklist

- [x] Profiling baseline: scope rebuild, area repaint, alokasi daftar.
- [x] Minimal 3 teknik optimasi (terpakai 4: `select`, ekstrak+`const`,
      `RepaintBoundary`, cache repository).
- [x] `docs/performance-report.md` berisi baseline metrics, temuan,
      optimasi + alasan, dan hasil verifikasi.
- [x] Screenshot before/after + grafik frame di `screenshots/`.
- [x] `flutter analyze` tanpa issue, semua test (44) lulus.
- [x] `lib/`, `test/`, `docs/`, `screenshots/`, `README.md` lengkap.

## Refleksi

**Dampak terbesar:** Riverpod `select` — satu-satunya yang terbukti
mengubah *perilaku*: halaman berhenti membangun ulang dirinya tiap
ketikan (dibuktikan dengan hitungan `build()`, bukan dengan waktu).
Tetapi jujur: **perbaikan waktu tidak terbukti di pengukuran ini.** Porsi
yang dihemat `.select()` (kerangka halaman) terlalu kecil dibanding
pembangunan ulang daftar 300 item yang tetap dilakukan kedua versi.

**Bukan placebo:** dua jalur verifikasi yang dilaporkan terpisah —
(a) test deterministik untuk *mekanisme*, hasilnya sama walau mesin
sibuk; (b) pengukuran A/B dua build dengan skenario identik untuk
*waktu*, hasilnya **tidak terbukti membaik** dan itu dilaporkan apa
adanya. Angka mesin tidak dipakai menutupi mekanisme yang gagal — dan
mekanisme yang terbukti tidak dipakai menutupi angka mesin yang gagal.

**Trade-off:** 6 kelas widget baru untuk 3 halaman menambah jumlah file
yang harus dibaca. `RepaintBoundary` menambah layer kanvas — di web
(CanvasKit) itu biaya nyata, terlihat dari fase `search` yang konsisten
6–7% lebih lambat di dua batch. Di GPU perangkat arahnya kemungkinan
berbalik, tetapi tidak bisa diukur di sini, jadi keputusannya bertumpu
pada alasan teoretis — bukan bukti.

**Optimasi premature:** dihindari sebelum ada pengukuran. Data 3 item
tidak pernah butuh pagination, dan 3 item juga tidak akan pernah
menunjukkan beda `ListView.builder` vs `ListView(children:)`. Pelajaran
tambahan dari pengukuran 300 item: **mengurangi rebuild belum tentu
mengurangi waktu**, bila rebuild yang dihemat bukan bagian dominan dari
total kerja. Karena itu hasilnya dilaporkan dua bagian (mekanisme vs
waktu), bukan digabung jadi satu klaim.

Detail: [`docs/performance-report.md`](docs/performance-report.md).
