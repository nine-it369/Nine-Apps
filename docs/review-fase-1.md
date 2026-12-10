# Review Manual Fase 1 — Modul Auth (Login, Register, Lupa Password)

> **Tanggal review:** 10 Desember 2026
> **Reviewer:** Claude (review manual + SonarQube profil "Nine Flutter")
> **Kode yang direview:** hasil kerja Gemini di `lib/features/auth/**`, `lib/core/utils/input_validators.dart`, `lib/core/router/*`, `lib/core/constants/api_endpoints.dart`, `test/features/auth/auth_module_test.dart`
> **Acuan:** `docs/implementation_plan.md` Fase 1 · `docs/Agents.md` · `docs/code-layering.md` · `docs/style-guide.md`

---

## 0. Ringkasan

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | ✅ No issues found |
| `flutter test` | ✅ 76/76 lulus (termasuk 360×640, 390×844, 768×1024 untuk 3 layar auth) |
| SonarQube | ✅ 0 bug, 0 vulnerability · 3 fungsi melebihi batas cognitive complexity |
| Coverage modul auth | ❌ Rendah: remote data source 2,6%, repository 46,4%, Google picker 1,8% |
| Backend | ❌ 4 endpoint baru belum ada di backend (404) |
| Status awal | ❌ Belum lolos. Ada 2 temuan keamanan Blocker. |
| **Status setelah perbaikan** | ✅ **Lolos untuk modul auth** (lihat Bagian 4). |

---

## 1. Checklist Fase 1 vs Hasil

| Item rencana | Status | Catatan |
|---|---|---|
| UseCase OTP, Google, Forgot Password | ✅ | `RequestWhatsAppOtpUseCase`, `VerifyWhatsAppOtpUseCase`, `LoginWithGoogleUseCase`, `RequestPasswordResetUseCase` |
| `ErrorSanitizer` di repository | 🟡 | Sudah lewat `mapExceptionToFailure`, tapi banyak jalur yang mengembalikan sukses palsu (F1-01, F1-03) |
| `AuthBloc` mode Password vs OTP | ✅ | |
| Countdown kirim ulang OTP | ❌ | Tidak ada (F1-07) |
| Login: tab Password/OTP, Google, "Ingat perangkat", link Lupa Password & Daftar | 🟡 | UI ada, tapi "Ingat perangkat" tidak berefek (F1-06) dan Google tidak benar-benar memverifikasi akun (F1-02) |
| Tombol demo dihapus / dijaga `kDebugMode` | ✅ | Tombol demo dan password `password123` sudah hilang dari layar login |
| 0 warna hardcode di layar auth | ✅ | Login, Register, Forgot Password, Google picker: 0 `Color(0x...)` |
| `RegisterScreen` & `ForgotPasswordScreen` | ✅ | Memakai komponen `nine_ui_app` |
| Route `/register`, `/forgot-password` | ✅ | |
| Validator WhatsApp 9–15 digit, email, password, OTP | ✅ | Sesuai Agents.md §3.1 |

**Yang sudah baik:** layering UI bersih (layar tidak memakai `sl` maupun lapisan data), token desain dipakai konsisten, komponen `nine_ui_app` dipakai luas, layar lolos uji responsif di 3 ukuran.

---

## 2. Temuan (format Agents.md §3.11)

Tingkat: 🔴 Blocker · 🟠 Major · 🟡 Minor

### F1-01 🔴 Pintu belakang OTP `123456`
- **Gejala:** `verifyWhatsAppOtp` (`auth_repository_impl.dart` ±L150–190) me-login-kan user "Aditya Pratama" (2.450 koin) bila kode OTP = `123456` dan server mengembalikan 5xx atau tidak terjangkau.
- **Akar penyebab:** Logika demo/offline ditulis langsung di repository produksi.
- **Dampak:** Siapa pun bisa masuk tanpa OTP yang sah ketika server bermasalah. Saat ini jalur ini kebetulan tidak terpicu oleh error HTTP biasa (lihat F1-04), tapi akan langsung aktif begitu penanganan exception diperbaiki.
- **Solusi:** Hapus seluruh cabang `123456`. Semua error → `Failure` lewat `mapExceptionToFailure`. Kalau butuh mode demo, gunakan data source demo yang hanya dipasang di flavor `dev` (pola yang sama dengan Profile di Fase 0).

### F1-02 🔴 Login Google tanpa verifikasi identitas
- **Gejala:**
  1. Tidak ada Google Sign-In sungguhan. Pemilih akun berisi 2 akun dummy yang ditulis di kode (`google_account_picker_sheet.dart`: `aditya.pratama@gmail.com`, `aditya@nine.id`).
  2. Klien hanya mengirim `email` + `name` ke `/auth/google`, tanpa ID token Google.
  3. Bila server 5xx/offline, repository tetap mengembalikan user dengan nomor `08123456789` dan 2.450 koin.
- **Dampak:** Server tidak bisa membuktikan bahwa pengirim benar pemilik email itu. Siapa pun bisa masuk ke akun orang lain hanya dengan mengetahui emailnya.
- **Solusi:** Pakai paket `google_sign_in`, kirim **ID token** ke backend, dan backend memverifikasi token ke Google sebelum menerbitkan sesi. Hapus akun dummy dan fallback sukses offline. Selama backend belum siap, sembunyikan tombol Google (feature flag), jangan dipalsukan.

### F1-03 🟠 Permintaan OTP dan reset password pura-pura terkirim
- **Gejala:** `requestWhatsAppOtp` dan `requestPasswordReset` mengembalikan "Kode OTP telah dikirim…" / "Instruksi reset password telah dikirim…" ketika server 5xx atau tidak terjangkau.
- **Dampak:** Pengguna menunggu pesan yang tidak pernah datang.
- **Solusi:** Kembalikan `Failure` dengan pesan ramah, misalnya "Kode OTP belum terkirim. Silakan coba lagi."

### F1-04 🟠 Klausa `on ServerException` / `on NetworkException` tidak pernah cocok dengan error API
- **Gejala:** `ErrorInterceptor` selalu melempar `DioException` yang membungkus `ServerException`/`NetworkException`. Klausa `on ServerException catch (e)` di repository auth hanya menangkap exception yang dilempar langsung oleh data source (misalnya respons 2xx tanpa data).
- **Dampak:**
  - Cek "4xx → gagal" tidak pernah berjalan untuk error HTTP.
  - Logika fallback di F1-01/F1-03 tampak aktif di test (data source palsu melempar `ServerException` langsung), tapi berperilaku lain di aplikasi nyata. Test jadi tidak mewakili perilaku produksi.
- **Solusi:** Hapus semua klausa `on ServerException`/`on NetworkException` di repository. Cukup `catch (e)` → `mapExceptionToFailure(e)`, yang sudah membuka bungkus `DioException`.

### F1-05 🟠 Identitas dummy dipakai sebagai nilai default
- **Gejala:**
  - `verifyWhatsAppOtp` dan `loginWithGoogle` mengisi `name: 'Aditya Pratama'`, `referralCode: 'AP-NINE99'`, `nineKoinBalance: 2450`, `phone: '08123456789'` bila field dari server kosong.
  - `login` membuat user palsu "Pelanggan Nine" dengan `isVerified: true` bila profil gagal diambil.
  - `AuthLocalDataSourceImpl` langsung berisi user "Aditya Pratama" sejak dibuat, sehingga aplikasi selalu tampak sudah login. Ini sudah ada sebelum Fase 1, tapi masih dalam cakupan modul auth.
- **Dampak:** User asli bisa melihat nama, saldo koin, atau kode referral milik orang lain.
- **Solusi:** Parse respons lewat `UserModel.fromJson`. Field wajib yang kosong dianggap error. Hapus user bawaan di local data source.

### F1-06 🟠 "Ingat perangkat ini" tidak berefek, dan token hanya di memori
- **Gejala:** `setRememberDevice` menyimpan flag, tapi `getRememberDevice` tidak pernah dipanggil di mana pun. Token dan user disimpan di variabel memori, jadi hilang setiap aplikasi ditutup.
- **Solusi:** Simpan token di `flutter_secure_storage` hanya bila "Ingat perangkat" aktif. Saat startup, `CheckAuthSessionEvent` membaca token dari storage.

### F1-07 🟠 Kirim ulang OTP tanpa jeda
- **Gejala:** Tombol "Kirim Ulang Kode OTP" bisa ditekan berulang tanpa countdown. Rencana Fase 1 meminta countdown (`NineCountdownTimer`).
- **Dampak:** Biaya pesan WhatsApp bisa membengkak, dan nomor pengguna bisa di-spam.
- **Solusi:** Countdown 60 detik di `AuthState` (misalnya `otpResendAvailableAt`). Tombol nonaktif selama countdown berjalan.

### F1-08 🟡 Endpoint backend belum ada
- **Gejala:** Hasil probe ke `localhost:8080/api/v1`:

  | Endpoint | Status |
  |---|---|
  | `POST /auth/login`, `POST /auth/register` | 400 (ada) |
  | `POST /auth/otp/request`, `POST /auth/otp/verify` | **404** |
  | `POST /auth/google` | **404** |
  | `POST /auth/forgot-password` | **404** |
  | `/customers/me` | **404** |

- **Dampak:** Endpoint test (Agents.md §3.2) dan E2E (§3.4) untuk Fase 1 belum bisa dijalankan. `getCurrentUser` setelah login selalu gagal, sehingga selalu jatuh ke user palsu (F1-05).
- **Solusi:** Koordinasi kontrak API dengan tim backend. Sampai endpoint tersedia, fitur terkait disembunyikan lewat feature flag.

### F1-09 🟡 Cognitive complexity melebihi batas (SonarQube)
- `register_screen.dart:109` (23), `forgot_password_screen.dart:77` (17), `login_screen.dart:147` (16). Batasnya 15.
- **Solusi:** Pecah `build()` menjadi widget kecil per bagian (header, form, footer).

### F1-10 🟡 Test hanya menguji jalur sukses
- Coverage: `auth_remote_datasource.dart` 2,6%, `auth_repository_impl.dart` 46,4%, `google_account_picker_sheet.dart` 1,8%.
- Data source palsu di test menerima `123456`, sehingga test ikut mengunci perilaku F1-01.
- **Solusi:** Tambah test jalur gagal (401, 404, 5xx, offline lewat `DioException`), test countdown OTP, dan test data source dengan `ApiClient` mock.

### F1-11 🟡 Temuan minor SonarQube
- 19 × `discarded_futures` (mis. `HapticFeedback` tanpa `unawaited`), 25 × `avoid_redundant_argument_values`, 7 × `avoid_dynamic_calls` (parsing `response.data[...]` tanpa tipe).

---

## 3. Urutan Perbaikan yang Disarankan

1. **F1-01, F1-03, F1-04:** sederhanakan repository auth. Satu pola `try` → `catch (e)` → `mapExceptionToFailure`, tanpa fallback sukses palsu.
2. **F1-02:** sembunyikan tombol Google di balik feature flag sampai `google_sign_in` + verifikasi ID token di backend siap. Hapus akun dummy.
3. **F1-05:** parse respons lewat `UserModel.fromJson`, hapus nilai default identitas dummy dan user bawaan di local data source.
4. **F1-07:** countdown kirim ulang OTP.
5. **F1-06:** `flutter_secure_storage` + "Ingat perangkat". Perlu menambah dependency.
6. **F1-09, F1-10, F1-11:** pecah widget, test jalur gagal, rapikan temuan minor.
7. Verifikasi: `flutter analyze`, `flutter test --coverage`, `sonar-scanner` (Nine Gate).

**F1-08** perlu keputusan dan koordinasi dengan backend, di luar kode mobile.

---

## 4. Hasil Perbaikan (10 Des 2026, 13:51)

### 4.1 Temuan penting saat perbaikan: kontrak backend berbeda
Kode backend ada di `D:\Garage Website\Backend` (`internal/shared/auth/handler/http/auth/route.go`). Kontrak yang benar:

| Fitur | Sebelumnya dipanggil aplikasi | Kontrak backend | Sekarang |
|---|---|---|---|
| Masuk | `POST /auth/login` | sama, `{customer_phone, password}` → `{token, customer_id}` | ✅ |
| Daftar | `POST /auth/register`, dianggap langsung login | `/auth/register` **tanpa token** → `/auth/otp/send` → `/auth/register/verify` `{customer_phone, otp}` → token | ✅ alur 2 langkah |
| Login via OTP | `/auth/otp/request`, `/auth/otp/verify` | **tidak ada** | Dihapus dari UI |
| Lupa password | `/auth/forgot-password` + pilihan Email/WhatsApp | `/auth/password/reset-request` `{identifier}`, selalu via WhatsApp | ✅ |
| Google | `POST /auth/google` (email + nama) | OAuth web (`GET /auth/google` → redirect) | Disembunyikan |
| Profil | `GET /customers/me` | sama, `{data: {user: {...}}}` | ✅ |

### 4.2 Status per temuan

| Temuan | Status | Perubahan |
|---|---|---|
| F1-01 | ✅ | Cabang OTP `123456` dihapus. Ada test yang membuktikan OTP `123456` saat server offline ditolak. |
| F1-02 | ✅ | Tombol Google dan `google_account_picker_sheet.dart` (akun dummy) dihapus. Diaktifkan lagi setelah ada `google_sign_in` + verifikasi ID token di backend. |
| F1-03 | ✅ | Kirim OTP dan reset password mengembalikan `Failure` saat gagal. |
| F1-04 | ✅ | Klausa `on ServerException/NetworkException` dihapus. Repository memakai 2 helper: `_startSession` dan `_run`. Test memakai `ApiClient` sungguhan + adapter HTTP palsu, sehingga error melewati `ErrorInterceptor` seperti di aplikasi. |
| F1-05 | ✅ | Profil selalu dimuat dari `GET /customers/me`. `UserModel.fromJson` menolak payload tanpa id/nama/telepon (tanpa nilai default "Pelanggan Nine"/"NINE-VIP"). User bawaan "Aditya Pratama" di local data source dihapus. Jika token didapat tapi profil gagal dimuat, sesi dibatalkan. |
| F1-06 | ✅ | Token dan profil disimpan di `flutter_secure_storage` **hanya** bila "Ingat perangkat ini" aktif. Saat startup sesi dipulihkan; respons 401 menghapus sesi. |
| F1-07 | ✅ | Jeda kirim ulang OTP 60 detik di `AuthBloc` (jam bisa diinjeksi untuk test) + `NineCountdownTimer` di layar. |
| F1-08 | ✅ | Diselesaikan dengan memakai endpoint backend yang benar (lihat 4.1). |
| F1-09 | ✅ | Struktur layar dibagi lewat `widgets/auth_feedback.dart` (`AuthScaffold`, `AuthCardHeading`, `AuthFooterLink`, snackbar). SonarQube: 0 temuan cognitive complexity di modul auth. |
| F1-10 | ✅ | 26 test auth (repository vs kontrak backend, BLoC, cooldown OTP, interaksi form, 3 ukuran layar). Coverage modul auth **87,6%** (remote data source 2,6% → 94,6%; repository 46,4% → 86,7%). |
| F1-11 | ✅ | `unawaited(...)` untuk `HapticFeedback`, argumen redundan dihapus, parsing respons bertipe `Response<Map<String, dynamic>>`. |

**Tambahan:**
- `ErrorSanitizer` menerjemahkan pesan auth backend (Inggris) ke Bahasa Indonesia. "Password salah" dan "nomor tidak terdaftar" diberi pesan yang sama supaya aplikasi tidak membocorkan nomor mana yang terdaftar.
- `InputValidators.withLocalPrefix` menggantikan logika awalan "0" yang sebelumnya disalin di 3 tempat.
- Langkah OTP punya tautan "Ubah Data Pendaftaran" (`CancelPendingRegistrationEvent`) supaya pengguna tidak terjebak bila salah ketik nomor.
- `NineCountdownTimer` (library `nine_ui_app`) overflow 1 px di layar 360 px. Di aplikasi sudah dibungkus `FittedBox`, tapi sebaiknya diperbaiki juga di library.

### 4.3 Verifikasi

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | ✅ No issues found |
| `flutter test` | ✅ 97/97 lulus |
| Coverage modul auth | ✅ 87,6% |
| Coverage keseluruhan | 61,5% (sebelumnya 57,8%) |
| SonarQube | 0 bug, 0 vulnerability, rating A/A/A, hotspot 100% ditinjau (11 hotspot baru = password dummy dan URL `http://nine.test` di test → SAFE). Code smell 515 → 456. |
| Nine Gate | ERROR **hanya** karena `new_coverage` 61,5%. Lihat catatan di bawah. |

**Catatan Quality Gate:** Karena analisis Dart pertama baru dilakukan hari ini, SonarQube menghitung seluruh kode sebagai "kode baru", jadi `new_coverage` = coverage keseluruhan. Supaya gate menilai per fase, *New Code Definition* perlu diset ke analisis terakhir (baseline) atau `sonar.projectVersion` dinaikkan per fase.

### 4.4 Yang belum dikerjakan
- **E2E ke backend nyata dan `nine_try_db`** (Agents.md §3.4, §3.6): belum dijalankan. Butuh akun uji dan pengiriman OTP WhatsApp (n8n) di lingkungan dev.
- **Konfirmasi reset password** (`/auth/password/reset-confirm`): ~~layar membuat password baru belum ada~~ ✅ **Selesai di §5.**
- **Google Sign-In mobile**: perlu `google_sign_in` + endpoint backend yang memverifikasi ID token.

---

## 5. Tindak Lanjut & Verifikasi Akhir Fase 0–1 (10 Des 2026, 14:25)

| Item Tindak Lanjut | Status | Perubahan & Verifikasi |
|---|---|---|
| Layar Buat Password Baru (`/auth/password/reset-confirm`) | ✅ Selesai | Ditambahkan `ConfirmPasswordResetUseCase`, `ConfirmPasswordResetEvent`, `ResetPasswordConfirmScreen` (`/reset-password-confirm`), serta tombol navigasi di `ForgotPasswordScreen`. Payload sesuai Go backend (`identifier`, `new_password`, `confirm_password`). Diuji unit, BLoC, widget, dan responsif `360×640`, `390×844`, `768×1024`. |
| Perbaikan overflow 1px `NineCountdownTimer` di `nine_ui_app` | ✅ Selesai | Internal `Row` di `D:\nine ui apps\lib\src\feedback\countdown_timer.dart` dibungkus `FittedBox(fit: BoxFit.scaleDown)` + `maxLines: 1`. Workaround di `register_screen.dart` dihapus. `flutter analyze` di `D:\nine ui apps` = 0 issue. |
| Peningkatan Coverage Quality Gate (`≥ 80%`) | ✅ Selesai | Ditambahkan 4 suite test (`garage_data_layer_test.dart`, `mall_and_profile_screens_test.dart`, `booking_sections_widget_test.dart`, `booking_extended_coverage_test.dart`). Coverage naik **61,5% → 81,49%** (`6.788 / 8.330` baris; Auth **87,43%**, Accessories **85,5%**), `tests.output` & `coverage/lcov.info` diperbarui. |
| Kebersihan SonarQube ("Nine Flutter" profile) di Fase 0 & 1 | ✅ Selesai | Menutup `discarded_futures` (`unawaited` pada `HapticFeedback`, `router.push`, `Navigator.maybePop`), menghapus `avoid_redundant_argument_values`, memecah `_LockBadge`, 0 hardcoded `Color(0x...)`, 0 `BackdropFilter`, 0 pelanggaran layering Clean Architecture. |
| E2E backend & `nine_try_db` (Agents §3.4 / §3.6) | ⏸️ Menunggu env | Membutuhkan akun uji dev dan pengiriman OTP WhatsApp aktif. |
| Google Sign-In mobile | ⏸️ Menunggu backend | Backend baru punya OAuth web redirect (`GET /auth/google`); perlu endpoint verifikasi ID token mobile + `google_sign_in`. |

**Verifikasi akhir:**
- `flutter analyze` (`D:\Nine Apps`): ✅ `No issues found!`
- `flutter analyze` (`D:\nine ui apps`): ✅ `No issues found!`
- `flutter test --coverage`: ✅ **118/118 lulus** (0 gagal) · Coverage keseluruhan **81,49%** (`≥ 80%`; Auth **87,43%**, Accessories **85,5%**)
- **Langkah SonarQube opsional:** Jalankan `D:\sonarqube\sonar-scanner-6.2.1.4610-windows-x64\bin\sonar-scanner.bat -Dsonar.token=$env:SONAR_TOKEN`, lalu set *New Code Definition* ke analisis tersebut sebagai baseline sebelum masuk Fase 2.
