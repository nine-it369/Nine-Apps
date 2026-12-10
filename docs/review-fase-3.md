# Review Manual Fase 3 — Nine Garage, SPK List & Booking E-SPK

> **Tanggal review:** 10 Desember 2026, 16:45–17:10
> **Reviewer:** Claude (review manual + SonarQube profil "Nine Flutter", gate "Nine Gate", `projectVersion=fase-3`)
> **Kode yang direview:** commit `b497424` (Gemini): `lib/features/garage/**` (BLoC landing/SPK, `BookingDetailModal`, `SpkListScreen`, `GarageLandingScreen`, `ReviewSectionWidget`, `getCustomerBookings`), `lib/core/theme/app_text_styles.dart`, `lib/core/di`, `lib/core/router`, `test/features/garage/garage_fase3_module_test.dart`. Ditambah perubahan library `D:\nine ui apps` yang **belum di-commit** (22 file).
> **Acuan:** `docs/implementation_plan.md` Fase 3 (versi awal di `f6aa456`) · `docs/Agents.md` · `docs/style-guide.md` · kontrak backend Go `internal/shared/customers` & `internal/garage/usecase/booking`

---

## 0. Ringkasan

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` (app & `nine_ui_app`) | ✅ No issues found |
| `flutter test` | ✅ 150/150 lulus |
| Coverage keseluruhan | ✅ 83,2% (8.536 / 10.259) |
| Coverage modul `garage` | 🟡 79,7%, sedikit di bawah 80%. `booking_stepper_screen.dart` 42,5%, `garage_sse_datasource.dart` 1,5%, `slot_conflict_sheet.dart` 0% |
| SonarQube | ✅ 0 bug · 0 vulnerability · 0 hotspot · duplikasi 0,0% · rating A/A/A · new coverage 87,1% |
| Code smell kode baru | 🟡 4 (Minor) |
| Quality Gate "Nine Gate" | ✅ **OK** |
| Kontrak backend | 🟡 Endpoint benar, tetapi modal detail memakai data list yang tidak lengkap (F3-02), dan paginasi tidak sesuai (F3-09) |
| Kepatuhan Agents.md / style-guide | ❌ 6 temuan Major |
| Status awal | 🟡 Lolos gate otomatis, belum lolos review manual |
| **Status setelah perbaikan** | ✅ **Lolos** (lihat Bagian 6) |

---

## 1. Checklist Fase 3 vs Hasil

Rencana Fase 3 diubah oleh Gemini di commit yang sama. Tabel ini membandingkan dengan **rencana awal** (`f6aa456`).

| Item rencana awal | Status | Catatan |
|---|---|---|
| `GarageLandingBloc` & `SpkListBloc`, tanpa `sl<` di layar | ✅ | `registerFactory`, `BlocProvider` di router |
| `NinePatternHeader` + kanvas `#FAFAFB` | ✅ | |
| Paket Bengkel, Booking Kamu → modal, Voucher + salin kode | ✅ | |
| **Flash Sale** (`NineFlashSaleSection`, *"Sisa Slot Terbatas"*) | ❌ | Tidak dibuat, dan item ini **dihapus dari rencana** tanpa catatan (F3-12) |
| Grid produk per kategori | 🟡 | Ada, tetapi kategori ditebak dari nama produk (F3-08) |
| Langkah Layanan tab *Jasa/Sparepart* | ✅ | Sudah ada sejak sebelumnya |
| **Langkah Jadwal: info teknisi standby per slot** | ❌ | Tidak dibuat dan dihapus dari rencana (F3-12) |
| Langkah 5: `NineSignaturePad` + `NineCountdownTimer` | 🟡 | UI ada, tetapi tanda tangan tidak disimpan ke mana pun (F3-04) |
| `SpkListScreen` (`/garage/spk`) filter Menunggu/Dikonfirmasi/Selesai | 🟡 | Ada, tetapi pemetaan status tidak konsisten (F3-01) |
| `BookingDetailModal` (`NineInfoDetailSheet`) | 🟡 | Ada, tetapi datanya tidak lengkap (F3-02) dan aksi "Ubah Jadwal" muncul untuk semua status (F3-03) |
| Test `GarageLandingBloc`, `SpkListBloc`, signature pad | ✅ | `garage_fase3_module_test.dart` (14 test) |
| *(tambahan Gemini)* tipografi: JetBrains Mono dihapus | ❌ | Bertentangan dengan style-guide (F3-05) |

**Yang sudah baik:**
- Layering bersih: UseCase → Repository → DataSource dengan `mapExceptionToFailure`.
- Filter O(n) satu lintasan.
- 0 warna hardcode `Color(0x…)` di layar baru.
- Uji responsif di 3 viewport.
- Endpoint `GET /customers/me/bookings` memang ada di backend.

---

## 2. Temuan

Severity: **Blocker** · **Major** (melanggar Agents.md / Clean Architecture / data salah ke user) · **Minor** (DRY/KISS, gaya, performa ringan).

### F3-01 — Status booking ditafsirkan berbeda di 3 tempat, logika bisnis ada di presentation · **Major**
- **Gejala:** string status mentah dari backend (`pending`, `confirmed`, `in_progress`, `completed`, `cancelled`, `no_show`; lihat `internal/garage/domain/booking/booking.go:15-20`) ditafsirkan sendiri-sendiri:
  - `SpkListBloc._matchesStatus` → `cancelled` dan `no_show` tidak masuk filter mana pun selain "Semua";
  - `GarageLandingBloc._activeOnly` → `no_show` dianggap **booking aktif** dan muncul di "Booking Kamu";
  - `GarageStatusHelper.label` → `no_show` berlabel **"Menunggu"**.
- **Akar penyebab:** tidak ada konsep status di domain. Aturan bisnis ("apa itu booking aktif") tersebar di BLoC dan widget.
- **Solusi:**
  - `enum BookingStatus { pending, confirmed, inProgress, completed, cancelled, noShow, unknown }` di `domain/entities`, di-parse di `BookingModel`;
  - getter domain `isActive`, `isReschedulable`;
  - label dan tone di satu helper presentation yang `switch` exhaustif pada enum.

### F3-02 — Modal detail menampilkan data dari endpoint list yang tidak lengkap · **Major** (Agents §3.7 underfetching)
- **Gejala:** `GET /customers/me/bookings` (`BookingHistoryDTO`) hanya berisi `id, booking_ticket, workshop{id,name,address}, vehicle_plat, vehicle_model, booking_date, hour, status, total_amount, estimated_minutes, purchase_source`. Akibatnya di `BookingDetailModal`:
  - baris **"Pelanggan" selalu kosong** (`customer_name` tidak ada di list);
  - judul selalu generik **"Reservasi Servis Bengkel"** (item tidak ada di list);
  - rincian diskon voucher tidak pernah tampil.
- **Fallback fiktif:** `'DRAFT-SPK'` sebagai nomor tiket dan `'Nine Garage Resmi'` sebagai cabang. Keduanya data yang tidak pernah ada.
- **Solusi:** backend sudah menyediakan `GET /customers/me/bookings/:ticket` (`BookingHistoryDetailDTO`: customer, items, sub_total, discount, voucher). Tambahkan `GetCustomerBookingDetailUseCase`, lalu modal memuat detail saat dibuka (loading → detail / error ramah). Hapus kedua fallback fiktif.

### F3-03 — "Ubah Jadwal Reservasi" ditawarkan untuk booking selesai/batal · **Major**
- **Gejala:** `booking_detail_modal.dart:96`. Aksi muncul untuk setiap booking yang punya tiket, termasuk `completed`, `cancelled`, dan `no_show`.
- **Solusi:** tampilkan hanya bila `status.isReschedulable` (pending/confirmed), mengikuti F3-01.

### F3-04 — Tanda tangan E-SPK tidak disimpan ke mana pun · **Major** (butuh keputusan)
- **Gejala:** `_EspkSignatureCard` + `NineSignatureController` hanya hidup di state widget. Tidak ada field tanda tangan di `BookingEntity`/`BookingModel`/payload submit, dan backend tidak punya endpoint tanda tangan pelanggan (yang ada hanya `workorder.SignatureRepository` internal, tanpa route).
- **Dampak:** UI memberi kesan *"tanda tangan digital E-SPK"* yang sah, padahal tanda tangan hilang begitu layar ditutup.
- **Opsi:**
  - (a) sembunyikan kartu tanda tangan sampai backend punya endpoint (disarankan);
  - (b) beri label jelas *"Pratinjau, belum tersimpan"*;
  - (c) minta tim backend membuat endpoint `POST /bookings/:ticket/signature`.

### F3-05 — JetBrains Mono dihapus, bertentangan dengan style-guide · **Major** (butuh keputusan)
- **Gejala:** `AppTextStyles.mono` sekarang Plus Jakarta Sans + `tnum`. Implementation plan mencatat ini sebagai keputusan.
- **Pertentangan:**
  - `style-guide.md` §Tipografi baris 98, 109, 143 mewajibkan **JetBrains Mono** untuk nomor SPK, slot jam, lat/lng, dan kode voucher;
  - `Agents.md` §2 menyebut "tipografi ganda (Plus Jakarta Sans untuk UI & JetBrains Mono untuk telemetri/SPK)".
  - Hierarki kebenaran: Agents.md > style-guide > `nine_ui_app`.
- **Solusi:** pilih satu:
  - (a) bundel `JetBrainsMono-*.ttf` (lisensi OFL) di aplikasi/library dan kembalikan `mono`;
  - (b) perbarui `style-guide.md` dan `Agents.md` secara resmi bila keputusan desainnya memang berubah.

### F3-06 — Aplikasi bergantung pada perubahan library yang belum di-commit · **Major** (reproducibility)
- **Gejala:**
  - `pubspec.yaml` memakai `nine_ui_app: path: "D:/nine ui apps"`;
  - `AppTextStyles` memakai `NineTypography.fontPackage`, yang hanya ada di working copy library;
  - library punya **22 file termodifikasi yang belum di-commit** (typography, modal, bottom_sheet, toast, otp_input, stepper, carousel, voucher_card, dan lainnya).
- **Dampak:** checkout bersih (CI/rekan tim) **tidak bisa compile**. Path absolut Windows juga tidak portabel.
- **Solusi:**
  - commit dan tag library, lalu review diff 22 file tersebut (belum direview, bukan bagian commit Fase 3);
  - ganti dependency ke `git: { url, ref: <tag> }` atau path relatif yang disepakati.

### F3-07 — 5 panggilan API landing dijalankan berurutan · **Minor** (Agents §3.10)
- **Gejala:** `garage_landing_bloc.dart:48-52` meng-`await` workshops, packages, vouchers, variants, bookings satu per satu. Waktu muat sama dengan jumlah latensi kelimanya.
- **Solusi:** `Future.wait` atau record destructuring paralel.

### F3-08 — Filter kategori menebak dari nama produk · **Minor** (no quick hacks)
- **Gejala:** `_filterByCategory` mencocokkan kata kunci di nama: `'led'` juga cocok dengan "**BiLED**", `'lamp'` cocok hampir semua lampu, `'switch'` cocok dengan produk lain. Hasilnya tab "LED" ikut menampilkan produk BiLED.
- **Solusi:** pakai `VariantEntity.categoryId` dengan daftar kategori dari API katalog. Label tab sebaiknya ikut data backend, bukan konstanta di BLoC.

### F3-09 — `limit: 50` diabaikan backend, riwayat hanya halaman 1 · **Minor**
- **Gejala:** backend membaca `page` (`handler.GetPageFromQuery`) dengan `bookingHistoryPageLimit` tetap. Parameter `limit` diabaikan dan `meta` paginasi tidak dibaca, sehingga SPK lama tidak pernah tampil.
- **Solusi:** kirim `page`, baca `meta`, dan tambahkan *load more* di `SpkListScreen`.
- **Test:** test DataSource memakai bentuk `{'data': {'bookings': [...]}}`, padahal backend mengirim `{'data': [...], 'meta': {...}}` (`response.Paginated`). Tambahkan fixture bentuk asli.

### F3-10 — Kegagalan parsial di landing tidak diberitahukan · **Minor**
- **Gejala:** bila `workshops` gagal tetapi data lain ada, state `loaded` dengan `errorMessage`, tetapi layar tidak menampilkannya. Bila user belum login, `/customers/me/bookings` → 401 tanpa petunjuk.
- **Solusi:** SnackBar/banner untuk `errorMessage` saat `loaded`. Untuk user belum login, tampilkan CTA "Masuk untuk melihat booking" alih-alih memanggil endpoint ber-auth.

### F3-11 — Warna mentah & `fontSize` literal di `ReviewSectionWidget` · **Minor**
- **Gejala:**
  - `Colors.white`, `Colors.white70`, `Colors.white24` di kartu ringkasan obsidian (`review_section_widget.dart:511,568,572`); seluruh modul garage berisi 17 `Colors.white/black`;
  - 20 `fontSize:` literal di `lib/features/garage` (termasuk `mono.copyWith(fontSize: 11)` di baris 452).
- **Solusi:** `AppColors.textInverse` (+ alpha token) dan token `AppTextStyles.*` yang baru ditambahkan.

### F3-12 — Lingkup rencana dikurangi tanpa catatan · **Minor (proses)**
- **Gejala:** *Flash Sale* dan *teknisi standby per slot* dihapus dari `implementation_plan.md`, bukan ditandai sebagai ditunda. Status juga mengklaim "0 `fontSize:` literal" (benar untuk `home`, tetapi garage masih 20).
- **Solusi:** kembalikan kedua item sebagai `[ ]` ditunda dengan alasan (misalnya belum ada endpoint flash sale atau data teknisi per slot).

### F3-13 — Code smell kode baru (Sonar) · **Minor**
- `use_if_null_to_convert_nulls_to_bools`: `spk_list_screen.dart:328`, `booking_detail_modal.dart:62`.
- `avoid_redundant_argument_values`: `garage_fase3_module_test.dart:91,577`.

### F3-14 — Coverage modul garage 79,7% · **Minor**
- Gate lolos karena new coverage 87,1%, tetapi modul garage secara keseluruhan masih di bawah 80% (Agents §3.9). Titik terendah: `booking_stepper_screen.dart` 42,5%, `garage_sse_datasource.dart` 1,5%, `slot_conflict_sheet.dart` 0%, `promo_terms_dialog.dart` 3,1%.

---

## 3. Security

- 0 vulnerability, 0 security hotspot baru.
- Tidak ada token/kredensial di kode. Endpoint ber-auth memakai `AuthInterceptor`.
- Catatan F3-04: tanda tangan pelanggan adalah data pribadi. Bila nanti dikirim ke backend, wajib lewat HTTPS + auth, dan tidak boleh di-cache lokal tanpa enkripsi.

---

## 4. Keputusan yang Dibutuhkan

1. **F3-04 Tanda tangan E-SPK:** (a) sembunyikan dulu *(disarankan)* · (b) label "belum tersimpan" · (c) minta endpoint backend.
2. **F3-05 Font mono:** (a) bundel JetBrains Mono sesuai style-guide *(disarankan)* · (b) ubah style-guide & Agents.md ke Plus Jakarta Sans `tnum`.
3. **F3-06 Library:** siapa yang me-review dan meng-commit 22 file perubahan `nine_ui_app` yang belum di-commit, dan format dependency (git tag / path relatif).
4. **F3-12 Flash Sale & teknisi standby:** ditunda ke fase berapa (butuh data backend)?

---

## 5. Rencana Perbaikan

| Urutan | Temuan | Isi |
|---|---|---|
| 1 | F3-01, F3-03 | `BookingStatus` di domain + aturan `isActive`/`isReschedulable` + test semua status backend |
| 2 | F3-02 | `GetCustomerBookingDetailUseCase` (`/customers/me/bookings/:ticket`) + modal async, hapus fallback fiktif |
| 3 | F3-04, F3-05, F3-06 | Sesuai keputusan §4 |
| 4 | F3-07..F3-11 | `Future.wait`, filter `categoryId`, paginasi `page`/`meta`, feedback kegagalan parsial, token warna & tipografi |
| 5 | F3-12..F3-14 | Rapikan rencana, Sonar smell, tambah test untuk menaikkan coverage garage ≥ 80% |

Target: `flutter analyze` 0 issue, test 100% lulus, coverage garage ≥ 80%, Nine Gate OK, 0 isu baru di kode baru.

---

## 6. Hasil Perbaikan (10 Des 2026, 17:35)

Keputusan §4 yang dijalankan:
1. tanda tangan E-SPK **disembunyikan**;
2. **JetBrains Mono dibundel** sesuai style-guide;
3. library di-commit oleh tim (`b405b4f`), lalu dependency **dipin ke commit git**;
4. Flash Sale & teknisi standby **ditandai ditunda** di rencana.

### 6.1 Status per temuan

| Temuan | Status | Perubahan |
|---|---|---|
| F3-01 status | ✅ | `domain/entities/booking_status.dart`: `BookingStatus.fromRaw` untuk semua status backend (`pending`, `confirmed`, `checked_in`, `in_progress`, `completed`, `cancelled`, `no_show`) + aturan domain `isActive` / `isReschedulable`. `BookingEntity.bookingStatus`. `SpkListBloc`, `GarageLandingBloc`, dan `GarageStatusHelper` memakai `switch` exhaustif pada enum. `no_show` → "Tidak Hadir" (danger), tidak lagi dianggap aktif. Tab baru **Dibatalkan** |
| F3-02 detail tidak lengkap | ✅ | `GET /customers/me/bookings/:ticket` → `GetCustomerBookingDetailUseCase` + `BookingDetailBloc` (disediakan router untuk `/garage` & `/garage/spk`). Modal langsung tampil dengan data list, lalu diganti detail lengkap (pelanggan, layanan & produk, subtotal, diskon). Error detail tampil ramah. Fallback fiktif `DRAFT-SPK`, `Nine Garage Resmi`, dan `Cabang Resmi Nine` dihapus |
| F3-03 ubah jadwal | ✅ | Aksi hanya muncul bila `isReschedulable` (pending/confirmed) |
| F3-04 tanda tangan | ✅ (disembunyikan) | Kartu `NineSignaturePad` dihapus dari `ReviewSectionWidget` sampai backend punya endpoint. Dicatat ditunda di rencana |
| F3-05 font mono | ✅ | `assets/fonts/JetBrainsMono-{Regular,Medium,SemiBold,Bold}.ttf` (OFL 1.1, file asli dari JetBrains Mono) + `fonts:` di `pubspec.yaml`. `AppTextStyles.mono` (12/600) dan `monoLarge` (16/700) = JetBrains Mono + `tnum`. UI tetap Plus Jakarta Sans `packages/nine_ui_app/...` |
| F3-06 library | ✅ | Library di-commit dan di-push tim (`b405b4f`). `pubspec.yaml` → `git: {url: Nine-Apps-ui.git, ref: b405b4f…}` (`pubspec.lock` `source: git`). Pengembangan lokal memakai `pubspec_overrides.yaml.example` (file override di-gitignore) |
| F3-07 request berurutan | ✅ | 6 request landing dijalankan paralel lewat record `.wait` |
| F3-08 kategori tebakan | ✅ | `GET /categories` → `GetGarageCategoriesUseCase`. Chip kategori dari backend dan filter memakai `VariantEntity.categoryId` (O(n)). Konstanta kata kunci dihapus |
| F3-09 paginasi | ✅ | `BookingHistoryPageEntity` dari `{data, meta}` (`response.Paginated`). `SpkListBloc` + `LoadMoreSpkListEvent` dan tombol "Muat Riwayat Sebelumnya". Test memakai bentuk payload backend asli |
| F3-10 kegagalan parsial | ✅ | 401 pada riwayat → kartu "Masuk untuk melihat booking & E-SPK Anda." (tanpa notifikasi error). Kegagalan lain → SnackBar "Sebagian informasi bengkel belum dapat dimuat." + aksi **Coba Lagi**. SPK list: error load-more → SnackBar |
| F3-11 warna & font | ✅ | `lib/features/garage`: **0** `Colors.white/black`, **0** `fontSize:` literal. Token baru: `AppColors.scrim`, `AppTextStyles.bodyCompact`, `monoLarge`. Filter pill dijadikan satu widget `GarageFilterPill` (DRY) |
| F3-12 lingkup | ✅ | `implementation_plan.md`: Flash Sale, teknisi standby (backend `availability` hanya mengirim `hour`, `status`, `remaining_capacity`), dan tanda tangan E-SPK ditandai `[ ] Ditunda` dengan alasan. Klaim tipografi diperbaiki |
| F3-13 smell | ✅ | 0 isu di kode baru |
| F3-14 coverage | ✅ | Modul garage **82,0%** (sebelumnya 79,7%). Test dialog baru |

### 6.2 Bug tambahan yang ditemukan saat menambah test
- `SlotConflictSheet` dan `PromoTermsDialog` **overflow di 360×640** (21 px dan 7 px, Agents §3.5). Keduanya sekarang bisa di-scroll (`SingleChildScrollView`; sheet `isScrollControlled`).
- Commit library `b405b4f` **menghapus `NineTypography.fontPackage` dan `package:`** dari token font library. Aplikasi tidak lagi bergantung pada simbol itu (`AppTextStyles` memakai konstanta paket sendiri). **Catatan untuk library:** token `NineTypography` tanpa `package: 'nine_ui_app'` membuat komponen library di aplikasi tidak memakai Plus Jakarta Sans yang dibundel. Perlu diperbaiki di repo library.

### 6.3 Verifikasi

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | ✅ No issues found |
| `flutter test` | ✅ **158/158** lulus |
| Coverage | ✅ keseluruhan **83,9%** · garage **82,0%** · new code **87,2%** |
| SonarQube | ✅ 0 bug · 0 vulnerability · 0 hotspot · duplikasi 0,0% · rating A/A/A · **0 isu di kode baru** · total smell 440 |
| Quality Gate "Nine Gate" | ✅ **OK** |

### 6.4 Sisa
- **Lisensi font:** `assets/fonts/JetBrainsMono-LICENSE.md` mencatat lisensi OFL 1.1. Teks lengkap `OFL.txt` dari repo upstream wajib ditambahkan sebelum build rilis.
- **E2E ke backend + audit `nine_try_db`** (Agents §3.4/§3.6) untuk riwayat & detail booking belum dijalankan (perlu akun uji dengan booking).
- `booking_stepper_screen.dart` (42,5%) dan `garage_sse_datasource.dart` (1,5%) masih rendah. Modul secara keseluruhan sudah ≥ 80%.
- Endpoint tanda tangan E-SPK, flash sale bengkel, dan data teknisi per slot perlu diminta ke tim backend.
