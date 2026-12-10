# Review Manual Fase 2 — Home Cockpit, Pencarian Global & DriveClub

> **Tanggal review:** 10 Desember 2026
> **Reviewer:** Claude (review manual + SonarQube profil "Nine Flutter", gate "Nine Gate")
> **Kode yang direview:** `lib/features/home/**` (domain, data, presentation), wiring di `lib/core/di/injection.dart` & `lib/core/router/*`, `test/features/home/home_module_test.dart`, `test/features/garage/booking_extended_coverage_test.dart`
> **Acuan:** `docs/implementation_plan.md` Fase 2 · `docs/Agents.md` · `docs/code-layering.md` · `docs/style-guide.md`

---

## 0. Ringkasan

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` (`D:\Nine Apps` & `D:\nine ui apps`) | ✅ No issues found |
| `flutter test` | ✅ 131/131 lulus. Ada log error `google_fonts` (font tidak dibundel) di output, tetapi tidak menggagalkan test (F2-09) |
| Coverage keseluruhan | ✅ 82,43% (7.977 / 9.677 baris) |
| Coverage modul `home` | ✅ 87,8% (1.386 / 1.579) |
| SonarQube (`projectVersion=fase-2`) | ✅ 0 bug · 0 vulnerability · rating A/A/A · duplikasi 0,0% · new coverage 87,1% |
| Security Hotspot | ✅ 5 hotspot baru (semuanya fixture di test) sudah ditinjau dan ditandai SAFE, jadi 100% reviewed |
| Quality Gate "Nine Gate" | ✅ **OK** (sebelum hotspot ditinjau: ERROR di `new_security_hotspots_reviewed`) |
| Code smell kode baru | 🟡 62 (19 di `lib/`, 43 di `test/`), semuanya Minor/Major gaya, tanpa Critical/Blocker |
| Kepatuhan Agents.md | 🟡 Ada 2 temuan Major (data palsu & kebocoran lapisan) |
| Status awal | 🟡 Lolos gate otomatis, belum lolos review manual |
| **Status setelah perbaikan** | ✅ **Lolos** (lihat Bagian 6) |

---

## 1. Checklist Fase 2 vs Hasil

| Item rencana | Status | Catatan |
|---|---|---|
| `features/home/` domain, data, presentation | ✅ | Entity, Model + `fromJson`, `HomeRepositoryImpl` dengan `mapExceptionToFailure`, 4 UseCase, 3 BLoC |
| `GlobalSearchBloc` O(n) | ✅ | `_filter` satu kali lintasan (Agents §3.10) |
| `HomeScreen` cockpit dual-material, 0 hardcode color, 0 `BackdropFilter` | ✅ | 0 `Color(0x…)`, 0 `Colors.white/black`, 0 `BackdropFilter`. Masih ada 30 `fontSize:` literal (lihat F2-08) |
| Hero GPS / Dashcam / Smart LED / Empty | ✅ | |
| `HomeSearchScreen` (`/search`) | ✅ | Filter scope, populer, jelajah cepat, empty state |
| `DriveClubLeaderboardScreen` (`/driveclub`) | ✅ | Countdown, podium, tab Mobil/Motor, sheet Share |
| BLoC lewat `BlocProvider` di router (tanpa `sl` di layar) | ✅ | `HomeBloc`, `GlobalSearchBloc`, `DriveClubBloc` di-`registerFactory` |
| Test unit/DTO/repo/BLoC/widget + 3 viewport | ✅ | `home_module_test.dart` |
| Data nyata (bukan dummy) | ❌ | Lihat F2-01, F2-02, F2-03 |

**Yang sudah baik:**
- Struktur Clean Architecture rapi: domain tidak meng-import Flutter maupun data.
- Data source di-inject lewat interface `IHomeDataSource`, dan jam (`now`) bisa diinjeksi sehingga test deterministik.
- Model mem-parse JSON snake_case, jadi kontrak DTO siap diganti ke REST.
- Layar memakai token `AppColors`/`AppSpacing` dan komponen `nine_ui_app` secara konsisten.

---

## 2. Temuan

Severity: **Blocker** (keamanan/data salah ke user) · **Major** (melanggar Agents.md / Clean Architecture) · **Minor** (DRY/KISS, gaya).

### F2-01 — Placeholder user "Aditya Pratama" muncul lagi · **Major**
- **Gejala:** `home_sheet_sections.dart:104`. Jika `ProfileBloc` belum punya nama (user belum login, profil belum termuat, atau error), Home menyapa **"Hai, Aditya Pratama"**.
- **Akar penyebab:** fallback string hardcode. Di Fase 1 user palsu ini sudah sengaja dihapus dari `AuthLocalDataSource` (F1-04).
- **Solusi:** sapaan netral (`'Hai, Sobat Nine'`) bila nama kosong, plus test untuk kondisi profil kosong.

### F2-02 — `HomeDemoDataSource` aktif di semua flavor (termasuk production) · **Major**
- **Gejala:** `injection.dart:104` mendaftarkan `HomeDemoDataSource()` tanpa syarat. Akibatnya user production juga melihat:
  - 3 kendaraan fiktif (Honda HR-V `B 1999 NNE`, dst.),
  - lokasi GPS fiktif di Surabaya,
  - **2.450 Poin** dan 2 item keranjang yang bukan miliknya,
  - aktivitas pesanan / SPK palsu.
- **Akar penyebab:** backend belum punya endpoint kendaraan, IoT, poin, dan leaderboard. Sudah dicek di `D:\Garage Website\Backend\internal`: `customers` hanya punya `/me`, `/me/bookings`, `/communities`.
- **Pembanding:** di Fase 0 (R-05), demo Profile dibatasi `EnvConfig.current.isDev`. Pola yang sama perlu diterapkan di sini.
- **Solusi yang disarankan:** demo hanya di flavor `dev`. Di `staging`/`prod`, data source mengembalikan kegagalan ramah ("Kokpit kendaraan segera hadir"), lalu Home menampilkan empty/coming-soon state. Opsi lain: tetap tampilkan bagian yang datanya nyata, yaitu aktivitas dari `/customers/me/bookings` dan produk dari Mall. **Butuh keputusan produk** (lihat §4).

### F2-03 — Produk "Produk Terbaik" palsu bila katalog Mall kosong/gagal · **Major**
- **Gejala:** `home_sheet_sections.dart:366-386`. Jika `MallBloc.products` kosong, kartu tetap tampil dengan nama, harga (Rp1.850.000 / Rp2.450.000), diskon, dan rating hardcode.
- **Akar penyebab:** fallback `??` ke literal.
- **Dampak:** harga yang tidak ada di katalog tampil ke user, dan rating 4.9 / 5.0 adalah ulasan fiktif.
- **Solusi:** sembunyikan section (atau tampilkan skeleton) bila produk kosong. Rating diambil dari data produk, atau tidak ditampilkan.

### F2-04 — Domain dan data bergantung pada nama route · **Major (Clean Architecture)**
- **Gejala:**
  - `SearchResultItemEntity.targetRoute` adalah string route GoRouter.
  - `home_data_source.dart` meng-import `core/router/route_names.dart`.
- **Akar penyebab:** urusan navigasi (presentation) bocor ke entity domain dan data source. Bila route diganti, data/domain ikut berubah, sehingga *Inward Dependency Rule* dilanggar.
- **Solusi:**
  - Entity membawa tujuan semantik, misalnya `enum SearchDestination { mallCatalog, garageBooking, ticketLookup, accessories, smartLampStudio }`.
  - DTO memetakan string API ke enum.
  - Mapping enum → `RouteNames` dilakukan di `HomeSearchScreen`.

### F2-05 — Duplikasi pembentukan `HomeCockpitSummaryEntity` di `HomeBloc` · **Minor (DRY)**
- **Gejala:**
  - `home_bloc.dart:78-131` menyusun ulang 8 field entity di 3 handler (refresh GPS, toggle kamera, toggle stream).
  - `_onLoad` dan `_onSelectVehicle` menduplikasi blok emit `loaded`.
- **Solusi:** `HomeCockpitSummaryEntity.copyWith(...)` plus satu helper `_emitLoaded(summary)`.

### F2-06 — `HomeRepositoryImpl` mengulang try/catch 4× · **Minor (DRY + Sonar)**
- **Gejala:**
  - 4 blok `try { … } catch (e)` identik.
  - Sonar menandai `avoid_catches_without_on_clauses` ×4.
- **Solusi:** satu helper `_guard<T>(Future<T> Function() run, String fallback)` dengan `on Object catch (e)`.

### F2-07 — Sapaan Home tidak memberi tahu error ganti kendaraan · **Minor**
- **Gejala:** jika `SelectHomeVehicleEvent` gagal, `errorMessage` diset tetapi tidak ada listener yang menampilkannya (tidak ada `BlocListener` / SnackBar di `HomeScreen`). User mengetuk kendaraan dan tidak terjadi apa-apa.
- **Solusi:** `BlocListener` yang menampilkan `errorMessage` sebagai SnackBar ketika `summary != null`.

### F2-08 — 30 `fontSize:` literal di layar home · **Minor (style-guide)**
- **Gejala:** `AppTextStyles.h3.copyWith(fontSize: 17)` dan sejenisnya tersebar di `home_cockpit_hero.dart`, `driveclub_leaderboard_screen.dart`, `home_sheet_sections.dart`.
- **Solusi:** pakai token tipografi yang ada atau tambahkan token baru di `AppTextStyles`. Tidak memblokir, bisa dirapikan bersamaan dengan F2-01..03.

### F2-09 — Log error `google_fonts` di output test · **Minor (test hygiene)**
- **Gejala:** `flutter test` mencetak *"google_fonts was unable to load font PlusJakartaSans-Regular … allowRuntimeFetching is false"*. Test tetap lulus, tetapi log ini menutupi error sungguhan.
- **Akar penyebab:** `theme_and_sanitizer_test.dart:97` mematikan runtime fetching, sementara file font belum ada di `assets/`.
- **Solusi:** bundel `PlusJakartaSans-*.ttf` dan `JetBrainsMono-*.ttf` di `assets/fonts/` (sekaligus memenuhi style-guide offline), atau buat `flutter_test_config.dart` global yang memuat font test.

### F2-10 — 62 code smell baru (Sonar) · **Minor**
- **`lib/` (19):**
  - `avoid_redundant_argument_values` ×6, `prefer_const_constructors` ×3, `prefer_int_literals` ×2, `unnecessary_null_checks` ×1, `omit_local_variable_types` ×1, `unnecessary_lambdas` ×1 (`injection.dart:105`).
  - `avoid_catches_without_on_clauses` ×4 (F2-06).
- **`test/` (43):** `cascade_invocations`, `avoid_redundant_argument_values`, `prefer_const_literals_to_create_immutables`, dan 3× `discarded_futures` di `booking_extended_coverage_test.dart:58/401/448`.
- **Solusi:** bersihkan bersamaan dengan perbaikan F2-01..F2-06.

---

## 3. Security Hotspot yang Ditinjau

| Hotspot | Lokasi | Keputusan | Alasan |
|---|---|---|---|
| `hardcoded_credentials` ×4 | `test/features/auth/auth_module_test.dart:268,269,289,290` | SAFE | Password fixture dummy untuk test `reset-confirm` dengan fake `HttpClientAdapter` |
| `cleartext_http` | `test/features/garage/garage_data_layer_test.dart:59` | SAFE | Base URL `http://garage.test` hanya dipakai fake adapter, tanpa koneksi jaringan |

Tidak ada token/API key di kode. Token SonarQube hanya lewat `-Dsonar.token` (Agents §3.9).

---

## 4. Keputusan yang Dibutuhkan

1. **Data Home di staging/prod (F2-02).** Backend belum punya endpoint kendaraan/IoT/poin/DriveClub. Pilih salah satu:
   - (a) demo hanya di `dev`, dan staging/prod menampilkan *coming soon* (disarankan, konsisten dengan Profile di Fase 0);
   - (b) demo tetap di semua flavor sampai endpoint backend siap (tidak sesuai "no quick hacks").
2. **E2E (Agents §3.4/§3.6):** belum bisa dijalankan untuk Home karena tidak ada endpoint backend.

---

## 5. Rencana Perbaikan

| Urutan | Temuan | Perkiraan dampak |
|---|---|---|
| 1 | F2-01, F2-03 | Hapus fallback palsu, tambah test kondisi kosong |
| 2 | F2-04 | Enum `SearchDestination`, mapping di presentation |
| 3 | F2-02 | Gating flavor sesuai keputusan §4 |
| 4 | F2-05, F2-06, F2-07 | Refactor DRY + listener error |
| 5 | F2-08, F2-09, F2-10 | Kebersihan token tipografi, font test, Sonar smell |

Target setelah perbaikan: `flutter analyze` 0 issue, test 100% lulus, coverage ≥ 80%, Nine Gate OK, dan new code smell di `lib/features/home` = 0.

---

## 6. Hasil Perbaikan (10 Des 2026, 16:12)

Keputusan §4.1: **opsi (a)**. Data demo Home hanya dipakai di flavor `dev`, sedangkan staging/prod menampilkan *"Segera Hadir"*.

### 6.1 Status per temuan

| Temuan | Status | Perubahan |
|---|---|---|
| F2-01 user palsu | ✅ | Akar masalah ternyata di `ProfileState`: nilai bawaannya user "Aditya Pratama" + 2.450 koin. Diganti `UserEntity.empty` (`id 0`). Sapaan Home sekarang "Hai, Sobat Nine" sampai profil asli termuat |
| F2-02 demo di prod | ✅ | `FeatureUnavailableException` → `FeatureUnavailableFailure` (lewat `mapExceptionToFailure`). `HomeUnavailableDataSource` dipakai di non-`dev`. Status `unavailable` ditambahkan di 3 BLoC. Widget `HomeComingSoonState` dipakai di Home, Search, dan DriveClub (dengan tombol "Kembali") |
| F2-03 produk palsu | ✅ | `_BestProductCard` hanya merender `MallProductEntity` asli: harga dan diskon dihitung dari data, gambar dari `imageUrl`, rating fiktif dihapus. Section disembunyikan bila katalog kosong |
| F2-04 route di domain | ✅ | `enum SearchDestination` di domain, DTO mem-parse `destination` (`mall`, `garage`, `ticket_lookup`, `accessories`, `smart_lamp_studio`). Pemetaan ke `RouteNames` ada di `HomeSearchScreen._openDestination`. Data source tidak lagi meng-import router |
| F2-05 DRY BLoC | ✅ | `HomeCockpitSummaryEntity.copyWith`, `_emitLoaded`, `_updateDashcam` |
| F2-06 DRY repository | ✅ | Satu helper `_guard<T>` dengan `on Object catch` |
| F2-07 error ganti kendaraan | ✅ | `HomeScreen` memakai `BlocConsumer`. Listener menampilkan SnackBar sekali per pesan error baru, dan kokpit tetap tampil |
| F2-08 `fontSize` literal | ⏸️ | Ditunda: perlu token tipografi tambahan di `AppTextStyles`/library. Tidak memengaruhi gate |
| F2-09 log `google_fonts` | ✅ | Lihat 6.2 |
| F2-10 code smell | ✅ | `lib/features/home`: 0 isu terbuka. Seluruh kode baru: **0 isu**. Total smell proyek turun 508 → 441 |

### 6.2 Akar masalah font (F2-09) dan temuan saat perbaikan
- **Gejala:** setelah commit library `931f390` (15:25, membundel `PlusJakartaSans-*.ttf`), setiap test pertama yang merender Home di sebuah file gagal dengan *"An animation is still running even after the widget tree was disposed"*. Ini terjadi juga di `widget_test.dart` dan `smart_lighting_bloc_test.dart`.
- **Akar penyebab:** `AppTextStyles` memakai `GoogleFonts.plusJakartaSans`. google_fonts menemukan file `.ttf` yang kini ada di asset library, memuatnya secara async, lalu engine mengirim `fontsChange` setelah test selesai.
- **Solusi:** teks UI memakai font yang dibundel library (`TextStyle(fontFamily: NineTypography.fontFamily, package: 'nine_ui_app')`). Tidak ada lagi unduhan font saat runtime, dan aplikasi bisa bekerja offline. `AppTextStyles.mono` tetap JetBrains Mono (style-guide §Tipografi) via google_fonts.
- **Catatan untuk library `nine_ui_app`:** `NineTypography` memakai `fontFamily: 'PlusJakartaSans'` **tanpa** `package: 'nine_ui_app'`. Font yang dideklarasikan di pubspec package terdaftar sebagai `packages/nine_ui_app/PlusJakartaSans`, sehingga komponen library di aplikasi kemungkinan jatuh ke font bawaan. Disarankan menambahkan `package:` di token library.
- **Catatan:** JetBrains Mono belum dibundel, jadi masih diunduh saat runtime. Disarankan membundelnya di `assets/fonts/` (lisensi OFL).

### 6.3 Verifikasi

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | ✅ No issues found |
| `flutter test` | ✅ **140/140** lulus (9 test baru untuk F2-01..F2-07), tanpa log error font |
| Coverage | ✅ keseluruhan **82,6%** · modul `home` **88,6%** · new code **88,4%** |
| SonarQube | ✅ 0 bug · 0 vulnerability · 0 hotspot terbuka · duplikasi 0,0% · rating A/A/A · **0 isu di kode baru** |
| Quality Gate "Nine Gate" | ✅ **OK** |

### 6.4 Penyesuaian test
- `main_navigation_shell_test.dart`: "PRODUK TERBAIK" sekarang `findsNothing`, karena API Mall tidak dapat dijangkau di widget test, sehingga produk fiktif tidak boleh muncul.
- `home_module_test.dart`: test responsif memuat profil stub secara eksplisit (sebelumnya bergantung pada user palsu bawaan `ProfileState`).
- Test lama Garage/Mall dirapikan untuk `cascade_invocations` dan `discarded_futures` tanpa mengubah perilaku.

### 6.5 Sisa / di luar cakupan Fase 2
- F2-08 (token tipografi) dan bundel JetBrains Mono.
- `AccessoriesDemoDataSource` masih aktif di semua flavor (scope Fase 0/5). Perlu gating yang sama seperti Home.
- `MallBloc._onInit` masih mengisi keranjang dengan 2 item contoh (scope Fase 4).
- E2E Home ke backend belum bisa dijalankan karena endpoint kendaraan, IoT, poin, dan DriveClub belum ada.
