# Laporan Performa — Minggu 11

**Aryan Zuda F · NIM 244107020060 · TI-3D**

Objek optimasi: `campus_notify` (project Minggu 7, refactor Clean
Architecture feature-first) yang ada di
`07-week-7-clean-architecture/campus_notify/`.

---

## Ringkasan

**Empat teknik optimasi diterapkan dan seluruh mekanismenya terbukti
lewat test deterministik. Tetapi perbaikan waktu tidak dapat dibuktikan
di lingkungan pengerjaan ini — dan laporan ini menyatakan itu apa
adanya, bukan menggantinya dengan angka yang menguntungkan.**

| | |
| --- | --- |
| Teknik diterapkan | 4 (syarat minimal 3): `select`, ekstrak+`const`, `RepaintBoundary`, cache repository |
| Mekanisme | ✅ Terbukti — halaman lama membangun ulang diri tiap ketikan, versi optimasi tidak (test hitung-hitungan, bukan waktu) |
| Waktu end-to-end | ❌ Tidak terbukti membaik — selisih 2–8% berada di dalam noise mesin yang dimuat proses latar ±35% CPU |
| Sinyal konsisten (2 batch) | ✅ `nav-list` −3,0%…−8,6% biaya script &nbsp;·&nbsp; ❌ `search` +6,2%…+7,5% |
| `flutter analyze` | No issues found |
| `flutter test` | 44 test lulus |

Mengapa hasilnya dua bagian dan bukan satu: **mengurangi rebuild ≠
mengurangi waktu**, bila rebuild yang dihemat bukan bagian dominan dari
total kerja. Pada beban 300 item, pembangunan ulang daftar (yang tetap
dilakukan kedua versi) menelan sebagian besar waktu; yang dihemat
`.select()` hanyalah kerangka halaman. Detail dan angka lengkapnya di
bagian 4; bukti mekanismenya di bagian 5.

---

## 1. Metode pengukuran

### 1.1 Apa yang diukur

| Metrik | Sumber | Setara dengan |
| --- | --- | --- |
| Durasi frame (avg/p95/maks) | `requestAnimationFrame` di halaman | DevTools **Frame Chart** |
| Jank frame (>16,67 ms) | idem | Bar kuning/merah di Frame Chart |
| Biaya mesin (Script/Layout/RecalcStyle) | CDP `Performance.getMetrics` (delta sebelum–sesudah skenario) | Track UI Thread di tab Performance |
| Pemakaian memori | CDP `JSHeapUsedSize`, `Nodes` | tab Memory (heap) |

Skrip: `docs/measure.py` (Playwright + Chrome DevTools Protocol).
Grafik: `docs/charts.py` (matplotlib).

### 1.2 Skenario (identik untuk build sebelum & sesudah)

```text
boot (3 dtk)  ->  buka /pengumuman (300 item)  ->  scroll naik-turun 14x
              ->  ketik "Pengumuman 12" (13 ketikan)  ->  kembali ke /
```

Setiap fase diberi penanda waktu sehingga hasil bisa dipecah per fase
(`nav-list`, `scroll`, `search`, `nav-home`).

### 1.3 Mengapa beban 300 item (`?perf=300`)

Data produksi hanya **3 pengumuman statis**. Dengan 3 item, biaya
membangun daftar terlalu kecil sehingga perbedaan optimasi tenggelam di
dalam noise pengukuran. Karena itu ditambahkan parameter `?perf=N` yang
mengganti repository dengan `PerfAnnouncementRepository` (N item
deterministik) **hanya** saat parameter itu ada — jalur produksi biasa
tidak pernah memakainya.

> Angka yang diukur berlaku untuk beban 300 item, bukan untuk 3 item.

### 1.4 Konstruksi baseline (versi "sebelum")

Folder `campus_notify/` **di-ignore Git** sehingga tidak punya riwayat
revisi. Versi pra-optimasi justru masih tersimpan sebagai salinan
portofolio minggu lain, jadi baseline dibangun dengan menimpa 4 file di
salinan kerja memakai versi pra-optimasi:

| File | Sumber versi "sebelum" |
| --- | --- |
| `announcement_list_page.dart` | `07-week-7-clean-architecture/lib/...` |
| `home_page.dart` | `07-week-7-clean-architecture/lib/...` |
| `announcement_repository_impl.dart` | `07-week-7-clean-architecture/lib/...` |
| `ai_chat_page.dart` | `10-week-10-ai-feature-integration/lib/...` |

Hasil diff memastikan keempatnya hanya berbeda pada optimasi Minggu 11
(tidak ada perubahan lain yang ikut terbawa).

### 1.5 Keterbatasan yang diakui

**Flame Chart DevTools pada emulator/perangkat tidak tersedia di
lingkungan pengerjaan ini.** `flutter doctor` melaporkan Visual Studio
tidak terpasang (build Windows desktop batal) dan tidak ada emulator/AVD
Android (`flutter emulators`: *no emulator sources*). Satu-satunya
target yang bisa dijalankan adalah Chrome.

Karena itu pengukuran dilakukan pada **build web Chrome** dengan
`requestAnimationFrame` + CDP — data frame time, jank, dan heap yang
sama dengan yang ditampilkan DevTools, tetapi:

- Rendering web (CanvasKit) bukan rasterisasi GPU mobile, jadi **angka
  absolut tidak mewakili performa di perangkat**.
- Yang tetap valid adalah **perbandingan sebelum vs sesudah**, karena
  kedua build dijalankan pada mesin, versi Chrome, viewport, dan skenario
  yang persis sama.
- `RepaintBoundary` justru menambah jumlah layer kanvas di CanvasKit,
  sehingga dampaknya di web bisa berbeda arah dibanding di perangkat
  keras. Temuan ini dibahas apa adanya di bagian hasil.

Untuk bukti yang **bebas dari perbedaan platform**, empat optimasi juga
diverifikasi lewat test deterministik (bagian 4) — angka di sana tidak
bergantung mesin maupun browser.

---

## 2. Temuan dari profiling baseline

### 2.1 Empat masalah yang ditemukan

| # | Temuan | Bukti | Dampak |
| --- | --- | --- | --- |
| 1 | **`ref.watch` di level `build()` halaman** pada ketiga halaman utama | Diff versi pra-optimasi: `final query = ref.watch(announcementQueryProvider);` ada di `build()` halaman, bukan di sub-widget | Tiap ketikan pencarian membangun ulang `Scaffold` + `AppBar` + `Column` + `TextField` — bagian yang sama sekali tidak berubah |
| 2 | **Item daftar tanpa isolasi repaint** | Tidak ada `RepaintBoundary` pada tile daftar maupun bubble chat | Ripple satu tile bisa memicu pengecatan ulang melewati batas item |
| 3 | **Widget statis dibuat ulang sebagai objek baru** | Kartu status, tombol navigasi, dan tile dideklarasikan inline di `build()` | `Element` ditandai dirty padahal tidak ada perubahan data |
| 4 | **Daftar repository dibangun ulang tiap panggilan** | `_items.values.toList()` dipanggil ulang pada setiap `listAnnouncements()` | Alokasi + penyalinan daftar berulang di jalur yang dipanggil tiap ketikan |

### 2.2 Metrik baseline (versi sebelum optimasi)

Median dari 6 trial (batch `q`, skenario identik, beban 300 item):

| Fase | Durasi frame avg | p95 | Biaya script (CPU) |
| --- | --- | --- | --- |
| `nav-list` (buka daftar) | 21,4 ms | 33,3 ms | 0,367 s |
| `scroll` | 18,1 ms | 25,0 ms | 0,938 s |
| `search` (mengetik 13 karakter) | 24,1 ms | 66,7 ms | 1,364 s |
| `nav-home` | 18,7 ms | 25,2 ms | 0,280 s |
| **Keseluruhan** | **22,45 ms** | **35,45 ms** | **3,469 s** |
| Heap terpakai selama skenario | 22,15 MB | | |

Catatan penting tentang baseline ini:

- **Jank ~99,8% pada kedua versi** karena proses latar mesin pengerjaan
  memakan ±35% CPU (IDE, layanan sistem). Dengan beban itu, hampir
  semua frame melewati budget 16,67 ms **tanpa peduli isi kodenya**.
- Konsekuensinya: selisih sebesar 2–8% berada di dalam noise.
  Pengukuran frame time di mesin ini **tidak cukup tajam** untuk
  memutuskan menang/kalah — dan itu sendiri merupakan temuan yang
  dilaporkan apa adanya di bagian 4.
- Karena itu bukti utama keberhasilan optimasi dipindahkan ke test
  deterministik (bagian 5), yang hasilnya tidak bergantung beban mesin.

## 3. Optimasi yang diterapkan + alasan pemilihan

Empat teknik dari codelab, dipilih setelah membaca hasil profiling
baseline (bukan sekadar menambah `const` di mana-mana).

### Teknik 1 — Riverpod `select` + `Consumer` terbatas (3 halaman)

**Masalah.** Ketiga halaman meng-`ref.watch` provider **di level
`build()` halaman**. Akibatnya satu perubahan state kecil ikut
membangun ulang `Scaffold`, `AppBar`, dan seluruh subtree yang tidak
berubah:

- `/pengumuman` — `announcementQueryProvider` diawasi halaman, padahal
  nilai itu berubah **tiap ketikan**.
- `/` — `pushUiProvider` diawasi halaman, padahal field-nya (`banner`,
  `tokenPreview`, `permission`, `topic`) berubah di waktu berbeda.
- `/asisten-ai` — `aiChatProvider` diawasi halaman, padahal `messages`,
  `isLoading`, `lastError`, `hasApiKey` adalah state terpisah.

**Perubahan.** Watch dipindah ke `Consumer`/sub-widget dengan
`.select()` pada field yang benar-benar dipakai, mis.
`announcementQueryProvider.select((q) => q.isNotEmpty)`.

**Alasan dipilih.** Ini bottleneck dengan frekuensi tertinggi: pencarian
diketik karakter per karakter, jadi penghematannya terjadi puluhan kali
per menit pemakaian — bukan sekali per navigasi.

### Teknik 2 — Ekstrak widget + `const`

**Masalah.** Widget statis (kartu status, tombol navigasi, tile daftar)
dideklarasikan inline, sehingga setiap rebuild menghasilkan **objek
widget baru** dan menandai `Element`-nya dirty.

**Perubahan.** Diekstrak menjadi kelas terpisah dengan konstruktor
`const`: `_AnnouncementTile`, `_AnnouncementListBody`,
`_PushStatusSection`, `_ForegroundBannerSection`, `_HomeActionButtons`,
`_ChatMessageList`.

**Alasan.** `const` memungkinkan Flutter memakai ulang instance yang
sama; kalau identik, `Element` tidak ditandai ulang dan seluruh subtree
di bawahnya dilewati. Ini teknik termurah dari codelab dan prasyarat
agar `RepaintBoundary`/`ValueKey` punya identitas yang stabil.

### Teknik 3 — `RepaintBoundary` + `ValueKey` per item

**Masalah.** Saat satu tile kena sentuhan (ripple) atau satu gelembung
chat diperbarui, area yang dicat ulang bisa melebar melewati batas item.

**Perubahan.** Tiap item daftar dan tiap `_MessageBubble` dibungkus
`RepaintBoundary(key: ValueKey(id))`.

**Alasan.** Mengunci area repaint ke satu item. `ValueKey(id)` sekaligus
menjaga identitas elemen saat daftar berganti sehingga item tidak
dibangun ulang dari nol.

### Teknik 4 — Cache repository

**Masalah.** `listAnnouncements()` mengembalikan
`_items.values.toList()` — membangun **`List` baru setiap panggilan**,
padahal daftar itu tidak pernah berubah.

**Perubahan.** Disimpan sekali di
`static final List<Announcement> _cachedList = List.unmodifiable(...)`
lalu instance yang sama dikembalikan.

**Alasan.** Sumber data bersifat immutable; mengembalikan instance yang
sama menghapus alokasi dan penyalinan berulang pada jalur yang dipanggil
setiap ketikan pencarian.

### Sengaja tidak diterapkan

| Teknik codelab | Keputusan | Alasan |
| --- | --- | --- |
| `ListView.builder` | Tidak dihitung sebagai optimasi Minggu 11 | **Sudah dipakai sejak sebelumnya** — terbukti dari diff (`ListView.separated` + `itemBuilder` sudah ada di versi pra-optimasi). Mengklaimnya sebagai temuan Minggu 11 adalah klaim keliru. |
| `CachedNetworkImage` / optimasi gambar | Tidak relevan | Aplikasi tidak punya satu pun gambar. |
| Pagination (infinite scroll) | Tidak diterapkan | Data statis 3 item. Menambah scroll-handler + state loading justru **over-engineering**: kompleksitas naik tanpa manfaat terukur. |
| Caching jaringan / offline-first | Tidak relevan untuk pengukuran ini | Jalur yang diukur tidak melakukan panggilan jaringan (data in-memory), jadi tidak ada request yang bisa di-cache. |

> Jumlah teknik yang diterapkan: **4** (syarat minimal 3).

## 4. Hasil verifikasi (metrics after)

### 4.1 Hasil pengukuran A/B (web, n=6 trial per versi per batch)

Dua batch independen dijalankan bergantian (`before_i` lalu `after_i`)
supaya beban mesin terbagi rata ke kedua versi. Angka = **median**.

**Biaya script Chrome per fase (CPU busy time — metrik paling tahan
noise karena tidak dipengaruhi jadwal frame):**

| Fase | Batch p | Batch q | Konsisten? |
| --- | --- | --- | --- |
| `nav-list` (buka daftar) | 0,404 → 0,369 s **(−8,6%)** | 0,367 → 0,356 s **(−3,0%)** | ✅ lebih cepat |
| `search` (mengetik) | 1,385 → 1,489 s **(+7,5%)** | 1,364 → 1,448 s **(+6,2%)** | ❌ lebih lambat |
| `scroll` | 1,260 → 1,179 s (−6,5%) | 0,938 → 1,041 s (+11,0%) | ❌ arah bertentangan |
| `nav-home` | 0,317 → 0,310 s (−2,1%) | 0,280 → 0,281 s (+0,5%) | ≈ netral |

**Durasi frame keseluruhan:**

| Metrik | Batch p | Batch q |
| --- | --- | --- |
| rata-rata frame | 20,71 → 22,30 ms (+7,7%) | 22,45 → 22,94 ms (+2,1%) |
| p95 frame | 25,45 → 25,35 ms (−0,4%) | 35,45 → 35,45 ms (0,0%) |
| heap selama skenario | 18,31 → 23,23 MB (+26,9%) | 22,15 → 20,63 MB (−6,9%) |

### 4.2 Apa yang benar-benar disimpulkan

**Tidak ada perbaikan waktu yang dapat dibuktikan di lingkungan ini,
dan itu harus dikatakan apa adanya.** Tiga alasan, semuanya terukur:

1. **Noise ≥ efek.** Selisih yang teramati 2–8%, sedangkan selisih
   antar trial dalam versi yang sama mencapai 20 ms (rata-rata frame
   20,1 → 48,1 ms). Mesin dimuat proses latar ±35% CPU sepanjang
   pengukuran.
2. **Beban didominasi hal yang sama di kedua versi.** Dengan 300 item,
   pembangunan ulang daftar (≈15 tile yang terlihat) adalah biaya
   terbesar — dan **kedua versi melakukannya**, karena
   `announcementListProvider` ikut berubah tiap ketikan. Yang dihemat
   `.select()` hanya *kerangka halaman* (Scaffold/AppBar/TextField),
   yaitu porsi kecil dari total.
3. **Sinyal yang konsisten justru menunjukkan biaya tambahan.**
   Fase `search` lebih lambat 6–7% di **kedua** batch. Kandidat
   mekanisme paling masuk akal: `RepaintBoundary` per item membuat
   kanvas terpisah di CanvasKit, dan saat filter menyaring 300 → 11
   item, kanvas-kanvas itu dibuat/dilepas. Hipotesis ini **belum
   diverifikasi** — memastikannya butuh build ketiga tanpa
   `RepaintBoundary`, yang tidak dikerjakan.

**Yang tetap terbukti kuat:** mekanisme tiap optimasi bekerja —
dibuktikan oleh test deterministik bagian 5, yang tidak peduli mesin
sedang sibuk atau tidak. Penghematan *rebuild* nyata (bukan waktu),
dan rebuild hanya berubah jadi waktu bila porsi yang dihemat cukup
besar terhadap total — di beban 300 item, porsinya kecil.

### 4.3 Angka yang tidak boleh ditafsirkan berlebihan

- **Jank ~100% di kedua versi** adalah artefak beban mesin, bukan
  cerminan kualitas aplikasi. Di perangkat sehat kedua versi berada
  jauh di bawah budget 16,67 ms untuk beban ini.
- **Heap tidak konsisten antar batch** (+26,9% vs −6,9%) karena GC
  berjalan pada waktu berbeda tiap trial; nilai tunggal heap adalah
  potret sesaat, bukan ukuran alokasi kumulatif.
- Hasil ini **tidak mewakili perangkat Android/iOS**. CanvasKit
  merasterisasi lewat kanvas web, bukan GPU perangkat; `RepaintBoundary`
  di sana berbiaya berbeda arah.

## 5. Verifikasi deterministik — bukti bukan placebo

Pengukuran berbasis waktu di mesin mana pun dipengaruhi beban sesaat.
Karena itu keempat optimasi diverifikasi lewat **test yang hasilnya
tidak bergantung mesin maupun browser** (6 test, semua lulus).

### 5.1 Bukti utama: hitungan rebuild per ketikan

Test `before/after: ketikan membangun ulang halaman lama, bukan yang
optimasi` mengukur **langsung** apa yang dituju `.select()`, dengan
menjalankan dua pola berdampingan pada provider yang sama:

| Pola | Cara watch | `Scaffold` setelah ketikan | Jumlah `build()` halaman |
| --- | --- | --- | --- |
| **Sebelum** (probe yang meniru kode lama) | `ref.watch(announcementQueryProvider)` di `build()` halaman | **berubah** — dibangun ulang | naik dari 1 → >1 |
| **Sesudah** (`AnnouncementListPage` produksi) | watch pindah ke `Consumer` + `.select()` | **identik** — tidak dibangun ulang | tetap |

Ini bukan klaim soal waktu — ini klaim soal **mekanisme**, dan
mekanismenya terbukti hitung-hitungan: halaman lama membangun ulang
dirinya tiap ketikan, halaman optimasi tidak.

### 5.2 Uji pendukung

| Optimasi | Uji deterministik | Hasil |
| --- | --- | --- |
| `select` menyusutkan scope rebuild | Ganti query, cek identitas `Scaffold` & `AppBar`, sekaligus pastikan daftar tetap terfilter | Keduanya **identik**, dan filter tetap jalan (3 → 1 item) |
| `const` mencegah pembuatan ulang widget | Cek identitas tombol aksi setelah banner ditutup | **Identik** |
| `RepaintBoundary` per item | Cek keberadaan `RepaintBoundary` ber-`ValueKey` pada tiap id | Ada di id `1`, `2`, `3` |
| Cache repository | Panggil `listAnnouncements()` dua kali | `identical(first.items, second.items)` → **true** |
| Jalur pencarian tetap ringan | Benchmark 1000× list + search dengan warm-up, ambil nilai terendah dari 5 percobaan | Lulus (batas longgar disengaja: angka absolut bergantung mesin) |

Test terkait: `test/performance_optimization_test.dart` (6 test).

## 6. Refleksi

**Optimasi mana yang dampak terbesar?** Riverpod `select` — karena ia
satu-satunya yang terbukti mengubah *perilaku*: halaman berhenti
membangun ulang dirinya tiap ketikan (bagian 5.1). Tetapi jawaban jujur
untuk "dampak terbesar *dalam waktu* di pengukuran ini" adalah: **tidak
ada yang bisa dibuktikan**. Porsi yang dihemat `.select()` (kerangka
halaman) terlalu kecil dibanding pembangunan ulang daftar 300 item yang
tetap dilakukan kedua versi. `const`/ekstrak widget sekunder;
`RepaintBoundary` justru terukur menambah biaya di satu fase; cache
repository menangkal alokasi yang bukan bottleneck di sini.

**Bagaimana membuktikan bukan placebo?** Dua jalur yang dilaporkan
terpisah, supaya angka mesin tidak dipakai menutupi mekanisme — dan
supaya mekanisme yang terbukti tidak ditutupi angka mesin yang gagal:

1. **Mekanisme** — test deterministik (bagian 5). Tidak peduli mesin
   sibuk atau tidak, hasilnya sama.
2. **Waktu** — pengukuran A/B dua build dengan skenario, mesin, versi
   Chrome, dan urutan trial identik (bagian 4). Hasilnya: **tidak
   terbukti membaik**, dan itu dilaporkan apa adanya.

Kegagalan di jalur 2 bukan alasan menghapus jalur 1 — dan jalur 1
bukan alasan mengabaikan jalur 2.

**Trade-off?** Tiga, semuanya nyata:

- **Kompleksitas kode vs performa:** 6 kelas widget baru untuk 3
  halaman; pembaca harus melompati file. Imbalannya scope rebuild jauh
  lebih sempit dan tiap bagian bisa diuji terpisah.
- **`RepaintBoundary` bukan gratis:** ia menambah layer kanvas. Di
  CanvasKit (web) itu biaya nyata — terlihat dari fase `search` yang
  konsisten 6–7% lebih lambat di dua batch. Di GPU perangkat arahnya
  kemungkinan berbalik, tetapi **tidak bisa saya ukur di sini**, jadi
  keputusannya bertumpu pada alasan teoretis, bukan bukti.
- **`const` butuh ekstraksi:** menghasilkan `const` berarti memecah
  widget menjadi kelas terpisah, menambah jumlah simbol publik/file.

**Kapan optimasi premature dihindari?** Justru yang terjadi minggu ini.
Data 3 item tidak pernah butuh pagination; 3 item juga tidak akan
pernah menunjukkan beda `ListView.builder` vs `ListView(children:)`.
Dan pengukuran dengan beban 300 item justru menunjukkan hal yang tidak
diharapkan: **mengurangi rebuild belum tentu mengurangi waktu**, bila
rebuild yang dihemat bukan bagian dominan dari total kerja.

Pelajarannya dua arah dan sama pentingnya: (a) jangan mengklaim
optimasi bekerja tanpa mengukur; (b) jangan berhenti mengukur hanya
karena hasilnya tidak sesuai harapan — laporkan apa adanya, dan
identifikasi sinyal mana yang konsisten (`nav-list` lebih cepat,
`search` lebih lambat) versus mana yang noise (`scroll`, heap).

