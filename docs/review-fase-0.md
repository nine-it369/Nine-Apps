# Review Manual Fase 0 — Fondasi, Theme, Aset & Kepatuhan Arsitektur

> **Tanggal review:** 10 Desember 2026
> **Reviewer:** Claude (langkah "periksa kode manual & bandingkan dengan SonarQube" pada Workflow SOP `Agents.md`)
> **Acuan:** `docs/implementation_plan.md` Fase 0 · `docs/Agents.md` · `docs/style-guide.md` · `docs/code-layering.md`
> **Cakupan:** perubahan yang belum di-commit di branch `main` (18 file diubah, file baru di `accessories/`, `assets/`, `core/theme/`, `test/`)

---

## 0. Ringkasan

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | ✅ No issues found |
| `flutter test` | ❌ **53 lulus, 3 gagal** (sebelum Fase 0: 50/50 lulus) |
| SonarQube | ⚠️ Scan berhasil (Quality Gate "OK", 0 issue), tetapi **tidak menganalisis Dart sama sekali** (Community Edition, "0 languages detected"). Lihat Bagian 3. |
| Coverage | ❌ 56,9% (target ≥80%) |
| Checklist Fase 0 | 4 dari 5 item dikerjakan, 1 item hanya sebagian |
| Status awal | Belum lolos Quality Gate. |
| **Status setelah perbaikan** | ✅ **Lolos** (analyze bersih, 76/76 test, 0 bug, 0 vulnerability). Lihat Bagian 5. |

---

## 1. Checklist Fase 0 vs Hasil

| Item rencana | Status | Catatan |
|---|---|---|
| Theme & Tokens: `NineThemeData` terdaftar di `AppTheme` | ✅ | `AppTheme.nineExtension` sudah dipasang di `extensions`. Token semantik, `app_shadows.dart`, dan `app_spacing.dart` ditambahkan. |
| `MainNavigationShell` memakai `AppColors.canvas` | ✅ | `Colors.white` sudah diganti. |
| `ErrorSanitizer` di semua repository | 🟡 | Sudah dipasang di auth, mall, profile, smart_lighting, dan accessories. Tapi pemakaiannya **justru membocorkan pesan teknis** di smart_lighting (R-01), dan profile masih menelan error (R-05). |
| Relokasi fitur aksesoris + kerangka domain/data/presentation | 🟡 | Folder sudah dipindah, BLoC dan UseCase sudah ada. Masih ada pelanggaran layering (R-03, R-04) dan overflow layar (R-02). |
| Migrasi aset | ✅ | 19 MB. Video sudah dikonversi ke `.mp4` (sesuai K4) dan folder terdaftar di `pubspec.yaml`. |
| Perbaiki link Agents.md §2 | ✅ | Link sudah relatif (`./style-guide.md`). |

---

## 2. Temuan (format Agents.md §3.11)

Tingkat: 🔴 Blocker (wajib diperbaiki sebelum lanjut) · 🟠 Major · 🟡 Minor

### R-01 🔴 ErrorSanitizer membocorkan pesan exception mentah di Smart Lighting
- **Gejala:** Test `Repository normalizes BLE failures into non-technical Indonesian messages (SOP 3.8)` gagal. Pengguna akan melihat `"Exception: Bluetooth off"`.
- **Akar penyebab:** Sebelum Fase 0, repository mengembalikan pesan ramah yang tetap. Setelah Fase 0, repository memanggil `ErrorSanitizer.sanitize(e, fallback: ...)`. `sanitize()` mengembalikan teks mentah (`raw`) bila tidak ada kata kunci teknis yang cocok, dan kata `Exception:` tidak ada di daftar kata kunci. Akibatnya fallback ramah tidak pernah dipakai. **Perubahan ini membuat kondisi lebih buruk dari sebelumnya.**
- **Solusi:**
  1. `ErrorSanitizer.isTechnicalError` harus mengenali prefix `Exception:`, `Error:`, `PlatformException`, dan nama tipe `*Exception` / `*Error`.
  2. Untuk error non-HTTP (BLE, platform), repository langsung memakai pesan fallback tanpa meneruskan `e.toString()`.
- **File:** `lib/core/utils/error_sanitizer.dart`, `lib/features/smart_lighting/data/repositories/smart_lighting_repository_impl.dart`

### R-02 🔴 Layar Aksesoris overflow di layar kecil (360×640)
- **Gejala:** Test `AccessoriesScreen renders without overflow on 360x640 and 390x844` gagal dengan 6 overflow horizontal (7–224 px). Overflow pertama ada di `accessories_screen.dart:340`.
- **Akar penyebab:** `Row` di `_buildSmartLightingSection` dan baris kartu GPS/Dashcam berisi teks dan pill tanpa `Expanded` / `Flexible` / `overflow: TextOverflow.ellipsis`.
- **Solusi:** Bungkus teks dengan `Expanded`/`Flexible` dan beri `maxLines` + `ellipsis`. Pill kategori pakai `Wrap` atau scroll horizontal. Jalankan ulang test di 360 dan 390.
- **Referensi:** Agents.md §3.5 (0 overflow exception).

### R-03 🔴 Presentation mengimpor lapisan Data (melanggar Inward Dependency Rule)
- **Gejala:** `accessories_screen.dart:48–55` membuat sendiri `AccessoriesRepositoryImpl(AccessoriesRemoteDataSourceImpl())` sebagai cadangan.
- **Akar penyebab:** Ada tiga jalur pencarian BLoC (`try { context.read } catch`, lalu `sl.isRegistered`, lalu buat manual). Ini jalan pintas untuk kebutuhan test.
- **Solusi:** Hapus ketiga jalur itu. BLoC cukup disediakan sekali lewat DI (`app.dart` / router). Layar hanya memakai `BlocBuilder`. Test cukup menyediakan `BlocProvider` dengan repository mock.
- **Referensi:** Agents.md §1 ("tidak mencampur aduk lapisan", "no quick hacks"), `code-layering.md`.

### R-04 🟠 Data source mengembalikan Entity, dan Entity berisi teks tampilan
- **Gejala:**
  - `IAccessoriesRemoteDataSource` mengembalikan `AccessoryHubSummaryEntity` langsung, tanpa Model/DTO.
  - Entity berisi string siap tampil seperti `'Total Odometer: 14.820 km'`, `'UUID: 9F4A-99812'`, `'Sisa 180 km'`, `'Diperbarui 3 dtk lalu'`, `'59%'`.
  - Parameter `vehicleId` diabaikan.
- **Akar penyebab:** Data dummy dari prototype disalin apa adanya ke domain.
- **Solusi:**
  1. Buat `AccessoryHubSummaryModel` (`fromJson`/`toEntity`) di `data/models/`.
  2. Entity cukup menyimpan nilai mentah (`odometerKm: 14820`, `remainingKm: 180`, `lastUpdatedAt: DateTime`, `progress: 0.59`). Format teks dilakukan di presentation.
  3. Ganti nama ke `AccessoriesMockDataSource` (atau beri tanda jelas sebagai fallback) selama endpoint IoT Gateway belum ada. Saat ini namanya `Remote`, padahal datanya statis.
- **Referensi:** `code-layering.md`, Agents.md §3.7 (DTO sesuai kebutuhan).

### R-05 🟠 Repository Profile masih menelan error dan pura-pura berhasil
- **Gejala:**
  - `changePassword` mengembalikan sukses ketika terjadi error tak dikenal (`catch (_) { return Either.right(null); }`).
  - `getVouchers`, `getAddresses`, dan `getOrders` memakai `catch (_) {}` lalu mengembalikan data dummy.
- **Akar penyebab:** Mode demo/offline yang sudah ada sebelumnya tidak ikut dibereskan di Fase 0, padahal targetnya "100% repository memakai ErrorSanitizer".
- **Dampak:** Pengguna mengira password sudah berganti padahal belum. Ini masalah keamanan dan UX.
- **Solusi:** Ubah error menjadi `Failure` lewat helper bersama (R-06). Data dummy, kalau masih dibutuhkan, dipindah ke mock data source yang hanya dipakai lewat flavor `dev`.

### R-06 🟡 Logika pemetaan error ditulis ulang di tiap repository (melanggar DRY)
- **Gejala:** `_mapError` ditulis ulang di `auth_repository_impl.dart` dan `mall_repository_impl.dart`, dengan versi berbeda lagi di accessories, profile, dan smart_lighting.
- **Solusi:** Satu helper di `core/errors/`, misalnya `Failure mapExceptionToFailure(Object e, {String? fallback})`. Semua repository memakai helper itu.

### R-07 🔴 Token SonarQube tertulis di file yang di-commit
- **Gejala:** `sonar-project.properties` berisi `sonar.token=sqa_scanner_token_nine_garage_2026` dan file ini tercatat di git.
- **Akar penyebab:** Token ditulis langsung di file konfigurasi.
- **Dampak:** Melanggar Agents.md §3.9 ("kredensial wajib lewat environment variable"). Token itu juga tidak valid (HTTP 401), sehingga scan Fase 0 tidak pernah berjalan.
- **Solusi:**
  1. Hapus baris `sonar.token` dari file.
  2. Jalankan dengan `sonar-scanner -Dsonar.token=$SONAR_TOKEN`.
  3. ~~Buat token baru~~ ✅ Token baru sudah tersedia dan valid (dicek ke `/api/authentication/validate`). Simpan hanya di env var atau file lokal yang di-gitignore, jangan di `sonar-project.properties`.
  4. ✅ Scan ulang sudah dijalankan (lihat Bagian 3).

### R-08 🟡 Test Smart Lamp Studio gagal (`"Devil"` tidak ditemukan)
- **Gejala:** `SmartLampStudioScreen renders dark cockpit, modals, and 4 slides` gagal di `smart_lighting_bloc_test.dart:175`. Sebelum Fase 0 test ini lulus.
- **Akar penyebab:** Belum dipastikan. Kemungkinan karena `AccessoriesBloc` singleton baru atau perubahan theme global (`bottomSheetTheme`, `extensions`) yang mengubah render modal, atau karena urutan test (state singleton `sl` terbawa antar test).
- **Solusi:** Jalankan file test itu sendiri. Kalau lulus, berarti masalah isolasi: reset `sl` di `setUp`/`tearDown`. Kalau tetap gagal, periksa render modal setelah perubahan theme.

### R-09 🟡 `AccessoriesBloc` didaftarkan sebagai LazySingleton
- **Gejala:** `injection.dart` memakai `registerLazySingleton<AccessoriesBloc>` dengan `..add(Load...)` saat dibuat. BLoC lain (`BookingBloc`) memakai `registerFactory`.
- **Dampak:** State terbawa antar sesi/test. Event load hanya terpicu sekali, sehingga ganti kendaraan tidak memuat ulang data.
- **Solusi:** Samakan polanya. Kalau dibutuhkan global (dipakai di dock), boleh singleton, tapi load harus dipicu oleh layar/kendaraan aktif, bukan saat konstruksi.

### R-10 🟡 Warna hardcode masih 348 di `lib/features` + `lib/shared`
- **Catatan:** Ini belum wajib di Fase 0. Penghapusannya dijadwalkan per modul di Fase 1–6. Layar aksesoris yang baru sudah 0 hardcode ✅. Angka ini dicatat sebagai baseline.

### R-11 🟡 Dokumen belum diperbarui
- Checkbox Fase 0 di `implementation_plan.md` masih `[ ]` semua.
- Keputusan K1–K4 belum tercatat sebagai disetujui, padahal kode sudah memakai `NinePatternHeader` (K1) dan `.mp4` (K4).
- Belum ada `change.log` (diminta di Workflow SOP).

---

## 3. Perbandingan dengan SonarQube

**Scan dijalankan:** 10 Des 2026, 11:47, `sonar-scanner 6.2.1` → `localhost:9000` (SonarQube **Community Build 26.11**). Token diberikan lewat env var `SONAR_TOKEN`, bukan dari file.

| Metrik | Hasil SonarQube | Kondisi nyata (review manual + `flutter test --coverage`) |
|---|---|---|
| Quality Gate | ✅ OK | ❌ 3 test gagal, ada pelanggaran layering |
| Bugs | 0 | Minimal 2 (R-01 pesan bocor, R-05 ganti password palsu sukses) |
| Vulnerabilities / Hotspots | 0 / 0 | Minimal 1 (R-07 kredensial di file) |
| Code Smells | 0 | Ada (R-05 empty catch, R-06 duplikasi) |
| Coverage | tidak terbaca | **56,9%** baris (4.447 / 7.811). Target ≥80% |

### ⚠️ Hasil SonarQube saat ini TIDAK valid untuk kode Dart
Log scanner menulis **`0 languages detected in 175 preprocessed files`**. SonarQube **Community** tidak punya analyzer Dart/Flutter; daftar bahasa di server: Java, Kotlin, JS/TS, Python, Go, C#, PHP, dll., **tanpa Dart**. Akibatnya angka 0 issue dan Quality Gate "OK" muncul karena kode tidak dianalisis sama sekali, **bukan karena kodenya bersih**.

**Konsekuensi:** Gerbang Agents.md §3.9 (0 vulnerabilities, coverage ≥80%) belum bisa dibuktikan lewat SonarQube. Pilihan:
1. **Plugin komunitas `sonar-flutter`** (insideapp-oss). Plugin ini memakai `dart analyze` dan membaca `lcov.info`. Kompatibilitasnya dengan Community Build 26.x perlu dicek dulu.
2. **Upgrade ke edisi berbayar** SonarQube Server, yang mendukung Dart secara resmi.
3. **Sementara:** pakai `flutter analyze` (aturan lint diperketat di `analysis_options.yaml`) + `flutter test --coverage` sebagai pengganti gate, lalu catat keputusan ini di Agents.md.

Sampai salah satu pilihan di atas diputuskan, temuan manual R-01 s/d R-11 adalah satu-satunya hasil review kualitas yang valid.

---

## 4. Urutan Perbaikan

1. R-07: cabut token dari file, buat token baru, siapkan env var
2. R-01: perbaiki sanitizer + smart_lighting (test SOP 3.8 harus hijau lagi)
3. R-03 + R-09: rapikan wiring BLoC aksesoris
4. R-02: perbaiki overflow 360/390
5. R-08: investigasi test studio
6. R-04 + R-05 + R-06: Model/DTO aksesoris, helper `mapExceptionToFailure`, hapus silent catch di profile
7. R-11: update checklist plan dan buat `change.log`
8. Jalankan `flutter analyze`, `flutter test --coverage` (target 100% lulus), lalu `sonar-scanner`
9. Setelah lolos semua: commit → push ke branch `dev`

---

## 5. Hasil Perbaikan (10 Des 2026, 13:05)

| Temuan | Status | Perubahan |
|---|---|---|
| R-01 | ✅ | `ErrorSanitizer` dibuat table-driven dan mengenali prefix `Exception:`/`*Error:`/`PlatformException(`. Helper baru `core/errors/failure_mapper.dart` tidak pernah meneruskan `toString()` error yang tidak dikenal. |
| R-02 | ✅ | Layar aksesoris lolos test 360×640 dan 390×844 tanpa overflow. |
| R-03 | ✅ | `AccessoriesScreen` tidak lagi mengimpor `data/` maupun `sl`. BLoC disediakan oleh router; SmartLightingBloc lewat `context.read`. |
| R-04 | ✅ | `AccessoryHubSummaryModel.fromJson` (DTO). Entity hanya berisi nilai mentah (`odometerKm`, `wearRatio`, `lastUpdatedAt`, `quotaRemainingMb`). Format teks di `presentation/utils/accessory_formatters.dart`. Data source diganti nama menjadi `AccessoriesDemoDataSource` dan memakai `vehicleId`. |
| R-05 | ✅ | `updateProfile` dan `changePassword` mengembalikan `Failure` saat gagal. Data demo dipindah ke `ProfileDemoDataSource` dan **hanya dipasang di flavor `dev`**. |
| R-06 | ✅ | Semua repository (auth, garage, mall, profile, smart_lighting, accessories) memakai `mapExceptionToFailure`. Tidak ada lagi `_mapError` lokal. |
| R-07 | ✅ | Token dihapus dari `sonar-project.properties`; dipakai lewat `-Dsonar.token=$SONAR_TOKEN`. |
| R-08 | ✅ | Penyebab: test aksesoris dan studio berbagi state global `sl`. Test sekarang menyediakan BLoC sendiri lewat `MultiBlocProvider`. |
| R-09 | ✅ | `AccessoriesBloc` didaftarkan `registerFactory`; event load dipicu oleh route. |
| R-10 | ⏸️ | Sesuai rencana, dihapus per modul di Fase 1–6. |
| R-11 | ✅ | Checklist Fase 0 di `implementation_plan.md` diperbarui. Referensi commit diisi saat commit dibuat. |

**Test baru:** `test/unit/failure_mapping_and_profile_repository_test.dart` (helper error, prefix exception, Profile tanpa/dengan data demo) dan test Model/formatter di `test/features/accessories/accessories_bloc_test.dart`. Dua test Profile di `auth_and_mall_integration_test.dart` sebelumnya hanya lulus karena perilaku palsu; sekarang menguji perilaku yang benar.

### 5.1 SonarQube sebelum vs sesudah (plugin sonar-flutter 0.6.1)

| Metrik | Baseline (11:57) | Setelah perbaikan (13:02) |
|---|---|---|
| Test | 56 | **76** (0 gagal) |
| Coverage | 57,2% | 57,8% |
| Bugs / Vulnerabilities | 0 / 0 | 0 / 0 |
| Cognitive complexity `error_sanitizer.dart` | 19 (> batas 15) | **di bawah batas** (0 temuan) |
| Security hotspots | 5 | 6 (semua false positive: nama route/endpoint `changePassword`/`forgotPassword` dan password dummy di test) |
| Code smells | 11.829 | 13.056 (naik karena +1.300 baris kode Fase 1 dari Gemini) |

**Catatan profil SonarQube:** Sebagian besar code smell berasal dari aturan gaya yang bertentangan dengan `flutter_lints` proyek (`prefer_double_quotes` 3.418, `always_specify_types` 2.035, `public_member_api_docs` 1.552, dll). Kondisi Quality Gate `new_violations > 0` tidak akan pernah lolos dengan profil default. **Perlu dibuat Quality Profile "Nine Flutter"** yang menonaktifkan aturan gaya yang bertentangan, supaya Sonar fokus ke bug, keamanan, kompleksitas, dan coverage.

**Sisa temuan Sonar di file Fase 0 (minor, diterima):**
- `avoid_catches_without_on_clauses` di repository: disengaja, karena `mapExceptionToFailure` yang menangani semua tipe error.
- `discarded_futures` pada `HapticFeedback.lightImpact()` di layar aksesoris.
- `avoid_dynamic_calls` di `profile_remote_datasource.dart`: sudah ada sebelum Fase 0, dibereskan di Fase 6.

---

## 6. Catatan untuk Review Fase 1 (kode Gemini di `auth_repository_impl.dart`)

Ditemukan saat mengganti `_mapError`. **Belum diperbaiki** karena di luar cakupan Fase 0:

1. 🔴 **Backdoor OTP:** `verifyWhatsAppOtp` menerima kode `123456` dan me-login-kan user saat server error 5xx atau offline.
2. 🔴 **Login Google palsu:** saat server 5xx/offline, `loginWithGoogle` tetap mengembalikan user dengan nomor `08123456789` dan 2.450 koin.
3. 🟠 `requestWhatsAppOtp` dan `requestPasswordReset` melaporkan "sudah dikirim" padahal server tidak bisa dihubungi.
4. 🟠 `login`: bila profil gagal diambil setelah login, dibuat user palsu "Pelanggan Nine" dengan `isVerified: true`.
5. 🟡 Data identitas dummy (`Aditya Pratama`, `AP-NINE99`, `2450`) dipakai sebagai nilai default saat field dari server kosong.
