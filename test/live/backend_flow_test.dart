@Tags(['live'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/network/api_client.dart';
import 'package:nine_apps/core/network/interceptors/auth_interceptor.dart';
import 'package:nine_apps/core/utils/date_time_utils.dart';
import 'package:nine_apps/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:nine_apps/features/garage/data/datasources/garage_remote_datasource.dart';
import 'package:nine_apps/features/garage/data/datasources/garage_sse_datasource.dart';
import 'package:nine_apps/features/garage/data/repositories/garage_repository_impl.dart';
import 'package:nine_apps/features/garage/domain/entities/variant_entity.dart';
import 'package:nine_apps/features/garage/domain/usecases/cancel_preview_booking_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/claim_voucher_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_availability_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_booking_by_ticket_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_packages_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_services_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_variants_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_vouchers_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/get_workshops_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/preview_booking_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/search_regencies_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/submit_booking_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/update_booking_usecase.dart';
import 'package:nine_apps/features/garage/domain/usecases/validate_voucher_usecase.dart';
import 'package:nine_apps/features/garage/presentation/blocs/booking_bloc.dart';
import 'package:nine_apps/features/garage/presentation/blocs/booking_event.dart';
import 'package:nine_apps/features/garage/presentation/blocs/booking_state.dart';
import 'package:nine_apps/features/mall/data/datasources/mall_remote_datasource.dart';
import 'package:nine_apps/features/mall/data/repositories/mall_repository_impl.dart';
import 'package:nine_apps/features/mall/domain/entities/mall_entities.dart';
import 'package:nine_apps/features/mall/domain/usecases/mall_usecases.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_checkout_bloc.dart';
import 'package:nine_apps/features/profile/data/datasources/customer_account_remote_datasource.dart';
import 'package:nine_apps/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:nine_apps/features/profile/domain/entities/customer_account_entities.dart';

/// Runs the app's own code against a running Garage and Mall backend. It writes
/// bookings and orders, so point it at a test stack, never at production:
///
///     flutter test test/live --dart-define=LIVE_GARAGE=http://localhost:18080/api/v1 \
///       --dart-define=LIVE_MALL=http://localhost:18081/api/v1 \
///       --dart-define=LIVE_PHONE=+62… --dart-define=LIVE_PASSWORD=…
const _garage = String.fromEnvironment('LIVE_GARAGE');
const _mall = String.fromEnvironment('LIVE_MALL');
const _phone = String.fromEnvironment('LIVE_PHONE');
const _password = String.fromEnvironment('LIVE_PASSWORD');

class _NoSse implements IGarageSseDataSource {
  @override
  Stream<BookingSseEvent> subscribeToUpdates({
    required int workshopId,
    required String bookingDate,
  }) =>
      const Stream.empty();

  @override
  void unsubscribe() {}
}

void main() {
  final auth = AuthInterceptor();
  final garageClient = ApiClient.create(customBaseUrl: _garage, sharedAuth: auth);
  final mallClient = ApiClient.create(customBaseUrl: _mall, sharedAuth: auth);
  final garage = GarageRemoteDataSourceImpl(garageClient);
  final garageRepo = GarageRepositoryImpl(garage);
  final mall = MallRemoteDataSourceImpl(mallClient);
  final mallRepo = MallRepositoryImpl(mall);
  final profile = ProfileRemoteDataSourceImpl(garageClient, mallClient);
  final account =
      CustomerAccountRemoteDataSource(garageClient: garageClient, mallClient: mallClient);

  BookingBloc newBooking() => BookingBloc(
        getWorkshopsUseCase: GetWorkshopsUseCase(garageRepo),
        getServicesUseCase: GetServicesUseCase(garageRepo),
        getPackagesUseCase: GetPackagesUseCase(garageRepo),
        getVariantsUseCase: GetVariantsUseCase(garageRepo),
        searchRegenciesUseCase: SearchRegenciesUseCase(garageRepo),
        getAvailabilityUseCase: GetAvailabilityUseCase(garageRepo),
        previewBookingUseCase: PreviewBookingUseCase(garageRepo),
        cancelPreviewBookingUseCase: CancelPreviewBookingUseCase(garageRepo),
        getVouchersUseCase: GetVouchersUseCase(garageRepo),
        claimVoucherUseCase: ClaimVoucherUseCase(garageRepo),
        validateVoucherUseCase: ValidateVoucherUseCase(garageRepo),
        submitBookingUseCase: SubmitBookingUseCase(garageRepo),
        updateBookingUseCase: UpdateBookingUseCase(garageRepo),
        getBookingByTicketUseCase: GetBookingByTicketUseCase(garageRepo),
        sseDataSource: _NoSse(),
      );

  Future<BookingState> until(
    BookingBloc bloc,
    bool Function(BookingState s) done,
    String what,
  ) async {
    if (done(bloc.state)) return bloc.state;
    return bloc.stream.firstWhere(done).timeout(
          const Duration(seconds: 25),
          onTimeout: () => fail('$what: step ${bloc.state.currentStep}, ${bloc.state.errorMessage}'),
        );
  }

  /// Fills steps 1–4 and confirms on step 5, exactly as the screen does.
  Future<BookingState> book({
    required bool Function(BookingState s) pick,
    required void Function(BookingBloc bloc) select,
    required int daysAhead,
    required String vehicleType,
  }) async {
    final bloc = newBooking();
    addTearDown(bloc.close);
    bloc.add(const InitBookingEvent(customerName: 'Uji E2E', customerPhone: _phone));
    await until(bloc, (s) => !s.isLoading && s.timeSlots.isNotEmpty, 'init');
    final regency = (await garage.searchRegencies('tangerang')).first;
    bloc
      ..add(const UpdateContactEvent(address: 'Jl. Uji Coba No. 1', notes: 'Lampu redup'))
      ..add(SelectRegencyEvent(regency))
      ..add(UpdateVehicleEvent(
        vehicleType: vehicleType,
        model: 'Honda Uji',
        plat: 'B 1234 UJI',
        color: 'Hitam',
      ));
    // A new vehicle type reloads the catalog; let that start before waiting for it.
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await until(bloc, (s) => !s.isCatalogLoading && pick(s), 'katalog');
    select(bloc);
    await until(bloc, (s) => s.selectedItemCount > 0, 'pilihan');
    for (var step = 2; step <= 4; step++) {
      bloc.add(NextStepEvent());
      await until(bloc, (s) => s.currentStep == step, 'langkah $step');
    }
    // Earlier runs may have filled a day, so move on to the next one with room.
    for (var day = daysAhead; day < daysAhead + 14 && (day == daysAhead || bloc.state.selectedHour == null); day++) {
      final date = DateTime.now().add(Duration(days: day));
      bloc.add(SelectDateEvent(date));
      await until(bloc, (s) => s.selectedDate == date && !s.isLoadingSlots, 'jadwal');
    }
    expect(bloc.state.selectedHour, isNotNull, reason: 'No free slot in two weeks');
    bloc.add(NextStepEvent());
    await until(bloc, (s) => s.currentStep == 5, 'preview');
    final beforeSubmit = bloc.state;
    bloc.add(SubmitBookingEvent());
    await until(bloc, (s) => s.submissionStatus == BookingSubmissionStatus.success, 'submit');
    expect(bloc.state.submittedBooking?.bookingTicket, isNotEmpty);
    return beforeSubmit.copyWith(submittedBooking: bloc.state.submittedBooking);
  }

  group('live backend', skip: _garage.isEmpty || _mall.isEmpty, () {
    setUpAll(() async {
      final token = await AuthRemoteDataSourceImpl(garageClient, mallClient: mallClient)
          .login(phone: _phone, password: _password);
      auth.setToken(token);
    });

    test('booking with a package and its add-on costs what the app showed', () async {
      final shown = await book(
        daysAhead: 6,
        vehicleType: 'car',
        pick: (s) => s.availablePackages.any((p) => p.addonsFor(false).any((a) => a.isInStock)),
        select: (bloc) {
          final package = bloc.state.availablePackages
              .firstWhere((p) => p.addonsFor(false).any((a) => a.isInStock));
          final addon = package.addonsFor(false).firstWhere((a) => a.isInStock);
          bloc
            ..add(TogglePackageSelectionEvent(package))
            ..add(TogglePackageAddonEvent(packageId: package.id, addonId: addon.id));
        },
      );
      expect(shown.addonsSubtotal, greaterThan(0));
      final ticket = shown.submittedBooking!.bookingTicket!;
      final saved = await garage.getBookingByTicket(ticket);
      expect(saved.totalAmount, shown.totalAmount);
      expect(saved.addonItems, hasLength(1));
      expect(saved.hour, shown.selectedHour);
      if (shown.isMultiDay) {
        expect(saved.isMultiDay, isTrue);
        expect(saved.endDate, startsWith(shown.endDate!));
      }

      // Moving it to another day keeps every item.
      final edit = newBooking();
      addTearDown(edit.close);
      edit.add(LoadBookingForEditEvent(ticket));
      await until(edit, (s) => s.isEditing && s.currentStep >= 3 && !s.isLoadingSlots && s.timeSlots.isNotEmpty, 'edit');
      expect(edit.state.errorMessage, isNull);
      expect(edit.state.totalAmount, shown.totalAmount);
      final newDate = DateTime.now().add(const Duration(days: 9));
      edit.add(SelectDateEvent(newDate));
      await until(edit, (s) => s.selectedDate == newDate && s.selectedHour != null && !s.isLoadingSlots, 'jam baru');
      edit.add(NextStepEvent());
      await until(edit, (s) => s.currentStep == 5, 'preview ubah');
      edit.add(SubmitBookingEvent());
      await until(edit, (s) => s.submissionStatus == BookingSubmissionStatus.success, 'ubah');
      final moved = await garage.getBookingByTicket(ticket);
      expect(moved.bookingDate, startsWith(DateTimeUtils.formatForApi(newDate)));
      expect(moved.totalAmount, shown.totalAmount);
      expect(moved.addonItems, hasLength(1));

      final history = await garage.getCustomerBookings();
      expect(history.items.map((b) => b.bookingTicket), contains(ticket));
    });

    test('booking with a service and an installed product', () async {
      bool installable(VariantEntity v) =>
          v.isInStock && v.installServiceFor(vehicleType: 'motorcycle', isEv: false) != null;
      final shown = await book(
        daysAhead: 7,
        vehicleType: 'motorcycle',
        pick: (s) =>
            s.visibleServices.any((x) => x.requiredTechnicians > 0) && s.availableVariants.any(installable),
        select: (bloc) {
          final s = bloc.state;
          bloc
            ..add(ToggleServiceSelectionEvent(
                s.visibleServices.firstWhere((x) => x.requiredTechnicians > 0)))
            ..add(ToggleVariantSelectionEvent(
              variant: s.availableVariants.firstWhere(installable),
              withInstallation: true,
            ));
        },
      );
      final saved = await garage.getBookingByTicket(shown.submittedBooking!.bookingTicket!);
      expect(saved.totalAmount, shown.totalAmount);
      expect(saved.variantItems.single.withInstallation, isTrue);
      expect(saved.serviceIds, hasLength(1));
    });

    test('profile and unknown voucher', () async {
      expect((await profile.updateProfile(name: 'Uji Dua')).name, 'Uji Dua');
      final claim = await garageRepo.claimVoucher('TIDAKADA123');
      expect(claim.isLeft, isTrue);
    });

    test('cart, address, two vouchers, order, payment and cancellation', () async {
      if ((await profile.getAddresses()).isEmpty) {
        final province = (await account.getRegions(RegionLevel.province))
            .firstWhere((r) => r.name == 'BANTEN');
        final regency = (await account.getRegions(RegionLevel.regency, parentId: province.id))
            .firstWhere((r) => r.name.contains('TANGERANG'));
        final district =
            (await account.getRegions(RegionLevel.subdistrict, parentId: regency.id)).first;
        final ward = (await account.getRegions(RegionLevel.ward, parentId: district.id)).first;
        await account.createAddress(AddressDraftEntity(
          provinceId: province.id,
          regencyId: regency.id,
          subdistrictId: district.id,
          wardId: ward.id,
          label: 'Rumah',
          recipientName: 'Uji E2E',
          recipientPhone: '081234567890',
          fullAddress: 'Jl. Uji Coba No. 1',
          postalCode: '15122',
          isPrimary: true,
        ));
      }
      final address = (await profile.getAddresses()).first;

      final cart = MallCartUseCases(mallRepo);
      for (final item in await mall.getCart()) {
        await mall.removeCartItem(item.id);
      }
      final page = await mall.getVariants(
        const MallCatalogQuery(inStockOnly: true, warehouseId: 1, limit: 20),
      );
      final listed = page.items.firstWhere((p) => p.effectivePrice > 100000);
      final product = await mall.getVariantDetail(listed.id, warehouseId: 1);
      final child = product.variants.where((v) => v.stock > 1).firstOrNull;
      final added = await cart.add(CartItemEntity(id: -1, product: product, variant: child));
      expect(added.isRight, isTrue, reason: added.fold((f) => f.message, (_) => ''));
      final line = (await mall.getCart()).single;
      expect(line.variantId, child?.id ?? product.id);
      expect(line.unitPrice, child?.effectivePrice ?? product.effectivePrice);
      await mall.setCartChecked(line.id, isChecked: false);
      expect((await mall.getCart()).single.isSelected, isFalse, reason: 'unchecked lines stay');
      await mall.setCartChecked(line.id, isChecked: true);

      final checkout = MallCheckoutBloc(
        getPaymentMethodsUseCase: GetMallPaymentMethodsUseCase(mallRepo),
        previewOrderUseCase: PreviewMallOrderUseCase(mallRepo),
        createOrderUseCase: CreateMallOrderUseCase(mallRepo),
      );
      addTearDown(checkout.close);
      Future<MallCheckoutState> settled(String what) async {
        bool done(MallCheckoutState s) =>
            !s.isPreviewing &&
            (s.status == MallCheckoutStatus.ready || s.status == MallCheckoutStatus.error);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        final state = done(checkout.state)
            ? checkout.state
            : await checkout.stream.firstWhere(done).timeout(const Duration(seconds: 25));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(checkout.state.errorMessage, isNull, reason: what);
        return state;
      }

      checkout.add(StartMallCheckoutEvent(
        items: await mall.getCart(),
        addressId: address.id,
        warehouseId: 1,
      ));
      await settled('preview');
      final plain = checkout.state.preview!;
      expect(plain.canCheckout, isTrue, reason: '${plain.stockIssues} ${plain.selectedShipping}');
      checkout.add(const ApplyMallVoucherEvent(MallAppliedVoucher('NINEMALL50K')));
      await settled('voucher produk');
      checkout.add(const ApplyMallVoucherEvent(MallAppliedVoucher('ONGKIR20K', isShipping: true)));
      await settled('voucher ongkir');
      final preview = checkout.state.preview!;
      expect(checkout.state.vouchers, hasLength(2));
      expect(preview.productDiscount, 50000);
      expect(preview.grandTotal, lessThan(plain.grandTotal - 50000 + 1));

      checkout.add(const ApplyMallVoucherEvent(MallAppliedVoucher('TIDAKADA')));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (checkout.state.isPreviewing) await checkout.stream.firstWhere((s) => !s.isPreviewing);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(checkout.state.vouchers.map((v) => v.code), ['NINEMALL50K', 'ONGKIR20K']);

      checkout
        ..add(const SelectMallPaymentMethodEvent('bni_va'))
        ..add(const SubmitMallCheckoutEvent());
      final paid = await checkout.stream
          .firstWhere((s) => s.paymentSession != null || s.errorMessage != null)
          .timeout(const Duration(seconds: 28));
      expect(paid.errorMessage, isNull);
      final session = paid.paymentSession!;
      expect(session.hasInstructions, isTrue);
      expect(session.paymentPage?.host, endsWith('midtrans.com'));
      expect(session.amount, preview.grandTotal);
      expect((await mall.getPayment(session.orderNumber)).paymentPage, session.paymentPage);
      expect(await mall.getCart(), isEmpty, reason: 'ordered lines leave the cart');

      Future<String> status() async => (await profile.getOrders())
          .firstWhere((o) => o.orderNumber == session.orderNumber)
          .status;
      expect(await status(), 'pending');
      await account.cancelOrder(session.orderNumber);
      expect(await status(), 'cancelled');
    }, timeout: const Timeout(Duration(minutes: 2)));
  });
}
