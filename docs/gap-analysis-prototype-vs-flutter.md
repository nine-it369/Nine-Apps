# Gap Analysis — Prototype Mobile vs Flutter Nine Apps

> **Tanggal audit:** 10 Desember 2026
> **Acuan desain:** `D:\Q4 Planning\design\index.html` (beserta modul `design/src/modules/*` dan token `design/src/core/theme.js`)
> **Target:** `D:\Nine Apps` (Flutter)
> **Aturan penentu:** [`Agents.md`](./Agents.md) dan [`style-guide.md`](./style-guide.md). Bila prototype bertentangan dengan Agents.md, **Agents.md yang berlaku**.
> **Cakupan:** hanya halaman **mobile**. `b2b-dashboard.html` tidak termasuk.

---

## 0. Ringkasan

| Item | Status |
|---|---|
| Total layar mobile di prototype | 37 |
| Sudah sesuai | 11 |
| Sudah ada, tapi baru sebagian | 9 |
| Belum ada sama sekali | 21 |
| `flutter analyze` | ✅ No issues found |
| `flutter test` | ✅ 50 test lulus |
| Kepatuhan Agents.md | ⚠️ Sebagian (lihat Bagian 4) |

> Catatan: `D:\Q4 Planning\index.html` hanya halaman redirect ke `design/index.html`.

---

## 1. Peta Layar Prototype → Flutter

Keterangan: ✅ sesuai · 🟡 sebagian · ❌ belum ada

### 1.1 Home

| ID Prototype | Layar | Flutter | Status |
|---|---|---|---|
| `home-dashcam` | Home + hero Dashcam | `home_screen.dart` (hero masih LED saja) | 🟡 |
| `home-led` | Home + hero Smart LED | `home_screen.dart` + `home_hero_led_card.dart` | ✅ |
| `home-gps` | Home + hero peta GPS | — | ❌ |
| `home-empty` | Home tanpa aksesoris terpasang | — | ❌ |
| `home-search` | Pencarian global | — (search bar belum ada tujuan) | ❌ |
| `driveclub-leaderboard` | DriveClub Leaderboard | — | ❌ |

### 1.2 Aksesoris / IoT

| ID Prototype | Layar | Flutter | Status |
|---|---|---|---|
| `iot-hub` | Hub Aksesoris | `garage/.../accessories_screen.dart` | ✅ (folder salah, lihat 4.1) |
| `iot-led-detail` | Smart LED Studio | `smart_lamp_studio_screen.dart` | ✅ |
| `iot-led-override` | Sensor Override Rem & Sein | `sensor_override_screen.dart` | ✅ |
| `iot-gps-detail` | Detail GPS | — | ❌ |
| `iot-geofence` | Geofence / area virtual | — | ❌ |
| `iot-gps-playback` | Putar ulang rute | — | ❌ |
| `iot-dashcam-detail` | Detail Dashcam + galeri klip | — | ❌ |
| `pairing-stepper` | Pairing perangkat (QR / IMEI) | — | ❌ |

### 1.3 Mall

| ID Prototype | Layar | Flutter | Status |
|---|---|---|---|
| `mall-landing` | Mall Landing | `mall_landing_screen.dart` | 🟡 |
| `mall-category` | Halaman kategori | — | ❌ |
| `mall-pdp` | Detail produk | — | ❌ |
| `mall-cart` | Keranjang | `mall_cart_screen.dart` | 🟡 |
| `mall-checkout` | Checkout | `mall_checkout_screen.dart` | 🟡 |
| `mall-payment-sse` | Pembayaran QRIS / SSE | — | ❌ |
| `mall-orders` | Daftar pesanan | `order_history_screen.dart` | 🟡 |

### 1.4 Garage

| ID Prototype | Layar | Flutter | Status |
|---|---|---|---|
| `garage-landing` | Nine Garage Landing | `garage_landing_screen.dart` | 🟡 |
| `garage-stepper` | Stepper booking 5 langkah | `booking_stepper_screen.dart` + widget section | 🟡 (langkah 5 kurang) |
| `garage-spk` | Daftar SPK + filter status | — (`ticket_lookup_screen.dart` hanya cari tiket) | ❌ |
| — | Booking sukses | `booking_success_screen.dart` | ✅ (tambahan Flutter) |

### 1.5 Profil

| ID Prototype | Layar | Flutter | Status |
|---|---|---|---|
| `profile-garage` | Profil & Pengaturan | `profile_screen.dart` | ✅ |
| `profile-edit` | Edit Profil | `edit_profile_screen.dart` | ✅ |
| `profile-vouchers` | Voucher | `vouchers_screen.dart` | ✅ |
| `profile-loyalty` | N-Coins / Loyalty | `loyalty_points_screen.dart` | ✅ |
| `profile-addresses` | Alamat tersimpan | `saved_addresses_screen.dart` | ✅ |
| `profile-family` | Keluarga | — (baru baris menu di profil) | 🟡 |
| `profile-ewarranty` | E-Warranty | — | ❌ |
| `profile-health` | Kesehatan kendaraan | — | ❌ |
| `profile-invoices` | Invoice | — | ❌ |

### 1.6 Auth

| ID Prototype | Layar | Flutter | Status |
|---|---|---|---|
| `auth-whatsapp` | Login | `login_screen.dart` | 🟡 |
| `auth-edit-password` | Ganti password | `change_password_screen.dart` | ✅ |
| `auth-register` | Daftar akun | — | ❌ |
| `auth-forgot-password` | Lupa password | — | ❌ |

---

## 2. Detail Layar yang Baru Sebagian

### 2.1 Home (`home_screen.dart`)
**Sudah ada:** sapaan, kendaraan aktif + ganti kendaraan, search bar, menu cepat, aktivitas, promo, produk terbaik, hero Smart LED.
**Belum ada:**
- [ ] Pemilih hero perangkat: Dashcam / Smart LED / GPS + "Tautkan perangkat baru"
- [ ] Hero Dashcam: live stream, Ganti Kamera, Galeri Klip, Streaming
- [ ] Hero GPS: peta, alamat terakhir, "Diperbarui x detik lalu"
- [ ] Badge poin (mis. 2.450 Poin) di header
- [ ] Kartu E-Warranty (Garansi 24 bulan)
- [ ] Odometer kendaraan
- [ ] Search bar mengarah ke layar pencarian global

### 2.2 Mall Landing (`mall_landing_screen.dart`)
**Sudah ada:** header store, search, kategori, voucher belanja, lacak resi, katalog.
**Belum ada:**
- [ ] Flash Sale
- [ ] Produk Terbaru dan Produk Terlaris
- [ ] Galeri Video Produk (aset `.webm`)
- [ ] Pemilih gudang + stok per gudang di kartu produk
- [ ] Banner "Instalasi & Servis — Nine Garage Mitra"
- [ ] Navigasi ke halaman kategori dan PDP

### 2.3 Keranjang (`mall_cart_screen.dart`)
- [ ] Pilih gudang pengiriman yang bisa diganti (dropdown)
- [ ] Pilih Semua / Hapus item terpilih
- [ ] Toggle "Gunakan N-Coins" di keranjang

### 2.4 Checkout (`mall_checkout_screen.dart`)
- [ ] Opsi "Ambil / Pasang di Cabang Bengkel" (GRATIS)
- [ ] Opsi kurir disamakan dengan acuan (JNE YES Next Day + packing kayu)
- [ ] Lanjut ke layar pembayaran QRIS/SSE, bukan langsung sukses

### 2.5 Daftar Pesanan (`order_history_screen.dart`)
- [ ] Filter status: Dalam Pengiriman / Menunggu Bayar / Selesai / Dibatalkan
- [ ] Timer sisa waktu bayar + tombol Bayar Sekarang
- [ ] Lacak Resi per pesanan
- [ ] Tombol E-Warranty (pesanan selesai) dan Beli Ulang (pesanan batal)

### 2.6 Garage Landing (`garage_landing_screen.dart`)
**Sudah ada:** header, tombol booking, menu cepat, daftar cabang.
**Belum ada:**
- [ ] Pilihan Paket Bengkel (jasa + part, durasi, harga)
- [ ] Booking Kamu / Riwayat (kartu booking aktif)
- [ ] Voucher Servis + salin kode
- [ ] Flash Sale ("Sisa Slot Terbatas")
- [ ] Grid produk per kategori (BiLED Pro, Lampu Tembak, LED, Klakson, IoT & GPS, Relay & Kabel)

### 2.7 Stepper Booking (langkah 5 — E-SPK)
- [ ] Tanda tangan digital (signature pad: gambar, hapus, kunci)
- [ ] Timer review
- [ ] Tab "Jasa Servis / Sparepart Saja" di langkah layanan (perlu dicek)
- [ ] Info jumlah teknisi standby per slot

### 2.8 Login (`login_screen.dart`)
- [ ] Tab Password / WhatsApp OTP
- [ ] Login Google (pemilih akun)
- [ ] "Ingat perangkat ini"
- [ ] Link "Lupa Password?" dan "Belum punya akun?"
- [ ] Hapus tombol demo dari build produksi

### 2.9 Keluarga
- [ ] Layar daftar anggota (peran OWNER, nomor telepon)
- [ ] Modal undang anggota (link) dan opsi per anggota

---

## 3. Layar yang Belum Ada (21)

### 3.1 Home
1. **Home kosong** (`home-empty`): tampilan saat belum ada aksesoris terpasang.
2. **Hero GPS** (`home-gps`).
3. **Hero Dashcam** (`home-dashcam`).
4. **Pencarian global** (`home-search`): cakupan Produk Mall / Bengkel / Perangkat IoT, pencarian populer, jelajah cepat, hasil pencarian.
5. **DriveClub Leaderboard**: hitung mundur musim, hadiah, podium 3 teratas, tab Mobil/Motor, share.

### 3.2 IoT (perlu fitur baru `gps` dan `dashcam` lengkap: domain, data, presentation)
6. **Detail GPS**: kecepatan, area aktif, riwayat trip.
7. **Geofence**: gambar titik area, template (Sekolah/Gedung/Mall/Residensial), daftar area, simpan.
8. **Putar ulang rute**: pilih hari, slider waktu, kecepatan putar, jarak.
9. **Detail Dashcam**: penyimpanan, baterai, galeri klip dengan filter Screenshot / Darurat / Parkir / Perjalanan.
10. **Pairing**: scan QR, senter, ambil dari galeri, ketik IMEI, pilih kendaraan, simpan.
11. **Modal IoT**: kuota GPS & dashcam, mode baterai, privasi dashcam, pemutar klip + fullscreen, berbagi lokasi GPS (durasi, QR, cabut akses), aturan geofence.

### 3.3 Mall
12. **Kategori**: urut Stok Tersedia / Termurah / Tertinggi.
13. **Detail produk (PDP)**: galeri foto fullscreen, varian, stok per gudang, deskripsi, ulasan, "+ Keranjang", "Booking Pasang", share.
14. **Pembayaran QRIS / SSE**: QR, konfirmasi pembayaran real-time.

### 3.4 Garage
15. **Daftar SPK**: filter Menunggu / Dikonfirmasi / Selesai.
16. **Modal detail booking**: tiket, cabang, jadwal, kendaraan, rincian harga, salin tiket.

### 3.5 Profil
17. **E-Warranty**: nomor paspor garansi, masa berlaku, unit terdaftar, unduh PDF.
18. **Kesehatan kendaraan**: aki, suhu driver BiLED, umur LED, jadwalkan safety check.
19. **Invoice**: daftar invoice booking dan Mall.

### 3.6 Auth
20. **Register**: nama, telepon (+62), email, password + indikator kekuatan, persetujuan privasi, daftar cepat.
21. **Lupa password**: kirim tautan reset via email/WhatsApp.

---

## 4. Kepatuhan Kode Saat Ini terhadap Agents.md

### 4.1 Clean Architecture & Layering (Agents §1, `code-layering.md`)
Layar berikut datanya masih hardcode tanpa BLoC → UseCase → Repository:

| File | Masalah |
|---|---|
| `features/garage/presentation/screens/garage_landing_screen.dart` | Tanpa BLoC |
| `features/garage/presentation/screens/accessories_screen.dart` | Tanpa BLoC, dan seharusnya berada di fitur `accessories` |
| `features/garage/presentation/screens/ticket_lookup_screen.dart` | Tanpa BLoC |
| `features/garage/presentation/screens/booking_success_screen.dart` | Tanpa BLoC (data dari `extra`, masih wajar) |
| `features/profile/presentation/screens/loyalty_points_screen.dart` | Tanpa BLoC |
| `features/profile/presentation/screens/vouchers_screen.dart` | Tanpa BLoC |
| `features/accessories/presentation/screens/accessories_screen.dart` | Hanya 2 baris (file kosong) |

- [ ] Pindahkan hub aksesoris ke `features/accessories/` dan buat domain/data-nya
- [ ] Hubungkan layar di atas ke BLoC + UseCase

### 4.2 Token Desain (`style-guide.md`)
- [ ] Ganti warna hardcode `Color(0x...)` dengan `AppColors`. Terbanyak di: `home_screen` (49), `mall_landing_screen` (45), `profile_screen` (42), `mall_checkout_screen` (33), `accessories_screen` (32), `login_screen` (27), `mall_cart_screen` (23).
- [ ] Latar login `#0F1115` dan studio `#0D0E11` tidak ada di token → pakai `AppColors.obsidian` / `obsidianSurface`.
- [ ] Cek `main_navigation_shell.dart:58`: Scaffold diduga memakai `Colors.white` sebagai latar layar (dilarang, style-guide §148). Putih hanya boleh untuk kartu/sheet/dialog.
- [ ] Tambahkan token yang belum ada: warna semantik (blue/emerald/amber bg + text), `dockInactiveGrey #6E6E73`, `brandLightGrey #D1D3D4`, bayangan (bento, dock, lime glow), spacing (gutter 16, section 24, ruang bawah 112 di atas dock).

### 4.3 Matriks Pengujian (Agents §3)

| Kriteria | Status |
|---|---|
| 3.1 Unit test | 🟡 Ada untuk booking, slot, durasi, encoder BLE. Belum: BLoC Mall, Profile, Auth; `CurrencyFormatter` dan validator WhatsApp/plat perlu dipastikan |
| 3.2 Endpoint testing | ❌ Belum dijalankan |
| 3.3 Integration per modul | 🟡 Ada booking, auth+mall, smart lighting. Belum: profile, IoT GPS/dashcam |
| 3.4 E2E tembus `nine_try_db` | ❌ Belum dijalankan |
| 3.5 Responsiveness (360/390/768/desktop) | 🟡 Baru booking (`booking_responsiveness_test.dart`) |
| 3.6 Audit SQL pasca-testing | ❌ Belum dijalankan |
| 3.7 DTO efisien | ⚪ Belum diaudit |
| 3.8 Error non-teknis | 🟡 `ErrorSanitizer` baru dipakai di repository garage; belum di mall, profile, auth, smart_lighting |
| 3.9 SonarQube, coverage ≥80% | ❌ Belum diukur |
| 3.10 Performa | ⚪ Belum diaudit |
| 3.11 Dokumentasi masalah | ⚪ Belum ada log |

### 4.4 Dokumen
- [ ] Link di Agents.md §2 mengarah ke `D:\Nine Apps\style-guide.md` dsb., padahal file ada di `docs/`.

---

## 5. Bagian Prototype yang Bertentangan dengan Agents.md

Bagian berikut **tidak ditiru** dari prototype:

| Prototype | Agents.md / style-guide | Keputusan |
|---|---|---|
| HUD kaca buram di hero (`rgba(20,21,25,.70)` + blur) | Glassmorphism dilarang | Pakai permukaan obsidian padat `#141518` |
| Hero & status bar `#0D0E11`, sheet `#141519` | Obsidian `#141518` / `#1E2024` | Pakai token Agents.md |
| Layar non-menu putih penuh `#FFFFFF` | Kanvas `#FAFAFB` | Kanvas `#FAFAFB`, putih hanya kartu/sheet |
| Radius kartu 16px | Kartu bento 24px | Pakai 24px |
| Warna header/status bar berbeda per tab (Aksesoris `#121816`, Mall `#0F172A`, Bengkel `#1C1819`, Profil `#18181B`) | Tidak diatur | ⚠️ **Perlu keputusan** |

---

## 6. Aset yang Perlu Dipindahkan

Dari `D:\Q4 Planning\design\assets\` dan `design\` ke `assets/` Flutter:
- [ ] Gambar produk Mall (`assets/mall/prod_*.png`), poster (`poster_*.webp`), ikon kategori (`*.svg`), logo
- [ ] Video produk (`*.webm`) untuk galeri video. Format perlu dicek, karena `.webm` tidak didukung di iOS.
- [ ] Foto cabang garage (`nine-garage-*.webp`)
- [ ] Gambar dashcam, peta GPS, dan banner leaderboard

---

## 7. Urutan Pengerjaan yang Disarankan

1. **Fondasi & kepatuhan**
   - Lengkapi token desain (4.2) dan ganti warna hardcode
   - Pindahkan hub aksesoris ke fitur `accessories`
   - Pakai `ErrorSanitizer` di semua repository
2. **Lengkapi layar yang baru sebagian** (Bagian 2), sambil memindahkan data hardcode ke BLoC
3. **Auth:** Register, Lupa Password, Login lengkap
4. **Mall:** Kategori, PDP, Pembayaran QRIS/SSE, Daftar Pesanan lengkap
5. **Garage:** Daftar SPK, modal detail, tanda tangan E-SPK
6. **IoT:** fitur `gps` dan `dashcam` (domain → data → presentation), pairing, hero Home
7. **Profil:** E-Warranty, Kesehatan, Invoice, Keluarga
8. **Home:** pencarian global, home kosong, DriveClub

Setiap modul dianggap selesai bila:
- `flutter analyze` → No issues found
- `flutter test` → 100% lulus
- matriks pengujian Agents §3 terpenuhi
