# Review Manual Fase 4 — Nine Mall End-to-End

> **Tanggal review:** 11 Desember 2026, 10:12–10:45
> **Reviewer:** Claude (review manual + SonarQube profil "Nine Flutter", gate "Nine Gate", `projectVersion=fase-4`)
> **Kode yang direview:** perubahan Fase 4 yang **belum di-commit** di `main` (22 file diubah + 9 file baru):
> - `lib/features/mall/**` (data, domain, BLoC katalog/detail/pembayaran, 5 layar + widget bersama);
> - `order_history_screen.dart`;
> - `core/di`, `core/router`, `api_endpoints.dart`, `auth_interceptor.dart`;
> - `test/features/mall/mall_fase4_module_test.dart`.
>
> **Acuan:**
> - `docs/implementation_plan.md` Fase 4 · `docs/Agents.md`;
> - kontrak backend Go `D:\Garage Website\Backend\internal\shop` (dicek langsung + probe ke `nine-mall-dev` :8081);
> - frontend web Mall `D:\Frontend-Mall` sebagai pembanding kontrak yang sudah berjalan.

---

## 0. Ringkasan

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | ✅ No issues found |
| `flutter test` | ❌ **167 lulus, 1 gagal (flaky)**. `auth_and_mall_integration_test.dart` "MallBloc initializes catalog…" bergantian lulus/gagal (F4-09) |
| Coverage keseluruhan | 🟡 80,1% (tepat di batas) |
| Coverage modul `mall` | ❌ **67,4%** (1.594 / 2.365). `mall_payment_sse_datasource.dart` 0%, `mall_remote_datasource.dart` 42,5% |
| Coverage `core` | 🟡 77,3% (turun dari 81,7%) |
| SonarQube | ❌ **1 Bug Critical** (`cast_nullable_to_non_nullable`, test) · 0 vulnerability · 0 hotspot · duplikasi 0,0% · 51 isu baru |
| Quality Gate "Nine Gate" | ❌ **ERROR**: `new_reliability_rating` = D (4), `new_coverage` = 66,5% |
| Kontrak backend | ❌ 4 endpoint/payload tidak cocok, sehingga **checkout & pembayaran tidak bisa berjalan end-to-end** (F4-01..F4-04) |
| Keamanan / kejujuran data | ❌ **2 Blocker**: QR pembayaran palsu (F4-05, F4-06) |
| Status awal | ❌ Belum lolos (gate merah + Blocker) |
| **Status setelah perbaikan** | ✅ **Lolos** (lihat Bagian 6) |

---

## 1. Checklist Fase 4 vs Hasil

| Item rencana | Status | Catatan |
|---|---|---|
| Domain & Data: gudang + stok, kategori + sort, detail + varian + ulasan, checkout, QRIS/SSE, pesanan | 🟡 | Struktur ada. Endpoint gudang & status bayar salah, payload order & payment tidak sesuai DTO (F4-01..F4-04) |
| `MallLandingScreen`: `NinePatternHeader`, 0 warna hardcode, Flash Sale, Terbaru & Terlaris, Video, `NineWarehouseBar`, banner Garage | 🟡 | 0 `Color(0x…)`/`Colors.white/black`/`fontSize:`. Pemilih gudang selalu kosong karena endpoint 404 (F4-01) |
| `MallCategoryScreen` + sort Stok/Termurah/Tertinggi | ✅ | |
| `MallProductDetailScreen` (galeri, varian, stok per gudang, ulasan, share, CTA) | ✅ | Data stok & ulasan dari API. Rating dari data produk |
| `MallCartScreen` (gudang, pilih semua, N-Coins, `NineCartItemCard`) | 🟡 | UI ada. N-Coins & total dihitung di klien (F4-07) |
| `MallCheckoutScreen` (pickup bengkel, JNE YES, packing kayu, → payment) | ❌ | Ongkir & biaya packing konstanta klien. Kode kurir tidak dikenal backend (F4-03, F4-07) |
| `MallPaymentSseScreen` (QRIS, countdown, SSE) | ❌ | QR palsu (F4-05). Pemetaan status tidak lengkap (F4-08). BLoC bergantung ke lapisan data (F4-10) |
| `OrderHistoryScreen` (filter, bayar sekarang, lacak, e-warranty, beli ulang) | ❌ | "Bayar Sekarang" membuat sesi palsu (F4-06). Error daftar pesanan ditelan (F4-11) |
| Test unit + integration Mall → Cart → Checkout → QRIS | 🟡 | Ada, tetapi coverage modul 67,4%, satu test flaky, dan alur sukses dibangun di atas kontrak yang salah |
| Checkbox & status di `implementation_plan.md` | ❌ | Fase 4 masih `[ ]` semua, tanpa baris status |

**Yang sudah baik:**
- Data fallback/demo Mall lama sudah dihapus. Repository memakai satu helper `_guard` + `mapExceptionToFailure` (DRY).
- 0 warna/font hardcode di modul Mall.
- `mallApiClient` berbagi `AuthInterceptor` dengan client Garage, sehingga token login ikut terkirim.
- SSE memakai `Authorization: Bearer` (sama seperti web: `fetch` + stream, bukan `EventSource`), dengan reconnect exponential backoff maksimal 5 kali.
- Sort/filter katalog O(n log n).

---

## 2. Temuan

Severity: **Blocker** (uang/keamanan/data palsu ke user) · **Major** (fitur tidak berfungsi, melanggar Agents.md / Clean Architecture) · **Minor**.

### F4-01 — Endpoint gudang salah (404) · **Major**
- **Gejala:** `ApiEndpoints.mallWarehouses = '/warehouses'` → `GET :8081/api/v1/warehouses` = **404 page not found**.
- **Akar penyebab:** backend mendaftarkan gudang di `location.RegisterRoutes` grup `/address` → **`GET /address/warehouses`** (200). Frontend web juga memakai `/address/warehouses` (`location.service.ts:33`).
- **Dampak:** `NineWarehouseBar` dan stok per gudang di landing/keranjang tidak pernah terisi.
- **Solusi:** ganti endpoint dan tambah test DataSource dengan payload asli.

### F4-02 — Endpoint cek status pembayaran tidak ada (404) · **Major**
- **Gejala:** `getPaymentStatus` memanggil `GET /payments/{orderNumber}/status` → **404 page not found** (route tidak ada).
- **Akar penyebab:** backend hanya punya `GET /payments/status?orderId=` (legacy) dan **`GET /payments/:orderNumber`** (detail + status). Helper web `getPaymentStatusByOrderNumber` memakai path yang sama-sama tidak ada, jadi jangan dijadikan acuan.
- **Solusi:** `GET /payments/:orderNumber`, lalu baca `transactionStatus`/`status` dari `PaymentCoreResponse`.

### F4-03 — Payload `POST /orders` tidak sesuai `CreateOrderRequest` · **Major**
- **Gejala:** aplikasi mengirim
  `items: [{variant_id, quantity, with_installation}]`, `delivery_method`, `use_wooden_packing`, `shipping_cost`, `wooden_packing_cost`.
- **Kontrak backend** (`usecase/order/dto.go:35`, `:233`, `:336`):
  - `items` harus `[{type: "variant"|"package", id, qty}]` (`binding:"required,oneof"`), **atau** `variant_items: [{variant_id, qty}]`;
  - pengiriman lewat `courier_code` + `service_type`;
  - `address_id` wajib.
- **Dampak:** `type`/`qty` wajib tidak terkirim, sehingga backend menolak dengan **400**. Field biaya klien juga diabaikan. Checkout tidak bisa membuat pesanan. Ini juga melanggar Agents §3.7 (payload berisi field yang tidak dipakai sistem).
- **Solusi:** DTO `CreateOrderRequestModel` sesuai backend (contoh hidup: `Frontend-Mall/app/models/order/order.ts` `CreateOrderPayload`), kurir dari `POST /checkout/fulfillment-options`, dan test serialisasi.

### F4-04 — Payload `POST /payments/create` salah dan kegagalannya ditelan · **Major**
- **Gejala:** aplikasi mengirim `{order_number, payment_method: "qris"}`.
- **Kontrak backend** `CreatePaymentCoreRequest`: **`orderNumber`** (camelCase, required) + **`paymentMethod`** ∈ `bank_transfer | ewallet | cstore | credit_card | snap` + `paymentSubMethod` (`qris`, `bca_va`, `mandiri_va`, …).
- **Dampak:** respons 400. Kode lalu `return initialSession;`, sehingga **pesanan terbentuk tanpa transaksi pembayaran** dan user tetap diarahkan ke layar bayar.
- **Solusi:**
  - map `MallPaymentMethod` → (`paymentMethod`, `paymentSubMethod`);
  - kegagalan payment dikembalikan sebagai `Failure` (pesanan tetap bisa dibayar ulang lewat `POST /payments/retry`);
  - jangan pernah lanjut ke layar QR tanpa data pembayaran.

### F4-05 — QR pembayaran palsu ditampilkan bila data QR tidak ada · **Blocker**
- **Gejala:**
  - `MallPaymentSessionModel.fromJson` (`mall_models.dart`): `qrPayload = qr_string ?? qr_code_url ?? payment_code ?? orderNumber`;
  - `mall_payment_sse_screen.dart:203` juga jatuh ke `session.orderNumber`;
  - kartu diberi label **"QRIS STANDAR NASIONAL"**.
- **Dampak:**
  - karena F4-04, jalur ini **selalu** terjadi: pelanggan melihat QR "QRIS" yang isinya hanya nomor pesanan, tidak bisa dibayar, dan menyesatkan;
  - `qr_code_url` adalah URL gambar, bukan string QRIS, sehingga merendernya sebagai QR juga salah;
  - batas waktu default `now + 15 menit` juga dikarang.
- **Solusi:**
  - QR hanya dari `qr_string` (atau tampilkan gambar `qr_code_url` dengan `Image.network`);
  - tanpa data pembayaran → state error "Pembayaran belum siap, coba lagi" + tombol retry;
  - `expiresAt` wajib dari backend.

### F4-06 — "Bayar Sekarang" di Riwayat Pesanan membuat sesi pembayaran tiruan · **Blocker**
- **Gejala:** `order_history_screen.dart:43-62` membangun `MallPaymentSessionEntity` lokal: metode **diasumsikan QRIS**, `qrPayload: order.orderNumber`, `expiresAt: createdAt + 24 jam`. Hitung mundur di kartu pesanan (`:347`) juga memakai 24 jam karangan.
- **Dampak:** sama seperti F4-05. QR palsu, metode bisa berbeda dari yang dipilih (VA), dan batas waktu tidak sesuai backend (Midtrans).
- **Solusi:** "Bayar Sekarang" memanggil **`GET /payments/:orderNumber`** (UseCase baru) lalu membuka layar bayar dengan data asli. Countdown memakai `expired_at` dari pesanan/pembayaran.

### F4-07 — Ongkir, packing kayu & total dihitung di klien · **Major**
- **Gejala:**
  - ongkir adalah konstanta enum (`jnt_reg` 28.000, `jne_yes` 45.000, `workshop_pickup` 0);
  - `woodenPackingUnitFee = 15000`;
  - `checkoutGrandTotal` dan diskon N-Coins dihitung di `MallState`;
  - aplikasi tidak memanggil `POST /orders/preview` maupun `POST /checkout/fulfillment-options` (keduanya dipakai web).
- **Dampak:** total yang dilihat user bisa berbeda dari yang ditagih backend. Kode kurir `jnt_reg`/`jne_yes`/`workshop_pickup` tidak dikenal kontrak (`courier_code` + `service_type`). Logika bisnis harga juga ada di presentation (Agents §3.1 / code-layering).
- **Solusi:** ringkasan checkout dari `POST /orders/preview` (domain UseCase), opsi pengiriman dari `fulfillment-options`. Klien hanya menampilkan.

### F4-08 — Pemetaan status pembayaran tidak lengkap · **Major**
- **Gejala:** `MallPaymentStatus.fromApi` tidak mengenal:
  - `canceled` (ejaan Midtrans, `midtrans.go:515`);
  - status pesanan yang dikirim di **payload awal SSE** (`payment_query.go:204` memakai `ord.Status`): `paid` dikenal, tetapi `confirmed`, `shipped`, `delivered`, `completed`, `rejected`, `refunded`, `expired` dari `domain/order/status.go` tidak.
- **Dampak:** semua yang tidak dikenal jatuh ke `default → waiting`. Pesanan yang sudah dibayar/dikirim tetap tampil "menunggu pembayaran", dan pembatalan Midtrans tidak terdeteksi.
- **Solusi:** pemetaan eksplisit untuk semua status backend + test tabel.

### F4-09 — Test integrasi Mall bergantung pada backend nyata (flaky) · **Major**
- **Gejala:** `auth_and_mall_integration_test.dart:57` memakai `sl<MallBloc>()` dengan `ApiClient` asli. Di `test()` (bukan `testWidgets`) tidak ada override HTTP, sehingga test memanggil `nine-mall-dev` :8081 dan hasilnya bergantung latensi/isi DB. Dua kali jalan: 1 lulus, 1 gagal.
- **Solusi:** fake `HttpClientAdapter`/repository seperti test modul lain. Test yang benar-benar menembus backend dipindah ke suite E2E terpisah (Agents §3.4).

### F4-10 — `MallPaymentBloc` bergantung pada lapisan data · **Major (Clean Architecture)**
- **Gejala:** `mall_payment_bloc.dart:4` meng-import `data/datasources/mall_payment_sse_datasource.dart` dan memakai `IMallPaymentSseDataSource` + `MallPaymentSseEvent` langsung. Ini melanggar *Inward Dependency Rule* (sama seperti R-03 Fase 0).
- **Solusi:**
  - `Stream<MallPaymentStatus> watchPaymentStatus(orderNumber)` di `IMallRepository`;
  - `WatchMallPaymentUseCase`;
  - event SSE dipetakan di repository;
  - BLoC hanya bergantung pada UseCase.

### F4-11 — Riwayat pesanan menelan error · **Major (pre-existing, kini dipakai Fase 4)**
- **Gejala:** `ProfileRemoteDataSourceImpl.getOrders` membungkus semuanya dengan `catch (_) {}` dan `return []`.
- **Dampak:** 401/500/offline tampil sebagai "belum ada pesanan". Pola ini sudah dilarang sejak Fase 0 (R-05) karena tidak jujur.
- **Solusi:** lempar exception dan biarkan repository memetakan `Failure`. Layar menampilkan `NineErrorState` + retry.

### F4-12 — SSE diam saat tidak ada token / ditolak · **Minor**
- **Gejala:** `_connect` langsung `return` bila token kosong atau 401/403. Stream tidak pernah mengirim apa pun, dan layar menunggu tanpa umpan balik (hanya tombol cek manual).
- **Solusi:** emit error/`unauthenticated` ke BLoC (lalu ke UI "Sesi berakhir, silakan masuk") dan fallback ke polling `GET /payments/:orderNumber`.

### F4-13 — Kualitas test & Sonar · **Major (gate)**
- **Bug Critical** `cast_nullable_to_non_nullable`: `mall_fase4_module_test.dart:934` (`state.extra as MallPaymentSessionEntity`).
- **Critical** `close_sinks`: `StreamController` di `_FakePaymentSseDataSource` (`:262`) tidak ditutup.
- 49 smell Minor: `avoid_redundant_argument_values` ×17, `prefer_const_literals…` ×16, dan lainnya.
- **Coverage modul mall 67,4% < 80%.** Belum ada test untuk SSE datasource (0%) maupun payload order/payment.

### F4-14 — Rencana tidak diperbarui · **Minor (proses)**
- `implementation_plan.md` Fase 4 masih `[ ]` semua, tanpa status/verifikasi. Agents §3.11 meminta pencatatan.

---

## 3. Security

| Aspek | Hasil |
|---|---|
| Vulnerability Sonar | 0 |
| Security hotspot | 0 |
| Token di kode | Tidak ada. Token Sonar hanya lewat `-Dsonar.token` |
| Token SSE | Diambil dari `AuthInterceptor.currentToken` (getter baru), dikirim via header (bukan query string) ✅ |
| Integritas pembayaran | ❌ **F4-05/F4-06**: QR yang bukan instrumen pembayaran sah ditampilkan sebagai QRIS. **F4-07**: harga final ditentukan klien. Harus dibereskan sebelum rilis apa pun |

---

## 4. Keputusan yang Dibutuhkan

1. **Ringkasan harga checkout (F4-07):** pakai `POST /orders/preview` + `POST /checkout/fulfillment-options` seperti web *(disarankan)*, atau tunggu kontrak khusus mobile dari backend?
2. **Opsi "Ambil / Pasang di Cabang Bengkel":** backend Mall belum punya kode kurir/layanan untuk pickup di bengkel. Tampilkan hanya bila `fulfillment-options` mengembalikannya *(disarankan)*, atau minta tim backend menambahkannya?
3. **Metode pembayaran:** daftar tetap di enum, atau ambil dari `GET /payment-methods` (dipakai web) *(disarankan)*?

---

## 5. Rencana Perbaikan

| Urutan | Temuan | Isi |
|---|---|---|
| 1 | F4-05, F4-06, F4-04 | Hapus QR/sesi palsu. Payment create sesuai DTO + error eksplisit. "Bayar Sekarang" via `GET /payments/:orderNumber` |
| 2 | F4-01, F4-02, F4-03, F4-08 | Endpoint gudang & status, DTO order (`items {type,id,qty}`), pemetaan status lengkap + test kontrak dengan payload backend asli |
| 3 | F4-07 | Preview & fulfillment dari backend (sesuai keputusan §4) |
| 4 | F4-10, F4-11, F4-12 | Stream status via repository/UseCase, error riwayat pesanan, umpan balik SSE + fallback polling |
| 5 | F4-09, F4-13, F4-14 | Test tanpa jaringan nyata, perbaiki Bug/Critical Sonar, coverage mall ≥ 80%, perbarui rencana |

**Target:** `flutter analyze` 0 issue, test 100% lulus & deterministik, coverage mall ≥ 80%, Nine Gate **OK**, 0 Bug, dan E2E checkout → pembayaran terverifikasi di `nine-mall-dev` + audit tabel `orders`/`payments` (Agents §3.4/§3.6).

---

## 6. Hasil Perbaikan (11 Des 2026, 11:17)

Keputusan §4:
1. harga & kurir dari **`POST /orders/preview`** (`shipping.available_services`), sama seperti web;
2. opsi *pickup/pasang di bengkel* & *packing kayu* **hanya tampil bila backend menyediakannya**, sehingga saat ini tidak tampil;
3. metode bayar dari **`GET /payment-methods`**.

### 6.1 Status per temuan

| Temuan | Status | Perubahan |
|---|---|---|
| F4-01 gudang 404 | ✅ | `mallWarehouses = '/address/warehouses'` |
| F4-02 status bayar 404 | ✅ | `GET /payments/:orderNumber` (`PaymentCoreResponse`) lewat `GetMallPaymentUseCase` |
| F4-03 payload order | ✅ | `POST /orders`: `address_id`, `warehouse_id`, `courier_code`, `service_type`, `payment_method` (slug), `use_koin`/`koin_used`, `variant_items: [{variant_id, qty}]`. Tanpa harga dari klien |
| F4-04 payload payment | ✅ | `POST /payments/create {orderNumber, paymentMethod}` (camelCase, slug). `data.payment` dari `POST /orders` dipakai bila ada. Tanpa instruksi → `Failure` jujur *"Pesanan … dibuat, tetapi instruksi pembayaran belum tersedia"* |
| F4-05 QR palsu | ✅ | `MallPaymentSessionEntity` baru: `qrImageUrl` (gambar Midtrans), `vaNumber`/`vaBank`, `paymentCode`, `expiresAt?` (tidak pernah dikarang), dan `hasInstructions`. Layar menampilkan gambar QR asli, nomor VA, atau kode bayar. Tanpa instruksi → `NineErrorState` + coba lagi. Label "QRIS STANDAR NASIONAL" dan `QrImageView` rekaan dihapus. Router tidak lagi membuat sesi default |
| F4-06 "Bayar Sekarang" palsu | ✅ | Hanya mengirim nomor order. Layar bayar memuat instruksi asli. Countdown 24 jam rekaan dihapus ("Menunggu pembayaran") |
| F4-07 harga di klien | ✅ | `MallCheckoutBloc` baru (SRP; `MallBloc` kini hanya katalog, keranjang, lacak resi). `PreviewMallOrderUseCase` dipanggil ulang saat ganti kurir / N-Coins (*latest-wins*). `koin_used` dibatasi `max_koin_allowed`. Rincian tagihan = `subtotal`, `product_discount`, `net_shipping_cost`, `packaging_fee`, `admin_fee`, `koin_discount`, `grand_total` dari backend. `stock_issues` tampil sebagai `NineAlert`. Toggle "+ Pasang di Bengkel" di keranjang dihapus (backend Mall tidak mendukung). Pemasangan tetap lewat CTA "Booking Pasang" ke Garage |
| F4-08 pemetaan status | ✅ | `paid/settlement/capture/confirmed/shipped/delivered/completed` → paid · `expired/expire` → expired · `failed/deny/denied/cancel/canceled/cancelled/rejected/refunded` → failed |
| F4-09 test flaky | ✅ | `auth_and_mall_integration_test.dart` memakai `_CannedAdapter` (Mall: JSON tetap, Garage: offline). 3× berturut-turut lulus |
| F4-10 BLoC → data | ✅ | `IMallRepository.watchPaymentStatus` + `WatchMallPaymentUseCase`. Event SSE dipetakan di repository dan error menjadi `Failure`. `MallPaymentBloc` hanya bergantung pada UseCase |
| F4-11 error ditelan | ✅ | `ProfileRemoteDataSource.getOrders/getAddresses` melempar exception. `ProfileState.ordersErrorMessage` → `NineErrorState` + retry di Riwayat Pesanan |
| F4-12 SSE diam | ✅ | Token kosong / 401 / 403 / 5× reconnect gagal → error stream. Status *live* dimatikan dan pengguna diberi tahu, lalu fallback ke "Cek Status Pembayaran" |
| F4-13 Sonar & coverage | ✅ | 0 Bug, 0 isu baru. Coverage mall **86,1%** |
| F4-14 rencana | ✅ | `implementation_plan.md` Fase 4 diperbarui |

### 6.2 Bug tambahan yang ditemukan saat menambah test
- **SSE kehilangan error awal:** `subscribePayment` memakai broadcast stream dan langsung connect. Error "tanpa sesi" terkirim **sebelum** ada listener sehingga hilang, dan layar menunggu selamanya. Sekarang koneksi dibuka di `onListen`. Diuji dengan `HttpServer` loopback berformat SSE gin (`event:` / `data:`).
- `Failure` kini `implements Exception` agar bisa dikirim lewat stream error (`only_throw_errors`).

### 6.3 Verifikasi

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | ✅ No issues found |
| `flutter test` | ✅ **183/183** lulus, deterministik (tanpa jaringan nyata) |
| Coverage | ✅ keseluruhan **84,2%** · mall **86,1%** · new code **84,0%** |
| SonarQube | ✅ 0 bug · 0 vulnerability · 0 hotspot terbuka (4 hotspot fixture test → SAFE) · duplikasi 0,0% · **0 isu di kode baru** |
| Quality Gate "Nine Gate" | ✅ **OK** |
| Test kontrak | Path & payload diverifikasi terhadap DTO Go: `PreviewOrderRequest`, `CreateOrderRequest`, `CreatePaymentCoreRequest`, `PaymentCoreResponse`, `PreviewOrderResponse`, `response.Paginated` |

### 6.4 Sisa
- **E2E nyata** checkout → pembayaran Midtrans sandbox → audit tabel `orders`/`payments` (Agents §3.4/§3.6) belum dijalankan. Perlu akun uji ber-alamat di `nine-mall-dev` dan kredensial sandbox Midtrans.
- **Fitur yang ditunda karena belum ada dukungan backend:** packing kayu, ambil/pasang di bengkel dari Mall, dan pemasangan per item.
- Coverage `core` 79,3% dan `profile` 74,7% masih di bawah 80% (bukan cakupan Fase 4; target Fase 6).
