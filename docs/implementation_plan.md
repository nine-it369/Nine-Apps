# Rencana Implementasi — Penyelarasan Mobile Nine Apps dengan Prototype Q4 Planning

> **Acuan Desain (Mobile Only):** `D:\Q4 Planning\index.html` → `design/index.html` (37 layar mobile, *tanpa* `b2b-dashboard.html`)  
> **Target Repositori:** `D:\Nine Apps` (Flutter 3.50+ / Dart 3.10+, Clean Architecture Feature-First)  
> **Design System & Komponen:** `D:\nine ui apps` (`package:nine_ui_app`, sudah terpasang di `pubspec.yaml`)  
> **Aturan Penentu (Hierarki Kebenaran):** `docs/Agents.md` > `docs/style-guide.md` > `D:\nine ui apps` > Prototype HTML

---

## 1. Ringkasan Kondisi Saat Ini (Audit Baseline)

Berdasarkan `docs/gap-analysis-prototype-vs-flutter.md` dan inspeksi langsung terhadap `D:\Nine Apps`, `D:\nine ui apps`, serta `D:\Q4 Planning\design`:

| Metrik | Kondisi Saat Ini | Target |
| :--- | :--- | :--- |
| Layar mobile prototype | **37 layar** (11 sesuai · 9 sebagian · 21 belum ada) | **37 / 37 layar** sesuai & teruji |
| Integrasi `nine_ui_app` | Sudah di `pubspec.yaml`, tapi baru dipakai parsial; `NineThemeData` belum terdaftar di `AppTheme` | **100% terintegrasi** via `ThemeExtension<NineThemeData>` + komponen shared |
| Hardcoded `Color(0x...)` | Ratusan warna hardcode (Home 49, Mall 45, Profile 42, Checkout 33, Accessories 32, Login 27, Cart 23) | **0 hardcoded warna** di luar file token tema |
| Kepatuhan Clean Architecture | 6 layar masih hardcode tanpa BLoC; `accessories_screen.dart` salah folder di `features/garage/` | **100% Feature-First** (BLoC → UseCase → Repository → DataSource) |
| Sanitasi Error (`ErrorSanitizer`) | Baru dipakai di `garage_repository_impl.dart` | **100% repository** memakai `ErrorSanitizer` |
| Aset visual prototype | Belum dimigrasikan ke `D:\Nine Apps\assets\` | Seluruh gambar/ikon/media mobile tersedia & terdaftar di `pubspec.yaml` |

---

## 2. Keputusan Desain & Resolusi Konflik (Disetujui User)

Seluruh **4 poin keputusan** telah dikonfirmasi dan disetujui user sesuai rekomendasi:

| # | Topik | Situasi | Rekomendasi Kami |
| :---: | :--- | :--- | :--- |
| **K1** | **Header Tab Utama** (Aksesoris, Mall, Bengkel, Profil) | Prototype memakai warna status bar/header berbeda per tab (`#121816`, `#0F172A`, `#1C1819`, `#18181B`), sedangkan `nine_ui_app` sudah menyediakan `NinePatternHeader` (`#14171A` carbon / `#12171C` circuit). | Pakai **`NinePatternHeader`** dari `nine_ui_app` (carbon untuk Mall/Profile/IoT, circuit untuk Garage) agar konsisten dengan seluruh ekosistem Nine UI. |
| **K2** | **HUD Overlay di Hero Home** (Dashcam / GPS / LED) | Prototype & `NineGlassHudButton` memakai `BackdropFilter` blur di atas video/peta, sedangkan `Agents.md` & `gap-analysis` §5 melarang *glassmorphism*. | **Zero blur pada seluruh area kerja, kartu, form, & sheet**. Untuk tombol HUD di atas peta/video, pakai permukaan **obsidian padat (`#141518`, alpha 0.92)** tanpa `BackdropFilter` agar 100% patuh `Agents.md` (atau jika HUD media diizinkan blur tipis khusus media, mohon konfirmasi). |
| **K3** | **Opsi Layout Home** | `home.template.html` memiliki `home-option-v1` (Cockpit Telemetry: Hero Dashcam/LED/GPS + Curved Sheet) dan `home-option-v2` (E-Commerce). | Fokus **`V1 Cockpit Telemetry`** sesuai `gap-analysis` & identitas Super-App IoT. |
| **K4** | **Format Video Produk Mall** | Aset video prototype berformat `.webm` (tidak didukung native di iOS). | Konversi ke **`.mp4` (H.264)** saat migrasi aset (atau pakai poster `.webp` + player `.mp4` lintas iOS/Android). |

> [!IMPORTANT]
> **Data & Backend Strategy:** Untuk fitur yang endpoint backend-nya (`nine-garage-api :8080` / `nine-mall-api :8081`) sudah siap (Garage, Mall, Auth, Profile), kita hubungkan melalui `ApiClient` sesuai `code-layering.md`. Untuk fitur IoT baru (`gps`, `dashcam`, `pairing`, `driveclub`, `ewarranty`, `health`, `family`, `invoices`) yang layanan backend/IoT Gateway-nya mungkin belum aktif di lokal, setiap `DataSource` akan memakai kontrak interface `I*DataSource` dengan fallback data realistis berstandar DTO sehingga BLoC → UseCase → Repository tetap 100% Clean Architecture dan siap disambungkan ke API nyata tanpa mengubah UI/Domain.

---

## 3. Strategi Penyatuan Styling dengan `D:\nine ui apps`

Agar styling seluruh aplikasi seragam tanpa menulis ulang komponen:

### 3.1 Unifikasi Theme & Token
1. Daftarkan `NineThemeData` ke `AppTheme.lightTheme` di `lib/core/theme/app_theme.dart` dengan override agar 100% sesuai `docs/style-guide.md`:
   - `canvas`: `#FAFAFB` (*Soft Silk Off-White*, menggantikan `#F8FAF6` dan larangan `#FFFFFF` sebagai latar layar)
   - `obsidian`: `#141518`, `obsidianSurface`: `#1E2024`
   - `primary`: `#8DC63F`, `primaryHover`: `#76A834`, `primaryTint`: `#E6F3D4`
   - `prefersBorderlessTags`: `true` (sesuai `style-guide.md` §5.2 & §6)
   - `cardBackground`: `#FFFFFF` (hanya untuk kartu bento, sheet, dan modal)
2. Sinkronkan `AppColors` dengan token semantik yang kurang (`dockInactiveGrey #6E6E73`, `brandLightGrey #D1D3D4`, semantic blue/emerald/amber/gold bg & text) dan rujuk `context.nineTheme` di seluruh widget baru/refactor.
3. Pertahankan radius konsentris Apple HIG (`NineRadii`: Sheet `32`, Hero `28`, Bento `24`, Card `20`, Squircle `16`, Inner `12`, Pill `9999`) dan buffer bawah `112px` di atas `NineFloatingDock`.

### 3.2 Peta Pemakaian Ulang Komponen `nine_ui_app` per Modul

| Modul / Layar | Komponen `package:nine_ui_app` yang Langsung Dipakai |
| :--- | :--- |
| **Shell & Navigasi** | `NineFloatingDock`, `NinePatternHeader`, `NinePageHeader`, `NineAppHeader`, `NineCurvedSheetContainer`, `NineSectionHeader` |
| **Primitives & Feedback** | `NineCard`, `NineHeroCard`, `NineButton`, `NineBackButton`, `NineBadge`, `NineStatusPill`, `NinePriceTag`, `NineAvatar`, `NineIconBox`, `NineSkeleton`, `NineVoucherCard`, `NineBottomSheet`, `NineInfoDetailSheet`, `NineModal`, `NineToast`, `NineAlert`, `NineEmptyState`, `NineErrorState`, `NineScreenLoading`, `NineCountdownTimer` |
| **Auth** | `NineTextField`, `NinePasswordField`, `NinePhoneField`, `NineOtpInput`, `NineSegmentedControl`, `NineCheckbox`, `NineButton` |
| **Home Cockpit & Search** | `NineCockpitStage`, `NineCurvedSheetContainer`, `NineSearchTrigger`, `NineSearchField`, `NineQuickServiceGrid`, `NineActivityTile`, `NinePromoBannerCard`, `NineProductCard`, `NineCountdownTimer`, `NineSmartRefreshButton` |
| **Garage & E-SPK** | `NinePatternHeader`, `NinePackageBundleCard`, `NineVoucherCard`, `NineFlashSaleSection`, `NineStepper`, `NineSignaturePad`, `NineCountdownTimer`, `NineInfoDetailSheet`, `NineRadioSelectionTile` |
| **Mall & Checkout** | `NinePatternHeader`, `NineFlashSaleSection`, `NineProductCard`, `NineVideoHeroCard`, `NineWarehouseBar`, `NineCartItemCard`, `NineCarousel`, `NineDynamicQrCard`, `NineCountdownTimer`, `NineDropdown`, `NineSwitchTile` |
| **IoT (LED, GPS, Dashcam, Pairing)** | `NinePatternHeader`, `NineCockpitStage`, `NineRadarPulsePin`, `NineQrScannerFrame`, `NineMediaClipTile`, `NineBentoMetricCard`, `NineStatMiniGrid`, `NineColorWheel`, `NineColorSwatchRail`, `NineVerticalDimmer`, `NineLedMatrixBanner`, `NineLightingModeCard`, `NineLabeledSlider`, `HudStatusPill` |
| **Profil & Garasi** | `NinePatternHeader`, `NineProfileWalletCard`, `NineSettingsTile`, `NineSelectionContextCard`, `NineDashedActionTile`, `NineVoucherCard`, `NineHealthProgressTile`, `NineDynamicQrCard` |

---

## 4. Rencana Kerja Bertahap (8 Fase)

Pengerjaan dibagi menjadi **8 fase inkremental**. Setiap fase diakhiri dengan **Quality Gate** (`flutter analyze` = 0 issue, `flutter test` = 100% lulus, audit layering & responsiveness) sebelum berlanjut ke fase berikutnya.

```mermaid
flowchart LR
    F0["Fase 0: Fondasi & Theme"] --> F1["Fase 1: Auth (3 Layar)"]
    F1 --> F2["Fase 2: Home & Search (5 Layar)"]
    F2 --> F3["Fase 3: Garage & E-SPK (4 Layar)"]
    F3 --> F4["Fase 4: Mall E2E (7 Layar)"]
    F4 --> F5["Fase 5: IoT & Pairing (7 Layar)"]
    F5 --> F6["Fase 6: Profil Lengkap (9 Layar)"]
    F6 --> F7["Fase 7: Audit SOP & Release Gate"]
```

---

### Fase 0 — Fondasi, Penyatuan Theme `nine_ui_app`, Aset & Kepatuhan Arsitektur
**Tujuan:** Menyiapkan landasan agar semua fase berikutnya bersih, konsisten, dan patuh `Agents.md`.
- [x] **Theme & Tokens:** Integrasikan `NineThemeData` ke `lib/core/theme/app_theme.dart`; lengkapi token semantik, shadow, dan spacing di `lib/core/theme/`; pastikan `MainNavigationShell` memakai `AppColors.canvas` (`#FAFAFB`), bukan `Colors.white`.
- [x] **Error Handling Global:** Pasang `ErrorSanitizer.sanitize()` di seluruh repository eksisting (`auth_repository_impl.dart`, `mall_repository_impl.dart`, `profile_repository_impl.dart`, `smart_lighting_repository_impl.dart`).
- [x] **Relokasi Fitur Aksesoris:** Pindahkan `accessories_screen.dart` dari `lib/features/garage/` ke `lib/features/accessories/` dan siapkan kerangka `domain/`, `data/`, `presentation/` (`AccessoriesBloc`), perbarui `AppRouter` & `injection.dart`.
- [x] **Migrasi Aset:** Salin aset mobile dari `D:\Q4 Planning\design\assets\` (produk Mall, ikon kategori SVG, foto cabang Garage, gambar Dashcam/GPS, banner DriveClub, media produk) ke `D:\Nine Apps\assets\` dan daftarkan di `pubspec.yaml`.
- [x] **Dokumentasi:** Perbaiki relative links di `docs/Agents.md` §2 agar mengarah ke `./style-guide.md` dsb.
- [x] **Perbaikan hasil review** (`docs/review-fase-0.md` R-01 s/d R-11): helper `mapExceptionToFailure`, data demo Profile hanya di flavor `dev`, Model/DTO aksesoris, plugin `sonar-flutter` 0.6.1.
- **Verifikasi (10 Des 2026):** `flutter analyze` → No issues found · `flutter test` → 76/76 lulus · SonarQube (Dart) → 0 bug, 0 vulnerability · coverage 57,8% (target ≥80% dikejar per modul di Fase 1–7).
- **Status:** ✅ Selesai — Quality Gate Fase 0 lolos untuk analyze, test, bug & vulnerability.

---

### Fase 1 — Modul Auth Lengkap (4 Layar: Login, Register + OTP, Lupa Password, Buat Password Baru)
**Cakupan Layar Prototype:** `auth-whatsapp` (diselaraskan dengan kontrak backend), `auth-register` (2 langkah + OTP WhatsApp), `auth-forgot-password` + konfirmasi password baru (`/auth/password/reset-confirm`). (`auth-edit-password` sudah ada & diaudit ulang di Fase 6).
- [x] **Domain & Data:** Implementasi `LoginUseCase`, `RegisterUseCase`, `ResendRegistrationOtpUseCase`, `VerifyRegistrationUseCase`, `RequestPasswordResetUseCase`, `ConfirmPasswordResetUseCase`, `GetCurrentUserUseCase`, `LogoutUseCase` di `features/auth/domain/` & `data/` memakai `mapExceptionToFailure` & `ErrorSanitizer` sesuai kontrak Go backend (`POST /auth/login`, `/auth/register`, `/auth/otp/send`, `/auth/register/verify`, `/auth/password/reset-request`, `/auth/password/reset-confirm`, `GET /customers/me`).
- [x] **BLoC & Penyimpanan Aman:** `AuthBloc` mendukung login nomor+password, pendaftaran 2 langkah + OTP WhatsApp dengan cooldown resend 60 detik (`NineCountdownTimer`), permintaan & konfirmasi reset password, serta `flutter_secure_storage` untuk opsi *"Ingat perangkat ini"*.
- [x] **UI (`nine_ui_app`):**
  - Refactor `LoginScreen`: nomor WhatsApp + password, checkbox *"Ingat perangkat ini"*, link *"Lupa Password?"* & *"Daftar Sekarang"*, tombol demo & stub Google palsu dihapus, 0 warna hardcode.
  - Buat `RegisterScreen`: langkah 1 (nama, `+62` `NinePhoneField`, email, `NinePasswordField` + strength bar, persetujuan privasi) & langkah 2 (verifikasi 6 digit `NineOtpInput` + `NineCountdownTimer` 60 dtk + tautan *"Ubah Data Pendaftaran"*).
  - Buat `ForgotPasswordScreen` & `ResetPasswordConfirmScreen`: permintaan reset via WhatsApp dilanjutkan dengan layar buat password baru (`POST /auth/password/reset-confirm`).
  - Perbaiki overflow 1px `NineCountdownTimer` langsung di library `D:\nine ui apps`.
- [x] **Router & Tests:** Daftarkan `/register`, `/forgot-password`, `/reset-password-confirm` di `RouteNames` & `AppRouter`; unit, repository, BLoC, widget, dan uji responsivitas `360×640`, `390×844`, `768×1024`.

- **Status (10 Des 2026):** ✅ Selesai setelah review, perbaikan, dan tindak lanjut (`docs/review-fase-1.md`). `flutter analyze` = 0 issue (`D:\Nine Apps` & `D:\nine ui apps`), **118/118 test lulus**, coverage modul auth **87,43%**, modul accessories **85,5%**, dan coverage keseluruhan **81,49%** (`≥ 80%`). *Catatan tunda (prasyarat backend/env):* Google Sign-In mobile (`google_sign_in` + verifikasi ID token backend) dan E2E live ke `nine_try_db` + WhatsApp OTP dev.

---

### Fase 2 — Modul Home Cockpit, Pencarian Global & DriveClub (5 Layar)
**Cakupan Layar Prototype:** `home-dashcam`, `home-led`, `home-gps`, `home-empty`, `home-search`, `driveclub-leaderboard`.
- [x] **Arsitektur `features/home/`:** Buat `domain/` (entity kendaraan aktif, device hero, hasil pencarian global, leaderboard season & ranking), `data/` (DTO Model + `HomeDemoDataSource` + `HomeRepositoryImpl` dengan `mapExceptionToFailure`), dan `presentation/blocs/` (`HomeBloc`, `GlobalSearchBloc` $O(n)$, `DriveClubBloc`).
- [x] **Refactor `HomeScreen` (V1 Cockpit Dual-Material):**
  - Ganti header gradient lama dengan `NineCockpitStage` + `NineCurvedSheetContainer` (`#FAFAFB`), hapus seluruh 49 hardcoded colors (`0` `Color(0x...)`, `0` `BackdropFilter`).
  - Header & Switcher: pemilih kendaraan aktif (`NineBottomSheet`), odometer kendaraan, badge poin (`2.450 Poin`), pemilih hero perangkat (**GPS Tracker / Dashcam 4K / Smart Lamp** + aksi *"Hubungkan Aksesoris Baru"*).
  - **Hero Dashcam:** preview live stream (`assets/images/dashcam_car_stream.jpg`), progress MicroSD, tombol Ganti Kamera, Galeri Klip, Streaming.
  - **Hero GPS:** peta lokasi (`assets/images/gps_map_view.jpg`), `NineRadarPulsePin`, alamat terakhir & kecepatan, tombol Share + Refresh (*"Diperbarui x dtk lalu"*) + Pusatkan Peta.
  - **Hero Smart LED:** integrasi `HomeHeroLedCard` yang sudah ada.
  - **Home Empty (`home-empty`):** state ketika kendaraan belum memiliki aksesoris IoT terpasang (otomatis pada `Honda PCX 160` atau lewat aksi hubungkan aksesoris) + CTA pairing & belanja Mall.
  - Konten sheet: `NineSearchTrigger` (→ `/search`), `NineQuickServiceGrid`, `AKTIFITAS` (`NineActivityTile` + kartu **E-Warranty 24 bulan**), `HomeLeaderboardTeaserCard` (→ `/driveclub`), `NinePromoBannerCard`, `NineProductCard` (Produk Terbaik).
- [x] **Buat `HomeSearchScreen` (`/search`):** cakupan filter **Semua / Produk Mall / Bengkel / Perangkat IoT**, pencarian populer, jelajah cepat, hasil live $O(n)$ dengan navigasi langsung & `NineEmptyState`.
- [x] **Buat `DriveClubLeaderboardScreen` (`/driveclub`):** countdown musim (`NineCountdownTimer`), banner trofi & detail hadiah Top 1–3 & Top 4–10, podium 3 teratas, tab Mobil/Motor (`NineSegmentedControl`), posisi user saat ini, dan sheet Share.
- [x] **Tests & Library Fix:** Unit, DTO, Repository, BLoC, widget & responsivitas (`360×640`, `390×844`, `768×1024`) di `test/features/home/home_module_test.dart`; perbaikan root-cause overflow `NineStatusPill` di `D:\nine ui apps\lib\src\primitives\status_pill.dart`.
- **Status (10 Des 2026):** ✅ Selesai — `flutter analyze` = 0 issue (`D:\Nine Apps` & `D:\nine ui apps`), seluruh test suite lulus 100%, coverage modul `home` **87,78%** (`1.386 / 1.579`), coverage keseluruhan **82,43%** (`7.977 / 9.677`), `0` hardcoded color & `0` `BackdropFilter`.

- **Review & Perbaikan (10 Des 2026, 16:12):** ✅ `docs/review-fase-2.md` F2-01..F2-10 (F2-08 ditunda). Demo Home hanya flavor `dev` (staging/prod: *Segera Hadir*), tanpa user/produk palsu, `SearchDestination` di domain, font UI dibundel. `flutter analyze` 0 issue · **140/140** test · coverage **82,6%** (home 88,6%) · Sonar 0 bug/vuln/hotspot, 0 isu kode baru · Nine Gate **OK**.

---

### Fase 3 — Modul Nine Garage & Booking E-SPK Lengkap (4 Layar + Modal)
**Cakupan Layar Prototype:** `garage-landing` (lengkapi + BLoC), `garage-stepper` (lengkapi langkah 5), `garage-spk` (baru), modal detail booking (baru).
- [x] **Arsitektur BLoC & Kontrak Backend:** Tambah `getCustomerBookings()` (`GET /customers/me/bookings`) pada `IGarageRemoteDataSource`, `IGarageRepository`, dan `GetCustomerBookingsUseCase`; buat `GarageLandingBloc` & `SpkListBloc` (`registerFactory`, filtering $O(n)$) dan hapus data hardcode & `sl<` di `GarageLandingScreen`.
- [x] **Refactor `GarageLandingScreen`:** Terapkan `NinePatternHeader` (`NinePatternKind.circuitTrace`) + kanvas `#FAFAFB`, 0 warna hardcode, 0 `fontSize:` literal, menampilkan **Booking Kamu** (membuka `BookingDetailModal`), **Pilihan Paket Bengkel** (`NinePackageBundleCard`), **Voucher Servis** (+ salin kode), **Cabang Bengkel Resmi** (`NineCard` interaktif), dan **Suku Cadang Bengkel** (`NineProductCard` + filter kategori $O(n)$).
- [x] **Lengkapi `BookingStepperScreen` Langkah 5 (Review & E-SPK):** Integrasikan **`NineSignaturePad`** (`NineSignatureController`: gambar, hapus, undo, kunci tanda tangan digital E-SPK) dan **`NineCountdownTimer`** di `ReviewSectionWidget`, sekaligus memperbaiki overflow & tombol `ElevatedButton` tanpa batas lebar.
- [x] **Buat `SpkListScreen` (`/garage/spk`) & `BookingDetailModal`:** Daftar SPK dengan filter **Semua / Menunggu / Dikonfirmasi / Selesai**, akses lacak tiket SPK, dan `BookingDetailModal` berbasis `NineInfoDetailSheet` (kode tiket tabular, status pill borderless, cabang, jadwal, kendaraan & plat, rincian biaya, salin tiket, dan ubah jadwal).
- [x] **Tipografi & F2-08:** UI memakai Plus Jakarta Sans bundel `nine_ui_app` + `tnum`; `AppTextStyles.mono`/`monoLarge` memakai **JetBrains Mono** yang dibundel di `assets/fonts/` (sesuai `style-guide.md` §Tipografi); `0` `fontSize:` literal & `0` `Colors.white/black` di `lib/features/home` dan `lib/features/garage`.
- [ ] **Ditunda — Flash Sale bengkel** (`NineFlashSaleSection`, *"Sisa Slot Terbatas"*): menunggu endpoint flash sale/kuota slot promo di backend Garage. Target Fase 4 (bersama Flash Sale Mall).
- [ ] **Ditunda — Info teknisi standby per slot** di Langkah Jadwal: `GET /availability` belum mengirim jumlah teknisi per slot. Target: setelah kontrak backend diperluas.
- [ ] **Ditunda — Tanda tangan E-SPK** (`NineSignaturePad`): disembunyikan sampai backend punya endpoint penyimpanan tanda tangan pelanggan (`docs/review-fase-3.md` F3-04).
- [x] **Tests:** Tambah `test/features/garage/garage_fase3_module_test.dart` (DataSource, Repository, `GarageLandingBloc`, `SpkListBloc`, `BookingDetailModal`, `NineSignaturePad`, serta responsivitas `360×640`, `390×844`, `768×1024`).
- **Status (10 Des 2026):** ✅ Selesai — `flutter analyze` = 0 issue (`D:\Nine Apps` & `D:\nine ui apps`), seluruh **150/150 test lulus**, coverage keseluruhan **83,22%** (`8.538 / 10.259`), modul `home` **88,58%**, modul `garage` **79,66%** (`lcov.info` & `tests.output` diperbarui).

- **Review & Perbaikan (10 Des 2026):** `docs/review-fase-3.md` F3-01..F3-14. `BookingStatus` di domain, detail booking via `GET /customers/me/bookings/:ticket`, paginasi `page`/`meta`, kategori dari `GET /categories`, 6 request landing paralel, dependency `nine_ui_app` dipin ke git `b405b4f`.

---

### Fase 4 — Modul Nine Mall End-to-End (7 Layar)
**Cakupan Layar Prototype:** `mall-landing` (lengkapi), `mall-category` (baru), `mall-pdp` (baru), `mall-cart` (lengkapi), `mall-checkout` (lengkapi), `mall-payment-sse` (baru), `mall-orders` (lengkapi).
- [x] **Domain & Data:** Lengkapi entity & usecase Mall untuk gudang (`WarehouseEntity` & stok per gudang), kategori + sorting, detail produk + varian + ulasan, checkout (opsi ambil/pasang di bengkel + kurir JNE YES Next Day + packing kayu), pembayaran QRIS/SSE stream, serta filter & aksi daftar pesanan.
- [x] **Lengkapi `MallLandingScreen`:** `NinePatternHeader` (carbon), hapus 45 warna hardcode, tambah **Flash Sale** (`NineFlashSaleSection`), **Produk Terbaru & Terlaris**, **Galeri Video Produk** (`NineVideoHeroCard`), **Pemilih Gudang** (`NineWarehouseBar`) + info stok per gudang di kartu produk, banner **"Instalasi & Servis — Nine Garage Mitra"**, navigasi ke Kategori & PDP.
- [x] **Buat `MallCategoryScreen` (`/mall/category/:id`):** daftar produk per kategori dengan pengurutan **Stok Tersedia / Termurah / Tertinggi**.
- [x] **Buat `MallProductDetailScreen` (`/mall/product/:id`):** galeri foto + viewer fullscreen (`NineCarousel`), pemilih varian, indikator stok per gudang, deskripsi & spesifikasi, ulasan pelanggan, tombol share, serta sticky CTA **"+ Keranjang"** dan **"Booking Pasang"** (langsung oper ke Booking Garage).
- [x] **Lengkapi `MallCartScreen`:** dropdown pilih gudang (`NineWarehouseBar`), Pilih Semua / Hapus item terpilih, toggle **"Gunakan N-Coins"** (`NineSwitchTile`), gunakan `NineCartItemCard` & hapus 23 warna hardcode.
- [x] **Lengkapi `MallCheckoutScreen`:** tambah opsi **"Ambil / Pasang di Cabang Bengkel (GRATIS)"**, samakan kurir (JNE YES Next Day + opsi packing kayu), tombol bayar mengarah ke **`MallPaymentSseScreen`** (bukan langsung sukses), hapus 33 warna hardcode.
- [x] **Buat `MallPaymentSseScreen` (`/mall/payment/:orderId`):** `NineDynamicQrCard` (QRIS), `NineCountdownTimer` batas bayar, nominal tabular mono, listener konfirmasi pembayaran real-time (SSE / fallback simulasi), redirect sukses.
- [x] **Lengkapi `OrderHistoryScreen`:** filter status (**Dalam Pengiriman / Menunggu Bayar / Selesai / Dibatalkan**), timer sisa waktu bayar + tombol **Bayar Sekarang**, **Lacak Resi** per pesanan, tombol **E-Warranty** (pesanan selesai), dan **Beli Ulang** (pesanan batal).
- [x] **Tests:** Unit test `MallBloc` (filter, sort, kalkulasi subtotal/diskon/N-Coins/ongkir, payment state) + integration test alur Mall → Cart → Checkout → QRIS.

- [ ] **Ditunda (menunggu backend):** packing kayu, *Ambil / Pasang di Cabang Bengkel* dari Mall, dan pemasangan per item keranjang. Opsi hanya tampil bila `POST /orders/preview` menyediakannya.
- **Status (11 Des 2026):** ✅ Selesai setelah review & perbaikan (`docs/review-fase-4.md`). Checkout sepenuhnya dari backend (`/orders/preview`, `/payment-methods`, `/orders`, `/payments/create`, `/payments/:orderNumber`, SSE `/payments/:orderNumber/stream`), tanpa QR/sesi/harga rekaan. `flutter analyze` 0 issue · **183/183** test · coverage **84,2%** (mall 86,1%) · Sonar 0 bug/vuln/hotspot, 0 isu kode baru · Nine Gate **OK**. *Sisa:* E2E Midtrans sandbox + audit `orders`/`payments`.

---

### Fase 5 — Modul Aksesoris & IoT Lengkap (`accessories`, `gps`, `dashcam`, `pairing`)
**Cakupan Layar Prototype:** `iot-hub` (refactor + BLoC), `iot-gps-detail`, `iot-geofence`, `iot-gps-playback`, `iot-dashcam-detail`, `pairing-stepper`, dan seluruh **Modal IoT**. (`iot-led-detail` & `iot-led-override` sudah ada — audit token warna).
- [x] **Lengkapi `features/accessories/` (`iot-hub`):**
  - Pindahkan seluruh state & daftar perangkat ke `AccessoriesBloc` (+ `RegisterPairedAccessoryEvent`), pakai `NinePatternHeader`, hapus warna & `fontSize:` hardcode, batasi `AccessoriesDemoDataSource` hanya untuk flavor `dev` (`AccessoriesUnavailableDataSource` di `staging`/`prod`), hubungkan kartu GPS → Detail GPS (`/iot/gps`), kartu Dashcam → Detail Dashcam (`/iot/dashcam`), kartu LED → Smart Lamp Studio, dan tombol `+` → `PairingStepperScreen` (`/iot/pairing`).
- [x] **Fitur Baru `features/gps/` (Domain → Data → Presentation):**
  - `GpsDetailScreen` (`/iot/gps`): tampilan peta + polygon geofence + `NineRadarPulsePin`, kecepatan real-time (`JetBrains Mono`), status area geofence aktif, `NineBentoMetricCard` telemetri, riwayat trip, aksi cepat (Geofence, Playback, Bagikan Lokasi, Kuota, Mode Baterai).
  - `GeofenceScreen` (`/iot/gps/geofence`): kanvas peta interaktif gambar titik area + undo/clear/preset, template cepat (**Sekolah / Gedung / Mall / Residensial**), daftar area tersimpan, aturan notifikasi masuk/keluar, simpan.
  - `GpsPlaybackScreen` (`/iot/gps/playback`): pemilih hari, slider timeline, kontrol putar/jeda/ulang & kecepatan (`1x/2x/4x`), `NineStatMiniGrid` jarak, durasi, & kecepatan maks.
- [x] **Fitur Baru `features/dashcam/` (Domain → Data → Presentation):**
  - `DashcamDetailScreen` (`/iot/dashcam`): preview live stream dengan switch kamera Depan/Belakang, snapshot capture, fullscreen viewer, `NineHealthProgressTile` penyimpanan MicroSD & baterai aki, galeri klip (`NineMediaClipTile`) dengan filter **Screenshot / Darurat / Parkir / Perjalanan**.
- [x] **Pairing Perangkat (`PairingStepperScreen` — `/iot/pairing`):**
  - Stepper pairing menggunakan `NineQrScannerFrame`, tombol senter, ambil dari galeri QR, input manual IMEI dengan validasi, pilih kendaraan target, modal perangkat terdeteksi, simpan kembali ke `AccessoriesBloc`.
- [x] **Modal IoT Terpadu (`NineBottomSheet`):**
  - Modal kuota SIM GPS & Dashcam, mode baterai & daya, privasi & mode parkir Dashcam, pemutar klip + fullscreen, berbagi lokasi GPS (pilih durasi, `NineDynamicQrCard`, salin tautan, cabut akses), dan daftar area/aturan geofence.
- [x] **Audit Smart Lighting:** `smart_lamp_studio_screen.dart` & `sensor_override_screen.dart` sudah bebas dari `#0D0E11`, `Color.fromRGBO`, `Colors.white/black`, dan literal `fontSize:`.
- [x] **Tests:** Tambah `test/features/iot/iot_fase5_module_test.dart` (unit & BLoC `AccessoriesBloc`, `GpsBloc`, `DashcamBloc`, `PairingBloc`, verifikasi `*UnavailableDataSource` non-dev termasuk pairing, seluruh modal IoT & persistensi state modal, serta responsivitas `360×640`, `390×844`, `768×1024`).
- [ ] **Ditunda (menunggu IoT Gateway backend):** integrasi live GPS MQTT/HTTP, live RTSP/Cloud Dashcam, dan penyimpanan geofence/pairing ke backend IoT. Sumber demo hanya aktif di flavor `dev`; di `staging`/`prod` memakai `*UnavailableDataSource` (`FeatureUnavailableException`).
- **Status (11 Des 2026):** ✅ Selesai & terverifikasi SonarQube (`projectVersion=fase-5`) — `flutter analyze` `No issues found!`, **220/220** test lulus (`0` gagal), coverage keseluruhan **84,0%** (`new_coverage` **82,6%**; `accessories` **84,09%**, `gps` **84,91%**, `dashcam` **83,83%**, `smart_lighting` **86,28%**), SonarQube **Nine Gate = OK** (**0** bug, **0** vulnerability, **0** security hotspot terbuka, **0** code smell baru, duplikasi **0,0%**), serta 0 `Color(0x...)` / `Color.fromRGBO` / `Colors.*` / `BackdropFilter` / `fontSize:` / `sl<` di seluruh modul IoT Fase 5.

---

### Fase 6 — Modul Profil & Garasi Lengkap (9 Layar)
**Cakupan Layar Prototype:** `profile-garage` (audit token), `profile-edit`, `profile-vouchers` (ke BLoC), `profile-loyalty` (ke BLoC), `profile-addresses`, `profile-family` (baru), `profile-ewarranty` (baru), `profile-health` (baru), `profile-invoices` (baru).
- [ ] **Domain & Data (`features/profile/`):** Tambah entity, repository method, & usecase untuk **Keluarga** (anggota, undang link, hapus/ubah akses), **E-Warranty** (paspor garansi, unit terdaftar, unduh PDF), **Kesehatan Kendaraan** (aki, suhu driver BiLED, umur LED), dan **Invoice** (riwayat invoice Booking & Mall).
- [ ] **Refactor Layar Eksisting:**
  - Sambungkan `VouchersScreen` & `LoyaltyPointsScreen` ke `ProfileBloc` (hapus hardcode, gunakan `NineVoucherCard` & `NineProfileWalletCard`).
  - Audit `ProfileScreen` (hapus 42 warna hardcode, pakai `NinePatternHeader` + `NineSettingsTile`), `EditProfileScreen`, `SavedAddressesScreen`, `ChangePasswordScreen`.
- [ ] **Buat 4 Layar Baru:**
  - `FamilyScreen` (`/profile/family`): daftar anggota (role `OWNER`, nomor telepon), modal undang anggota via link, modal opsi per anggota.
  - `EWarrantyScreen` (`/profile/ewarranty`): kartu paspor garansi (`JetBrains Mono`), masa berlaku, daftar unit terdaftar, aksi unduh/bagikan PDF.
  - `VehicleHealthScreen` (`/profile/health`): indikator `NineHealthProgressTile` untuk **Aki**, **Suhu Driver BiLED**, **Umur LED**, serta CTA **"Jadwalkan Safety Check"** (langsung menuju Booking Garage).
  - `InvoicesScreen` (`/profile/invoices`): daftar invoice terpadu (tab/filter Booking Bengkel & Nine Mall) + detail/unduh invoice.
- [ ] **Tests:** Unit test `ProfileBloc` (vouchers, loyalty, family, e-warranty, health, invoices) + widget test.

---

### Fase 7 — Hardening, Pengujian SOP 11-Kriteria (`Agents.md` §3) & Release Gate
**Tujuan:** Memenuhi seluruh kriteria gerbang rilis sebelum merge ke `staging`.
- [ ] **3.1 Unit Test:** Pastikan 100% lulus untuk kalkulasi harga, `CurrencyFormatter`, validator WhatsApp & plat nomor Indonesia, BLE encoder, dan seluruh BLoC/UseCase/DTO.
- [ ] **3.2 & 3.4 & 3.6 Backend / E2E / SQL Audit:** Jalankan endpoint test, E2E booking menembus `nine_try_db`, dan query audit PostgreSQL (saat container Docker lokal dijalankan).
- [ ] **3.3 Integration Test:** Pastikan integrasi penuh lintas modul (Auth, Home, Garage, Mall, Smart Lighting, Accessories/GPS/Dashcam, Profile).
- [ ] **3.5 Responsiveness & Visual Audit:** Jalankan widget/golden/layout test pada ukuran layar `360×640`, `390×844`, `768×1024`, dan verifikasi 0 overflow exception & 0 CLS.
- [ ] **3.7 DTO & 3.8 Error Audit:** Audit seluruh DTO (pruning field tak terpakai) dan verifikasi 0 pesan teknis mentah bocor ke UI.
- [ ] **3.9 SonarQube & Coverage:** Jalankan `flutter test --coverage` (target ≥ 80%), `flutter analyze` (`No issues found!`), dan `sonar-scanner` (0 Vulnerabilities, 0 unresolved Security Hotspots).
- [ ] **3.10 Performa & 3.11 Issue Log:** Audit kompleksitas pencarian/filtering ($O(n)$ / $O(n \log n)$) dan catat seluruh temuan/perbaikan di dokumentasi log testing.

---

## 5. Rangkuman Perubahan Struktural Utama

```text
lib/
├── core/
│   ├── theme/              # Integrasi NineThemeData + token semantik lengkap
│   ├── router/             # Tambah ~18 route baru untuk 21 layar mobile
│   └── di/injection.dart   # Registrasi BLoC, UseCase, Repository, DataSource baru
└── features/
    ├── auth/               # + Register, ForgotPassword, OTP & Google flow
    ├── home/               # + domain/, data/, HomeBloc, Search, DriveClub, Empty & Multi-Hero
    ├── garage/             # + GarageLandingBloc, SpkListScreen, Signature E-SPK, Detail Modal
    ├── mall/               # + Category, PDP, Payment QRIS/SSE, Warehouse, Orders lengkap
    ├── accessories/        # Dipindah dari garage/ + domain/, data/, AccessoriesBloc, Pairing
    ├── gps/                # [BARU] Detail GPS, Geofence, Route Playback, Share Location
    ├── dashcam/            # [BARU] Detail Dashcam, Live Stream Switch, Galeri Klip & Modals
    ├── smart_lighting/     # Audit token warna & ErrorSanitizer
    └── profile/            # + Family, E-Warranty, Vehicle Health, Invoices + BLoC Vouchers/Loyalty
```

---

## 6. Pertanyaan Sebelum Eksekusi

Silakan tinjau rencana di atas dan konfirmasi:
1. **Keputusan K1–K4** di Bagian 2 (Header `NinePatternHeader`, HUD solid tanpa blur, Home `V1 Cockpit`, dan video `.mp4`).
2. **Scope Eksekusi Awal:** Apakah kita langsung mulai dari **Fase 0 → Fase 1** secara bertahap (tiap fase diverifikasi & dilaporkan), atau ada fase tertentu yang ingin diprioritaskan lebih dulu?
