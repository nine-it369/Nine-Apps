import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/app.dart';
import 'package:nine_apps/core/di/injection.dart';

void main() {
  group('Master 4-Tab Navigation Shell & Screens Integration Tests', () {
    setUp(() async {
      await sl.reset();
      await configureDependencies();
    });

    testWidgets('MainNavigationShell renders 4 tabs (Home, Aksesoris, Mall, Profile) and navigates seamlessly', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const NineApp());
      await tester.pumpAndSettle();

      // 1. Verify Home Screen V1 Cockpit on initial location
      expect(find.text('Hai, Aditya Pratama'), findsOneWidget);
      expect(find.text('Belanja Suku Cadang'), findsOneWidget);
      expect(find.text('Booking Bengkel'), findsWidgets);
      expect(find.text('AKTIFITAS'), findsOneWidget);
      expect(find.text('LEADERBOARD'), findsOneWidget);
      // Mall API is unreachable in widget tests: no fabricated products (F2-03).
      expect(find.text('PRODUK TERBAIK'), findsNothing);

      // Verify Dock items present
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Aksesoris'), findsOneWidget);
      expect(find.text('Mall'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // 2. Tap Tab: Profile
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Akun'), findsOneWidget);
      expect(find.text('Gaspol terus!'), findsOneWidget);
      expect(find.text('N-COINS'), findsOneWidget);
      expect(find.text('2.450 Poin'), findsOneWidget);
      expect(find.text('VOUCHER'), findsOneWidget);
      expect(find.text('3 Kupon'), findsOneWidget);
      expect(find.text('Edit Profil'), findsOneWidget);
      expect(find.text('Ganti Password'), findsOneWidget);
      expect(find.text('Lingkaran Keluarga Pratama'), findsOneWidget);
      expect(find.text('Nine Care Center 24/7'), findsOneWidget);

      // Navigate to Edit Profil
      await tester.tap(find.text('Edit Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Perbarui identitas akun & kontak utama'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
      await tester.tap(find.byIcon(TablerIcons.chevron_left));
      await tester.pumpAndSettle();

      // Navigate to Ganti Password
      await tester.tap(find.text('Ganti Password'));
      await tester.pumpAndSettle();
      expect(find.text('Keamanan Sandi Akun'), findsOneWidget);
      expect(find.text('Perbarui Password'), findsOneWidget);
      await tester.tap(find.byIcon(TablerIcons.chevron_left));
      await tester.pumpAndSettle();

      // Navigate to Vouchers
      await tester.tap(find.text('3 Kupon'));
      await tester.pumpAndSettle();
      expect(find.text('Kupon Saya'), findsOneWidget);
      expect(find.text('Diskon Rp 100.000 Servis'), findsOneWidget);
      await tester.tap(find.byIcon(TablerIcons.chevron_left));
      await tester.pumpAndSettle();

      // Navigate to N-Coins Loyalty
      await tester.tap(find.text('2.450 Poin'));
      await tester.pumpAndSettle();
      expect(find.text('Nine VIP Pass & N-Coins'), findsOneWidget);
      expect(find.text('RIWAYAT POIN TERBARU'), findsOneWidget);
      await tester.tap(find.byIcon(TablerIcons.chevron_left));
      await tester.pumpAndSettle();

      // 3. Tap Tab: Mall
      await tester.tap(find.text('Mall'));
      await tester.pumpAndSettle();

      expect(find.text('Nine Mall Official Store'), findsOneWidget);
      expect(find.text('100% Suku Cadang Resmi & Garansi Nasional'), findsOneWidget);
      expect(find.text('Lacak Pengiriman Pesanan (AWB)'), findsOneWidget);
      expect(find.text('JELAJAHI PRODUK KAMI'), findsOneWidget);
      // Mall API is unreachable in widget tests: no fabricated flash-sale/voucher cards.
      expect(find.text('Booking Teknisi & Bengkel Resmi'), findsOneWidget);
      expect(find.text('GALERI VIDEO PRODUK'), findsOneWidget);

      // 4. Tap Tab: Aksesoris
      await tester.tap(find.text('Aksesoris'));
      await tester.pumpAndSettle();

      expect(find.text('Aksesoris Terpasang'), findsOneWidget);
      expect(find.text('Nine GPS'), findsOneWidget);
      expect(find.text('Nine Dashcam 4K'), findsOneWidget);
      expect(find.text('SMART LIGHTING IOT'), findsOneWidget);

      // 5. Tap Tab: Home
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      expect(find.text('Hai, Aditya Pratama'), findsOneWidget);
    });
  });
}
