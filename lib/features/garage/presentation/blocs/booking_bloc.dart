import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/utils/input_validators.dart';
import '../../data/datasources/garage_sse_datasource.dart';
import '../../domain/entities/booking_entity.dart';
import '../../domain/entities/booking_variant_item_entity.dart';
import '../../domain/entities/package_entity.dart';
import '../../domain/entities/service_entity.dart';
import '../../domain/entities/variant_entity.dart';
import '../../domain/entities/voucher_entity.dart';
import '../../domain/entities/workshop_entity.dart';
import '../../domain/usecases/cancel_preview_booking_usecase.dart';
import '../../domain/usecases/claim_voucher_usecase.dart';
import '../../domain/usecases/get_availability_usecase.dart';
import '../../domain/usecases/get_booking_by_ticket_usecase.dart';
import '../../domain/usecases/get_packages_usecase.dart';
import '../../domain/usecases/get_services_usecase.dart';
import '../../domain/usecases/get_variants_usecase.dart';
import '../../domain/usecases/get_vouchers_usecase.dart';
import '../../domain/usecases/get_workshops_usecase.dart';
import '../../domain/usecases/preview_booking_usecase.dart';
import '../../domain/usecases/search_regencies_usecase.dart';
import '../../domain/usecases/submit_booking_usecase.dart';
import '../../domain/usecases/update_booking_usecase.dart';
import '../../domain/usecases/validate_voucher_usecase.dart';
import '../../domain/utils/duration_calculator.dart';
import '../../domain/utils/package_notes_builder.dart';
import '../../domain/utils/slot_calculator.dart';
import 'booking_event.dart';
import 'booking_state.dart';

class BookingBloc extends Bloc<BookingEvent, BookingState> {
  final GetWorkshopsUseCase getWorkshopsUseCase;
  final GetServicesUseCase getServicesUseCase;
  final GetPackagesUseCase getPackagesUseCase;
  final GetVariantsUseCase getVariantsUseCase;
  final SearchRegenciesUseCase searchRegenciesUseCase;
  final GetAvailabilityUseCase getAvailabilityUseCase;
  final PreviewBookingUseCase previewBookingUseCase;
  final CancelPreviewBookingUseCase cancelPreviewBookingUseCase;
  final GetVouchersUseCase getVouchersUseCase;
  final ClaimVoucherUseCase claimVoucherUseCase;
  final ValidateVoucherUseCase validateVoucherUseCase;
  final SubmitBookingUseCase submitBookingUseCase;
  final UpdateBookingUseCase updateBookingUseCase;
  final GetBookingByTicketUseCase getBookingByTicketUseCase;
  final IGarageSseDataSource sseDataSource;

  /// Voucher on the booking being edited. The detail response has only its code and
  /// a PATCH without `voucher_id` removes it, so it is applied again on review.
  String? _bookedVoucherCode;

  Timer? _reviewTimer;
  StreamSubscription<BookingSseEvent>? _sseSubscription;

  BookingBloc({
    required this.getWorkshopsUseCase,
    required this.getServicesUseCase,
    required this.getPackagesUseCase,
    required this.getVariantsUseCase,
    required this.searchRegenciesUseCase,
    required this.getAvailabilityUseCase,
    required this.previewBookingUseCase,
    required this.cancelPreviewBookingUseCase,
    required this.getVouchersUseCase,
    required this.claimVoucherUseCase,
    required this.validateVoucherUseCase,
    required this.submitBookingUseCase,
    required this.updateBookingUseCase,
    required this.getBookingByTicketUseCase,
    required this.sseDataSource,
  }) : super(const BookingState()) {
    on<InitBookingEvent>(_onInit);
    on<GoToStepEvent>(_onGoToStep);
    on<NextStepEvent>(_onNextStep);
    on<PrevStepEvent>(_onPrevStep);
    on<UpdateContactEvent>(_onUpdateContact);
    on<SearchRegencyEvent>(_onSearchRegency);
    on<SelectRegencyEvent>(_onSelectRegency);
    on<UpdateVehicleEvent>(_onUpdateVehicle);
    on<ToggleServiceSelectionEvent>(_onToggleService);
    on<TogglePackageSelectionEvent>(_onTogglePackage);
    on<ToggleVariantSelectionEvent>(_onToggleVariant);
    on<SelectPackageChildEvent>(_onSelectPackageChild);
    on<TogglePackageAddonEvent>(_onTogglePackageAddon);
    on<SelectVariantChildEvent>(_onSelectVariantChild);
    on<ToggleApplyDiscountEvent>(_onToggleApplyDiscount);
    on<SelectWorkshopEvent>(_onSelectWorkshop);
    on<SelectDateEvent>(_onSelectDate);
    on<SelectTimeSlotEvent>(_onSelectTimeSlot);
    on<ApplyVoucherEvent>(_onApplyVoucher);
    on<ApplyVoucherCodeEvent>(_onApplyVoucherCode);
    on<RemoveVoucherEvent>(_onRemoveVoucher);
    on<TickReviewTimerEvent>(_onTickReviewTimer);
    on<SubmitBookingEvent>(_onSubmitBooking);
    on<LoadBookingForEditEvent>(_onLoadBookingForEdit);
    on<BookingSseUpdateReceivedEvent>(_onSseUpdateReceived);
  }

  @override
  Future<void> close() {
    // Leaving the review step without submitting frees the held slot for others.
    if (state.currentStep == 5 &&
        state.submissionStatus != BookingSubmissionStatus.success) {
      unawaited(_releaseCurrentPreviewLock());
    }
    _reviewTimer?.cancel();
    _sseSubscription?.cancel();
    sseDataSource.unsubscribe();
    return super.close();
  }

  void _startReviewTimer() {
    _reviewTimer?.cancel();
    _reviewTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isClosed) {
        add(TickReviewTimerEvent());
      }
    });
  }

  void _stopReviewTimer() {
    _reviewTimer?.cancel();
    _reviewTimer = null;
  }

  Future<void> _onInit(InitBookingEvent event, Emitter<BookingState> emit) async {
    emit(state.copyWith(
      isLoading: true,
      clearError: true,
      customerName: event.customerName,
      customerPhone: switch (event.customerPhone) {
        final phone? => InputValidators.withoutCountryPrefix(phone),
        null => null,
      },
      customerEmail: event.customerEmail,
    ));

    final workshopsResult = await getWorkshopsUseCase(const NoParams());
    final workshops = workshopsResult.fold((_) => const <WorkshopEntity>[], (w) => w);
    if (workshopsResult.isLeft) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: workshopsResult.fold((f) => f.message, (_) => null),
      ));
      return;
    }

    emit(state.copyWith(
      workshops: workshops,
      selectedWorkshop: workshops.firstOrNull,
      selectedDate: DateTime.now().add(const Duration(days: 1)),
    ));
    await _loadCatalog(emit);
    emit(state.copyWith(isLoading: false));

    final preselected =
        state.availablePackages.where((p) => p.id == event.packageId).firstOrNull;
    if (preselected != null) {
      add(TogglePackageSelectionEvent(preselected));
    }
    final variantId = event.variantId;
    if (variantId != null) {
      final variant = state.availableVariants.where((v) => v.owns(variantId)).firstOrNull;
      if (variant != null && variant.isInStock) {
        final service =
            variant.installServiceFor(vehicleType: state.vehicleType, isEv: state.isEv);
        add(ToggleVariantSelectionEvent(variant: variant, withInstallation: service != null));
        final child = variant.children.where((c) => c.id == variantId).firstOrNull;
        if (child != null && child.isInStock) {
          add(SelectVariantChildEvent(parent: variant, child: child));
        }
      }
    }
    if (state.selectedWorkshop != null) {
      add(SelectDateEvent(state.selectedDate!));
    }
  }

  /// Loads services, packages and products for the current vehicle and branch.
  Future<void> _loadCatalog(Emitter<BookingState> emit) async {
    final vehicleType = state.vehicleType;
    final isEv = state.isEv;
    final workshopId = state.selectedWorkshop?.id;
    emit(state.copyWith(isCatalogLoading: true));

    final (servicesResult, packagesResult, variantsResult) = await (
      getServicesUseCase(GetServicesParams(vehicleType: vehicleType)),
      getPackagesUseCase(GetPackagesParams(
        vehicleType: vehicleType,
        isEv: isEv,
        workshopId: workshopId,
      )),
      getVariantsUseCase(GetVariantsParams(
        vehicleType: vehicleType,
        isEv: isEv,
        workshopId: workshopId,
        limit: 200,
      )),
    ).wait;

    // The customer switched vehicle or branch meanwhile; the newer load wins.
    if (vehicleType != state.vehicleType ||
        isEv != state.isEv ||
        workshopId != state.selectedWorkshop?.id) {
      return;
    }
    final failure = servicesResult.fold<Failure?>((f) => f, (_) => null) ??
        packagesResult.fold<Failure?>((f) => f, (_) => null) ??
        variantsResult.fold<Failure?>((f) => f, (_) => null);
    emit(state.copyWith(
      isCatalogLoading: false,
      availableServices: servicesResult.fold((_) => const <ServiceEntity>[], (s) => s),
      availablePackages: packagesResult.fold((_) => const <PackageEntity>[], (p) => p),
      availableVariants: variantsResult.fold((_) => const <VariantEntity>[], (v) => v),
      errorMessage: failure == null ? null : 'Sebagian katalog bengkel gagal dimuat. ${failure.message}',
    ));
  }

  Future<void> _onGoToStep(GoToStepEvent event, Emitter<BookingState> emit) async {
    final target = event.step;
    if (target < 1 || target > 5 || target == state.currentStep || state.isLockingSlot) return;

    if (target > state.currentStep) {
      for (var step = state.currentStep; step < target; step++) {
        if (!state.canProceed(step)) {
          emit(state.copyWith(currentStep: step, clearError: true));
          _emitStepErrors(step, emit);
          return;
        }
      }
      if (target == 5) {
        emit(state.copyWith(currentStep: 4, clearError: true));
        await _lockSlotAndReview(emit);
        return;
      }
    } else if (state.currentStep == 5) {
      await _releaseCurrentPreviewLock();
    }
    await _openStep(target, emit);
  }

  Future<void> _openStep(int step, Emitter<BookingState> emit) async {
    final forward = step > state.currentStep;
    emit(state.copyWith(currentStep: step, showErrorsForStep: 0, clearError: true));
    if (step != 4 || !forward || state.timeSlots.isEmpty) return;

    // The chosen items decide how many technicians and days the slot needs.
    if (state.workingHours.length < _daysToLoad) {
      await _fetchAvailability(state.selectedWorkshop!.id, state.selectedDate!, emit, silent: true);
    } else {
      _keepOrPickHour(emit, autoPick: true);
    }
  }

  int get _daysToLoad => DurationCalculator.daysToLoad(
        minutes: state.estimatedMinutes,
        hasBiled: state.hasBiledService,
      );

  void _emitStepErrors(int step, Emitter<BookingState> emit) {
    // Cleared first so repeating the same mistake shows the message again.
    emit(state.copyWith(clearError: true));
    emit(state.copyWith(
      showErrorsForStep: step,
      errorMessage: state.fieldErrors(step).values.firstOrNull,
    ));
  }

  Future<void> _onNextStep(NextStepEvent event, Emitter<BookingState> emit) async {
    if (state.currentStep >= 5 || state.isLockingSlot) return;
    if (!state.canProceed(state.currentStep)) {
      _emitStepErrors(state.currentStep, emit);
      return;
    }

    if (state.currentStep == 4) {
      await _lockSlotAndReview(emit);
      return;
    }

    await _openStep(state.currentStep + 1, emit);
  }

  /// Holds the slot for 3 minutes on the backend, then opens the review step.
  Future<void> _lockSlotAndReview(Emitter<BookingState> emit) async {
    final workshop = state.selectedWorkshop!;
    final date = state.selectedDate!;
    final hour = state.selectedHour!;
    final dateStr = DateTimeUtils.formatForApi(date);
    emit(state.copyWith(isLockingSlot: true, clearError: true));

    final lockResult = await previewBookingUseCase(PreviewBookingParams(
      workshopId: workshop.id,
      bookingDate: dateStr,
      hour: hour,
      customerPhone: InputValidators.normalizePhoneForBackend(state.customerPhone),
      customerEmail: state.customerEmail.trim().isNotEmpty ? state.customerEmail.trim() : null,
      serviceIds: state.selectedServices.map((s) => s.id).toList(),
      packageIds: state.selectedPackages.map((p) => p.id).toList(),
      variantItems: state.selectedVariants,
      addonItems: state.addonItems,
      isEv: state.isEv,
    ));

    final failure = lockResult.fold<Failure?>((f) => f, (_) => null);
    if (failure != null) {
      if (failure.code == 409) {
        emit(state.copyWith(clearSelectedHour: true));
        await _fetchAvailability(workshop.id, date, emit, autoPick: false);
      }
      emit(state.copyWith(
        isLockingSlot: false,
        errorMessage: failure.code == 409
            ? 'Jadwal ini baru saja dipesan atau sedang dipilih pelanggan lain. Silakan pilih jam lain.'
            : failure.message,
      ));
      return;
    }

    final vouchersResult = await getVouchersUseCase(GetVouchersParams(
      workshopId: workshop.id,
      date: dateStr,
      time: hour,
    ));
    emit(state.copyWith(
      isLockingSlot: false,
      currentStep: 5,
      showErrorsForStep: 0,
      reviewSecondsRemaining: 180,
      availableVouchers: vouchersResult.fold((_) => <VoucherEntity>[], (v) => v),
      clearError: true,
    ));
    _startReviewTimer();

    final bookedCode = _bookedVoucherCode;
    if (bookedCode != null && bookedCode.isNotEmpty && state.appliedVoucher == null) {
      _bookedVoucherCode = null;
      add(ApplyVoucherCodeEvent(bookedCode));
    }
  }

  Future<void> _onPrevStep(PrevStepEvent event, Emitter<BookingState> emit) async {
    if (state.currentStep > 1 && !state.isLockingSlot) {
      if (state.currentStep == 5) {
        await _releaseCurrentPreviewLock();
      }
      emit(state.copyWith(
        currentStep: state.currentStep - 1,
        showErrorsForStep: 0,
        clearError: true,
      ));
    }
  }

  Future<void> _releaseCurrentPreviewLock() async {
    _stopReviewTimer();
    if (state.selectedWorkshop != null &&
        state.selectedDate != null &&
        state.selectedHour != null) {
      await cancelPreviewBookingUseCase(CancelPreviewParams(
        workshopId: state.selectedWorkshop!.id,
        bookingDate: DateTimeUtils.formatForApi(state.selectedDate!),
        hour: state.selectedHour!,
        customerPhone: InputValidators.normalizePhoneForBackend(state.customerPhone),
        customerEmail: state.customerEmail.trim().isNotEmpty ? state.customerEmail.trim() : null,
      ));
    }
  }

  void _onTickReviewTimer(TickReviewTimerEvent event, Emitter<BookingState> emit) {
    if (state.currentStep != 5) {
      _stopReviewTimer();
      return;
    }
    if (state.reviewSecondsRemaining <= 1) {
      _stopReviewTimer();
      emit(state.copyWith(
        currentStep: 4,
        reviewSecondsRemaining: 0,
        clearSelectedHour: true,
        errorMessage: 'Waktu penahanan slot (3 menit) telah habis. Silakan pilih kembali jam kedatangan Anda.',
      ));
      if (state.selectedDate != null) {
        add(SelectDateEvent(state.selectedDate!));
      }
    } else {
      emit(state.copyWith(reviewSecondsRemaining: state.reviewSecondsRemaining - 1));
    }
  }

  void _onUpdateContact(UpdateContactEvent event, Emitter<BookingState> emit) {
    emit(state.copyWith(
      customerName: event.name ?? state.customerName,
      customerPhone: event.phone ?? state.customerPhone,
      customerEmail: event.email ?? state.customerEmail,
      custAddress: event.address ?? state.custAddress,
      referralSource: event.referralSource ?? state.referralSource,
      hasVisited: event.hasVisited ?? state.hasVisited,
      notes: event.notes ?? state.notes,
      clearError: true,
    ));
  }

  Future<void> _onSearchRegency(SearchRegencyEvent event, Emitter<BookingState> emit) async {
    if (event.query.trim().length < 2) {
      emit(state.copyWith(regencyResults: const []));
      return;
    }
    final result = await searchRegenciesUseCase(event.query);
    result.fold(
      (_) => emit(state.copyWith(regencyResults: const [])),
      (list) => emit(state.copyWith(regencyResults: list)),
    );
  }

  void _onSelectRegency(SelectRegencyEvent event, Emitter<BookingState> emit) {
    emit(state.copyWith(
      cityId: event.regency.id,
      cityName: event.regency.name,
      regencyResults: const [],
      clearError: true,
    ));
  }

  Future<void> _onUpdateVehicle(UpdateVehicleEvent event, Emitter<BookingState> emit) async {
    final typeChanged = event.vehicleType != null && event.vehicleType != state.vehicleType;
    final evChanged = event.isEv != null && event.isEv != state.isEv;

    emit(state.copyWith(
      vehicleType: event.vehicleType ?? state.vehicleType,
      isEv: event.isEv ?? state.isEv,
      vehicleModel: event.model ?? state.vehicleModel,
      vehiclePlat: event.plat ?? state.vehiclePlat,
      vehicleColor: event.color ?? state.vehicleColor,
      clearError: true,
    ));

    if (typeChanged || evChanged) {
      // Prices and compatible items differ per vehicle, so start the selection over.
      emit(state.copyWith(
        selectedServices: const [],
        selectedPackages: const [],
        selectedVariants: const [],
        selectedPackageChildren: const {},
        selectedAddonIds: const {},
        clearVoucher: true,
      ));
      await _loadCatalog(emit);
    }
  }

  void _onToggleService(ToggleServiceSelectionEvent event, Emitter<BookingState> emit) {
    final current = List.of(state.selectedServices);
    if (current.any((s) => s.id == event.service.id)) {
      current.removeWhere((s) => s.id == event.service.id);
    } else {
      current.add(event.service);
    }
    emit(state.copyWith(selectedServices: current, clearVoucher: true, clearError: true));
  }

  void _onTogglePackage(TogglePackageSelectionEvent event, Emitter<BookingState> emit) {
    final package = event.package;
    final packages = List.of(state.selectedPackages);
    final children = Map<int, Map<int, int>>.from(state.selectedPackageChildren);
    final variants = List.of(state.selectedVariants);
    final addons = Map.of(state.selectedAddonIds);

    if (packages.any((p) => p.id == package.id)) {
      packages.removeWhere((p) => p.id == package.id);
      children.remove(package.id);
      addons.remove(package.id);
      variants.removeWhere((v) => v.packageId == package.id);
    } else {
      packages.add(package);
      // Start from the first option that is in stock, shown right on the card.
      for (final slot in package.choiceSlots) {
        final option = slot.variant.children.where((c) => c.isInStock).firstOrNull;
        if (option == null) continue;
        (children[package.id] ??= {})[slot.variantId] = option.id;
        variants.add(_packageChildItem(package.id, slot, option));
      }
    }
    emit(state.copyWith(
      selectedPackages: packages,
      selectedPackageChildren: children,
      selectedVariants: variants,
      selectedAddonIds: addons,
      clearVoucher: true,
      clearError: true,
    ));
  }

  void _onTogglePackageAddon(TogglePackageAddonEvent event, Emitter<BookingState> emit) {
    final package = state.selectedPackages.where((p) => p.id == event.packageId).firstOrNull;
    final addon = package?.addons.where((a) => a.id == event.addonId).firstOrNull;
    if (addon == null) return;

    final ids = {...?state.selectedAddonIds[event.packageId]};
    if (!ids.remove(addon.id)) {
      if (!addon.isInStock) return;
      ids.add(addon.id);
    }
    emit(state.copyWith(
      selectedAddonIds: {...state.selectedAddonIds, event.packageId: ids},
      clearVoucher: true,
      clearError: true,
    ));
  }

  BookingVariantItemEntity _packageChildItem(
    int packageId,
    PackageVariantSlotEntity? slot,
    VariantEntity child,
  ) =>
      BookingVariantItemEntity(
        variantId: child.id,
        qty: slot?.qty ?? 1,
        packageId: packageId,
        variantName: child.name,
      );

  void _onToggleVariant(ToggleVariantSelectionEvent event, Emitter<BookingState> emit) {
    final variant = event.variant;
    final current = List.of(state.selectedVariants);
    final index = _standaloneIndex(current, variant);

    if (index == -1) {
      final child = variant.children.where((c) => c.isInStock).firstOrNull;
      current.add(_standaloneItem(variant, child, event.withInstallation));
    } else if (current[index].withInstallation != event.withInstallation) {
      final child =
          variant.children.where((c) => c.id == current[index].variantId).firstOrNull;
      current[index] = _standaloneItem(variant, child, event.withInstallation);
    } else {
      current.removeAt(index);
    }
    emit(state.copyWith(selectedVariants: current, clearVoucher: true, clearError: true));
  }

  void _onSelectVariantChild(SelectVariantChildEvent event, Emitter<BookingState> emit) {
    final current = List.of(state.selectedVariants);
    final index = _standaloneIndex(current, event.parent);
    if (index == -1) return;
    current[index] =
        _standaloneItem(event.parent, event.child, current[index].withInstallation);
    emit(state.copyWith(selectedVariants: current, clearVoucher: true, clearError: true));
  }

  int _standaloneIndex(List<BookingVariantItemEntity> items, VariantEntity variant) =>
      items.indexWhere((v) => v.packageId == null && variant.owns(v.variantId));

  BookingVariantItemEntity _standaloneItem(
    VariantEntity variant,
    VariantEntity? child,
    bool withInstallation,
  ) {
    final source = child != null && child.requiredServices.isNotEmpty ? child : variant;
    final service = withInstallation
        ? source.installServiceFor(vehicleType: state.vehicleType, isEv: state.isEv)
        : null;
    final priced = child != null && child.price > 0 ? child : variant;
    return BookingVariantItemEntity(
      variantId: child?.id ?? variant.id,
      withInstallation: withInstallation,
      serviceId: service?.serviceId,
      servicePrice: withInstallation ? service?.servicePrice ?? variant.installationPrice : 0,
      serviceDiscPrice:
          withInstallation ? service?.serviceDiscPrice ?? variant.installationPricePromo : 0,
      serviceName: service?.serviceName,
      variantName: child == null ? variant.name : '${variant.name} – ${child.displayName}',
      price: priced.price,
      discPrice: priced.discPrice,
    );
  }

  void _onSelectPackageChild(SelectPackageChildEvent event, Emitter<BookingState> emit) {
    final slot = state.selectedPackages
        .where((p) => p.id == event.packageId)
        .expand((p) => p.variantSlots)
        .where((s) => s.variantId == event.parentVariantId)
        .firstOrNull;
    final parent = slot?.variant ??
        state.availableVariants.where((v) => v.id == event.parentVariantId).firstOrNull;
    final previousId = state.selectedPackageChildren[event.packageId]?[event.parentVariantId];
    final children = {
      ...state.selectedPackageChildren,
      event.packageId: {
        ...?state.selectedPackageChildren[event.packageId],
        event.parentVariantId: event.childVariantId,
      },
    };

    final child = parent?.children.where((c) => c.id == event.childVariantId).firstOrNull;
    final variants = [
      for (final v in state.selectedVariants)
        if (v.packageId != event.packageId ||
            (v.variantId != event.parentVariantId &&
                v.variantId != previousId &&
                !(parent?.owns(v.variantId) ?? false)))
          v,
      if (child != null)
        _packageChildItem(event.packageId, slot, child)
      else
        BookingVariantItemEntity(variantId: event.childVariantId, packageId: event.packageId),
    ];

    emit(state.copyWith(
      selectedPackageChildren: children,
      selectedVariants: variants,
      clearVoucher: true,
      clearError: true,
    ));
  }

  void _onToggleApplyDiscount(ToggleApplyDiscountEvent event, Emitter<BookingState> emit) {
    emit(state.copyWith(
      applyDiscount: event.applyDiscount,
      clearVoucher: true,
      clearError: true,
    ));
  }

  Future<void> _onSelectWorkshop(SelectWorkshopEvent event, Emitter<BookingState> emit) async {
    emit(state.copyWith(
      selectedWorkshop: event.workshop,
      clearSelectedHour: true,
      clearError: true,
    ));

    // Availability first: it is what the customer is looking at on this step.
    if (state.selectedDate != null) {
      await _fetchAvailability(event.workshop.id, state.selectedDate!, emit);
      _subscribeSse(event.workshop.id, DateTimeUtils.formatForApi(state.selectedDate!));
    }
    // Stock differs per branch.
    await _loadCatalog(emit);
  }

  Future<void> _onSelectDate(SelectDateEvent event, Emitter<BookingState> emit) async {
    emit(state.copyWith(selectedDate: event.date, clearSelectedHour: true, clearError: true));
    _emitEndDate(emit);

    final workshop = state.selectedWorkshop;
    if (workshop != null) {
      await _fetchAvailability(workshop.id, event.date, emit);
      _subscribeSse(workshop.id, DateTimeUtils.formatForApi(event.date));
    }
  }

  void _emitEndDate(Emitter<BookingState> emit) {
    final rollover = DurationCalculator.calculateEndDate(
      startDateStr: DateTimeUtils.formatForApi(state.selectedDate!),
      totalEstimatedMinutes: state.estimatedMinutes,
      startHourStr: state.selectedHour,
      hasBiled: state.hasBiledService,
      workingHours: state.workingHours,
    );
    emit(state.copyWith(endDate: rollover.endDate, isMultiDay: rollover.isMultiDay));
  }

  void _subscribeSse(int workshopId, String bookingDate) {
    _sseSubscription?.cancel();
    _sseSubscription = sseDataSource.subscribeToUpdates(
      workshopId: workshopId,
      bookingDate: bookingDate,
    ).listen((_) {
      if (!isClosed) {
        add(BookingSseUpdateReceivedEvent());
      }
    });
  }

  Future<void> _onSseUpdateReceived(
    BookingSseUpdateReceivedEvent event,
    Emitter<BookingState> emit,
  ) async {
    if (state.selectedWorkshop != null && state.selectedDate != null) {
      await _fetchAvailability(
        state.selectedWorkshop!.id,
        state.selectedDate!,
        emit,
        autoPick: false,
        silent: true,
      );
    }
  }

  Future<void> _fetchAvailability(
    int workshopId,
    DateTime date,
    Emitter<BookingState> emit, {
    bool autoPick = true,
    bool silent = false,
  }) async {
    if (!silent) emit(state.copyWith(isLoadingSlots: true));
    final dateStr = DateTimeUtils.formatForApi(date);
    final days = _daysToLoad;
    final result = await getAvailabilityUseCase(GetAvailabilityParams(
      workshopId: workshopId,
      bookingDate: dateStr,
      endDate: days > 1
          ? DateTimeUtils.formatForApi(DateTime(date.year, date.month, date.day + days - 1))
          : null,
      excludeTicket: state.isEditing ? state.editingTicket : null,
    ));

    // A newer branch or date was chosen while this request was running.
    if (workshopId != state.selectedWorkshop?.id || date != state.selectedDate) return;

    result.fold(
      (failure) => emit(silent
          ? state
          : state.copyWith(
              isLoadingSlots: false,
              timeSlots: const [],
              errorMessage: failure.message,
            )),
      (slots) {
        emit(state.copyWith(
          isLoadingSlots: false,
          timeSlots: [for (final s in slots) if (s.date == null || s.date == dateStr) s],
          workingHours: DurationCalculator.workingHoursOf(slots),
        ));
        _keepOrPickHour(emit, autoPick: autoPick);
      },
    );
  }

  /// Keeps the chosen hour while it still fits, otherwise clears it or picks the
  /// first one that does. On the review step the slot is held by this customer
  /// and shows up as taken, so the choice must stay untouched there.
  void _keepOrPickHour(Emitter<BookingState> emit, {required bool autoPick}) {
    if (state.currentStep == 5 || state.isLockingSlot) return;
    final hour = state.selectedHour;
    if (hour == null || !_fits(hour)) {
      final next =
          autoPick ? state.timeSlots.where((s) => _fits(s.hour)).firstOrNull?.hour : null;
      emit(state.copyWith(
        selectedHour: next,
        clearSelectedHour: next == null,
        clearSlotConflict: true,
      ));
    }
    if (state.selectedDate != null) _emitEndDate(emit);
  }

  bool _fits(String hour) => _validateHour(hour).isValid;

  SlotValidationResult _validateHour(String hour) => SlotCalculator.validateConsecutiveSlots(
        startHour: hour,
        availability: state.timeSlots,
        totalMinutes: state.estimatedMinutes,
        techniciansNeeded: state.requiredTechnicians,
      );

  void _onSelectTimeSlot(SelectTimeSlotEvent event, Emitter<BookingState> emit) {
    final validation = _validateHour(event.hour);
    if (!validation.isValid) {
      emit(state.copyWith(clearError: true));
      emit(state.copyWith(
        slotConflict: validation,
        errorMessage: 'Teknisi pada pukul ${event.hour} tidak mencukupi. Silakan pilih jam lain.',
      ));
      return;
    }

    emit(state.copyWith(
      selectedHour: event.hour,
      clearSlotConflict: true,
      clearError: true,
    ));
    _emitEndDate(emit);
  }

  Future<void> _onApplyVoucher(ApplyVoucherEvent event, Emitter<BookingState> emit) async {
    if (state.selectedWorkshop == null ||
        state.selectedDate == null ||
        state.selectedHour == null) {
      return;
    }

    emit(state.copyWith(isValidatingVoucher: true, clearError: true));
    final result = await validateVoucherUseCase(ValidateVoucherParams(
      voucherId: event.voucher.id,
      vehicleType: state.vehicleType,
      bookingDate: DateTimeUtils.formatForApi(state.selectedDate!),
      hour: state.selectedHour!,
      isEv: state.isEv,
      workshopId: state.selectedWorkshop!.id,
      serviceIds: state.selectedServices.map((s) => s.id).toList(),
      packageIds: state.selectedPackages.map((p) => p.id).toList(),
      variantItems: state.selectedVariants,
      addonItems: state.addonItems,
    ));

    result.fold(
      (failure) => emit(state.copyWith(
        isValidatingVoucher: false,
        errorMessage: failure.message,
      )),
      (validation) {
        if (validation.valid) {
          emit(state.copyWith(
            isValidatingVoucher: false,
            appliedVoucher: event.voucher,
            voucherDiscount: validation.discountAmount,
          ));
        } else {
          emit(state.copyWith(
            isValidatingVoucher: false,
            errorMessage: validation.reason?.isNotEmpty == true
                ? validation.reason
                : 'Voucher "${event.voucher.code}" tidak memenuhi syarat untuk layanan yang dipilih.',
          ));
        }
      },
    );
  }

  Future<void> _onApplyVoucherCode(ApplyVoucherCodeEvent event, Emitter<BookingState> emit) async {
    final code = event.code.trim().toUpperCase();
    if (code.isEmpty || state.isValidatingVoucher) return;

    final known =
        state.availableVouchers.where((v) => v.code.toUpperCase() == code).firstOrNull;
    if (known != null) {
      await _onApplyVoucher(ApplyVoucherEvent(known), emit);
      return;
    }

    // Private vouchers are not listed; they are claimed with their code first.
    emit(state.copyWith(isValidatingVoucher: true, clearError: true));
    final result = await claimVoucherUseCase(code);
    final claimed = result.fold<VoucherEntity?>((_) => null, (v) => v);
    emit(state.copyWith(
      isValidatingVoucher: false,
      availableVouchers: claimed == null ? null : [...state.availableVouchers, claimed],
      errorMessage: result.fold((f) => f.message, (_) => null),
    ));
    if (claimed != null) await _onApplyVoucher(ApplyVoucherEvent(claimed), emit);
  }

  void _onRemoveVoucher(RemoveVoucherEvent event, Emitter<BookingState> emit) {
    emit(state.copyWith(clearVoucher: true, clearError: true));
  }

  Future<void> _onLoadBookingForEdit(
    LoadBookingForEditEvent event,
    Emitter<BookingState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final (bookingResult, workshopsResult) = await (
      getBookingByTicketUseCase(event.ticket),
      getWorkshopsUseCase(const NoParams()),
    ).wait;

    final failure = bookingResult.fold<Failure?>((f) => f, (_) => null) ??
        workshopsResult.fold<Failure?>((f) => f, (_) => null);
    final booking = bookingResult.fold<BookingEntity?>((_) => null, (b) => b);
    if (failure != null || booking == null) {
      emit(state.copyWith(isLoading: false, errorMessage: failure?.message));
      return;
    }

    final workshops = workshopsResult.fold((_) => const <WorkshopEntity>[], (w) => w);
    final date = DateTime.tryParse(booking.bookingDate);
    emit(state.copyWith(
      isEditing: true,
      editingTicket: event.ticket,
      workshops: workshops,
      selectedWorkshop: workshops.where((w) => w.id == booking.workshopId).firstOrNull,
      customerName: booking.customerName,
      customerPhone: InputValidators.withoutCountryPrefix(booking.customerPhone),
      customerEmail: booking.customerEmail,
      custAddress: booking.custAddress,
      cityId: booking.cityId,
      cityName: booking.cityName,
      referralSource: booking.referralSource,
      hasVisited: booking.hasVisited,
      vehicleType: booking.vehicleType,
      vehicleModel: booking.vehicleModel,
      vehiclePlat: booking.vehiclePlat,
      vehicleColor: booking.vehicleColor,
      isEv: booking.isEv,
      notes: booking.notes,
      selectedDate: date,
      selectedHour: booking.hour,
    ));
    _bookedVoucherCode = booking.voucherCode;
    await _loadCatalog(emit);

    // PATCH replaces every item, so the booked items must be selected again here;
    // otherwise saving a new schedule would silently drop them.
    final services =
        state.availableServices.where((s) => booking.serviceIds.contains(s.id)).toList();
    final packages =
        state.availablePackages.where((p) => booking.packageIds.contains(p.id)).toList();
    final children = <int, Map<int, int>>{};
    final variants = <BookingVariantItemEntity>[];
    var missing = services.length < booking.serviceIds.length ||
        packages.length < booking.packageIds.length;
    for (final item in booking.variantItems) {
      if (item.packageId != null) {
        // The response lists every part of the package; only chosen children are items.
        final package = packages.where((p) => p.id == item.packageId).firstOrNull;
        for (final slot in package?.choiceSlots ?? const <PackageVariantSlotEntity>[]) {
          final child =
              slot.variant.children.where((c) => c.id == item.variantId).firstOrNull;
          if (child == null) continue;
          (children[package!.id] ??= {})[slot.variantId] = child.id;
          variants.add(_packageChildItem(package.id, slot, child));
        }
      } else {
        variants.add(item);
        if (!state.availableVariants.any((v) => v.owns(item.variantId))) missing = true;
      }
    }

    final addons = <int, Set<int>>{};
    for (final item in booking.addonItems) {
      final package = packages
          .where((p) => p.addons.any((a) => a.id == item.itemAddonId))
          .firstOrNull;
      if (package == null) {
        missing = true;
      } else {
        (addons[package.id] ??= {}).add(item.itemAddonId);
      }
    }

    emit(state.copyWith(
      isLoading: false,
      selectedServices: services,
      selectedPackages: packages,
      selectedVariants: variants,
      selectedPackageChildren: children,
      selectedAddonIds: addons,
      currentStep: missing ? 3 : 4,
      errorMessage: missing
          ? 'Sebagian layanan pada booking ini tidak lagi ada di katalog. Periksa kembali pilihan Anda.'
          : null,
    ));

    if (date != null && state.selectedWorkshop != null) {
      await _fetchAvailability(state.selectedWorkshop!.id, date, emit, autoPick: false);
      _subscribeSse(state.selectedWorkshop!.id, DateTimeUtils.formatForApi(date));
    }
  }

  Future<void> _onSubmitBooking(SubmitBookingEvent event, Emitter<BookingState> emit) async {
    if (!state.canProceed(5)) {
      emit(state.copyWith(
        errorMessage: 'Mohon lengkapi seluruh data reservasi sebelum konfirmasi.',
      ));
      return;
    }

    emit(state.copyWith(
      submissionStatus: BookingSubmissionStatus.submitting,
      clearError: true,
    ));

    final bookingDateStr = DateTimeUtils.formatForApi(state.selectedDate!);
    final normalizedPhone = InputValidators.normalizePhoneForBackend(state.customerPhone);

    final packageNotes = PackageNotesBuilder.buildPackageNotes(
      selectedPackages: state.selectedPackages,
      selectedPackageChildren: state.selectedPackageChildren,
      allVariants: state.availableVariants,
    );
    final finalNotes = PackageNotesBuilder.mergeBookingNotes(
      customerNotes: state.notes,
      packageNotes: packageNotes,
    );

    final bookingPayload = BookingEntity(
      customerName: state.customerName.trim(),
      customerPhone: normalizedPhone,
      customerEmail: state.customerEmail.trim(),
      custAddress: state.custAddress.trim(),
      cityId: state.cityId,
      cityName: state.cityName,
      vehicleType: state.vehicleType,
      vehicleModel: state.vehicleModel.trim(),
      vehiclePlat: state.vehiclePlat.trim().toUpperCase(),
      vehicleColor: state.vehicleColor.trim(),
      isEv: state.isEv,
      workshopId: state.selectedWorkshop!.id,
      workshopName: state.selectedWorkshop!.name,
      bookingDate: bookingDateStr,
      endDate: state.endDate ?? bookingDateStr,
      isMultiDay: state.isMultiDay,
      hour: state.selectedHour!,
      hasVisited: state.hasVisited,
      referralSource: state.referralSource,
      purchaseSource: 'online',
      serviceIds: state.selectedServices.map((s) => s.id).toList(),
      packageIds: state.selectedPackages.map((p) => p.id).toList(),
      variantItems: state.selectedVariants,
      addonItems: state.addonItems,
      voucherId: state.appliedVoucher?.id,
      voucherCode: state.appliedVoucher?.code,
      subTotal: state.subTotal,
      discountAmount: state.voucherDiscount,
      totalAmount: state.totalAmount,
      estimatedMinutes: state.estimatedMinutes,
      notes: finalNotes.isNotEmpty ? finalNotes : null,
    );

    final Either<dynamic, BookingEntity> result = state.isEditing && state.editingTicket != null
        ? await updateBookingUseCase(UpdateBookingParams(ticket: state.editingTicket!, booking: bookingPayload))
        : await submitBookingUseCase(bookingPayload);

    result.fold(
      (failure) {
        emit(state.copyWith(
          submissionStatus: BookingSubmissionStatus.failure,
          errorMessage: failure.message,
        ));
      },
      (submitted) {
        _stopReviewTimer();
        emit(state.copyWith(
          submissionStatus: BookingSubmissionStatus.success,
          submittedBooking: submitted,
        ));
      },
    );
  }
}
