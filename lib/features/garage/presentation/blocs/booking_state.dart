import 'package:equatable/equatable.dart';
import '../../../../core/utils/input_validators.dart';
import '../../domain/entities/booking_addon_item_entity.dart';
import '../../domain/entities/booking_availability_entity.dart';
import '../../domain/entities/booking_entity.dart';
import '../../domain/entities/booking_variant_item_entity.dart';
import '../../domain/entities/package_addon_entity.dart';
import '../../domain/entities/package_entity.dart';
import '../../domain/entities/regency_entity.dart';
import '../../domain/entities/service_entity.dart';
import '../../domain/entities/variant_entity.dart';
import '../../domain/entities/voucher_entity.dart';
import '../../domain/entities/workshop_entity.dart';
import '../../domain/utils/duration_calculator.dart';
import '../../domain/utils/slot_calculator.dart';

enum BookingSubmissionStatus {
  initial,
  submitting,
  success,
  failure,
}

class BookingState extends Equatable {
  final int currentStep; // 1 to 5
  final bool isLoading;
  final bool isCatalogLoading;
  final bool isLoadingSlots;
  final bool isLockingSlot;

  /// Step whose inline field errors are visible (0 = none).
  final int showErrorsForStep;
  final bool isValidatingVoucher;
  final String? errorMessage;

  // Master Data
  final List<WorkshopEntity> workshops;
  final List<ServiceEntity> availableServices;
  final List<PackageEntity> availablePackages;
  final List<VariantEntity> availableVariants;
  final List<RegencyEntity> regencyResults;
  final List<BookingAvailabilityEntity> timeSlots;

  /// Opening hours per date, used to work out when a multi-day job is done.
  final Map<String, WorkingHours> workingHours;
  final List<VoucherEntity> availableVouchers;

  // Step 1: Contact & Address
  final String customerName;
  final String customerPhone;
  final String customerEmail;
  final String custAddress;
  final int cityId;
  final String cityName;
  final String referralSource;
  final bool hasVisited;
  final String notes;

  // Step 2: Vehicle
  final String vehicleType; // 'car' | 'motorcycle'
  final bool isEv;
  final String vehicleModel;
  final String vehiclePlat;
  final String vehicleColor;

  // Step 3: Services, Packages & Standalone Variants
  final List<ServiceEntity> selectedServices;
  final List<PackageEntity> selectedPackages;
  final List<BookingVariantItemEntity> selectedVariants;
  final Map<int, Map<int, int>> selectedPackageChildren; // packageId -> {parentVariantId: childVariantId}
  final Map<int, Set<int>> selectedAddonIds; // packageId -> item_addon_id
  final bool applyDiscount; // Toggle promo discount (review & IG story terms)

  // Step 4: Schedule & Branch
  final WorkshopEntity? selectedWorkshop;
  final DateTime? selectedDate;
  final String? selectedHour;
  final String? endDate;
  final bool isMultiDay;
  final SlotValidationResult? slotConflict;

  // Step 5: Review, Timer & Voucher
  final int reviewSecondsRemaining;
  final VoucherEntity? appliedVoucher;
  final num voucherDiscount;

  // Edit Mode
  final bool isEditing;
  final String? editingTicket;

  // Submission Status
  final BookingSubmissionStatus submissionStatus;
  final BookingEntity? submittedBooking;

  const BookingState({
    this.currentStep = 1,
    this.isLoading = false,
    this.isCatalogLoading = false,
    this.isLoadingSlots = false,
    this.isLockingSlot = false,
    this.showErrorsForStep = 0,
    this.isValidatingVoucher = false,
    this.errorMessage,
    this.workshops = const [],
    this.availableServices = const [],
    this.availablePackages = const [],
    this.availableVariants = const [],
    this.regencyResults = const [],
    this.timeSlots = const [],
    this.workingHours = const {},
    this.availableVouchers = const [],
    this.customerName = '',
    this.customerPhone = '',
    this.customerEmail = '',
    this.custAddress = '',
    this.cityId = 0,
    this.cityName = '',
    this.referralSource = 'Google Search',
    this.hasVisited = false,
    this.notes = '',
    this.vehicleType = 'car',
    this.isEv = false,
    this.vehicleModel = '',
    this.vehiclePlat = '',
    this.vehicleColor = '',
    this.selectedServices = const [],
    this.selectedPackages = const [],
    this.selectedVariants = const [],
    this.selectedPackageChildren = const {},
    this.selectedAddonIds = const {},
    this.applyDiscount = true,
    this.selectedWorkshop,
    this.selectedDate,
    this.selectedHour,
    this.endDate,
    this.isMultiDay = false,
    this.slotConflict,
    this.reviewSecondsRemaining = 180,
    this.appliedVoucher,
    this.voucherDiscount = 0,
    this.isEditing = false,
    this.editingTicket,
    this.submissionStatus = BookingSubmissionStatus.initial,
    this.submittedBooking,
  });

  num get servicesSubtotal => selectedServices.fold(
        0,
        (sum, item) => sum + (applyDiscount && item.nowPrice > 0 ? item.nowPrice : item.price),
      );

  num get packagesSubtotal => selectedPackages.fold(
        0,
        (sum, item) => sum + (applyDiscount ? item.effectivePrice(isEv) : item.originalPrice(isEv)),
      );

  num get variantsSubtotal {
    num sum = 0;
    for (final v in selectedVariants) {
      if (v.packageId != null && v.packageId! > 0) continue;
      final itemPrice = _promoOr(v.discPrice, v.price);
      sum += itemPrice * v.qty;
      if (v.withInstallation) {
        sum += _promoOr(v.serviceDiscPrice, v.servicePrice) * v.qty;
      }
    }
    return sum;
  }

  /// A promo price of 0 means "no promo", never "free".
  num _promoOr(num? promo, num? normal) =>
      applyDiscount && promo != null && promo > 0 ? promo : normal ?? 0;

  /// Chosen add-ons of every selected package.
  Iterable<({int packageId, PackageAddonEntity addon})> get _addonChoices sync* {
    for (final p in selectedPackages) {
      final ids = selectedAddonIds[p.id];
      if (ids == null) continue;
      for (final a in p.addons) {
        if (ids.contains(a.id)) yield (packageId: p.id, addon: a);
      }
    }
  }

  List<PackageAddonEntity> get selectedAddons => [for (final c in _addonChoices) c.addon];

  List<BookingAddonItemEntity> get addonItems => [
        for (final c in _addonChoices)
          BookingAddonItemEntity(
            itemAddonId: c.addon.id,
            packageId: c.packageId,
            qty: c.addon.qty,
          ),
      ];

  num get addonsSubtotal => selectedAddons.fold(
        0,
        (sum, a) => sum + (applyDiscount ? a.totalNowPrice : a.totalPrice),
      );

  num get subTotal =>
      servicesSubtotal + packagesSubtotal + variantsSubtotal + addonsSubtotal;

  num get totalAmount => (subTotal - voucherDiscount).clamp(0, double.infinity);

  int get estimatedMinutes {
    return SlotCalculator.calculateEstimatedMinutes(
      selectedServices: selectedServices,
      selectedPackages: selectedPackages,
      selectedVariants: selectedVariants,
      allVariants: availableVariants,
      selectedAddons: selectedAddons,
      isEv: isEv,
    );
  }

  int get requiredTechnicians {
    return SlotCalculator.calculateRequiredTechnicians(
      selectedServices: selectedServices,
      selectedPackages: selectedPackages,
      selectedVariants: selectedVariants,
      allVariants: availableVariants,
      selectedAddons: selectedAddons,
      isEv: isEv,
    );
  }

  int get slotsNeeded => SlotCalculator.slotsNeeded(estimatedMinutes);

  bool get hasBiledService => DurationCalculator.hasBiledService(
        services: selectedServices,
        packages: selectedPackages,
      );

  /// Services for this vehicle: EV jobs and combustion jobs are separate entries.
  List<ServiceEntity> get visibleServices =>
      [for (final s in availableServices) if (s.isEv == isEv) s];

  int get selectedItemCount =>
      selectedServices.length +
      selectedPackages.length +
      selectedVariants.where((v) => v.packageId == null).length;

  List<String> get selectedItemNames => [
        for (final p in selectedPackages) p.name,
        for (final s in selectedServices) s.name,
        for (final v in selectedVariants)
          if (v.packageId == null) v.variantName ?? 'Produk #${v.variantId}',
        for (final a in selectedAddons) 'Add-on: ${a.name}',
      ];

  /// Names of the sub-variants picked inside packages, e.g. "Ice Blue".
  List<String> get selectedPackageChildNames => [
        for (final p in selectedPackages)
          for (final slot in p.choiceSlots)
            for (final child in slot.variant.children)
              if (selectedPackageChildren[p.id]?[slot.variantId] == child.id)
                '${slot.variant.displayName}: ${child.displayName}',
      ];

  /// Problems per field for [step], in the order the fields are shown.
  Map<String, String> fieldErrors(int step) {
    switch (step) {
      case 1:
        final hasPhone = customerPhone.trim().isNotEmpty;
        final hasEmail = customerEmail.trim().isNotEmpty;
        return {
          if (customerName.trim().length < 3) 'name': 'Nama lengkap minimal 3 karakter.',
          if (!hasPhone && !hasEmail)
            'phone': 'Isi nomor WhatsApp atau email.'
          else if (hasPhone && !InputValidators.isIndonesianMobile(customerPhone))
            'phone': 'Nomor harus diawali 08 / 628 / 8 dan minimal 10 digit.',
          if (hasEmail && InputValidators.email(customerEmail) != null)
            'email': 'Format email tidak valid.',
          if (referralSource.trim().isEmpty) 'referral': 'Pilih sumber informasi.',
          if (cityId <= 0) 'city': 'Pilih kota domisili dari daftar.',
          if (custAddress.trim().length < 5) 'address': 'Alamat minimal 5 karakter.',
          // The backend never returns the complaint, so an edit cannot be blocked by it.
          if (!isEditing && notes.trim().isEmpty)
            'notes': 'Tuliskan keluhan atau kebutuhan servis Anda.',
        };
      case 2:
        final color = vehicleColor.trim();
        return {
          if (vehicleModel.trim().isEmpty) 'model': 'Merek & model kendaraan wajib diisi.',
          if (vehiclePlat.trim().length < 3) 'plat': 'Nomor polisi wajib diisi.',
          if (color.isEmpty)
            'color': 'Warna kendaraan wajib diisi.'
          else if (int.tryParse(color) != null)
            'color': 'Warna tidak boleh hanya berupa angka.',
        };
      case 3:
        if (selectedItemCount == 0) {
          return const {'items': 'Pilih minimal satu paket, jasa, atau sparepart.'};
        }
        for (final p in selectedPackages) {
          for (final slot in p.choiceSlots) {
            if (selectedPackageChildren[p.id]?[slot.variantId] == null) {
              return {'items': 'Pilih varian ${slot.variant.displayName} pada paket ${p.name}.'};
            }
          }
        }
        for (final v in availableVariants) {
          if (v.children.isNotEmpty &&
              selectedVariants.any((s) => s.packageId == null && s.variantId == v.id)) {
            return {'items': 'Pilih varian untuk ${v.name}.'};
          }
        }
        return const {};
      case 4:
        return {
          if (selectedWorkshop == null) 'workshop': 'Pilih cabang bengkel.',
          if (selectedDate == null) 'date': 'Pilih tanggal kedatangan.',
          if (selectedHour == null) 'hour': 'Pilih jam kedatangan yang masih tersedia.',
        };
      default:
        return const {};
    }
  }

  bool get isStep1Valid => fieldErrors(1).isEmpty;
  bool get isStep2Valid => fieldErrors(2).isEmpty;
  bool get isStep3Valid => fieldErrors(3).isEmpty;
  bool get isStep4Valid => fieldErrors(4).isEmpty;

  /// Visible inline errors of [step]; empty until the customer tries to continue.
  Map<String, String> visibleErrors(int step) =>
      showErrorsForStep == step ? fieldErrors(step) : const {};

  bool canProceed(int step) {
    switch (step) {
      case 1:
        return isStep1Valid;
      case 2:
        return isStep2Valid;
      case 3:
        return isStep3Valid;
      case 4:
        return isStep4Valid;
      case 5:
        return isStep1Valid && isStep2Valid && isStep3Valid && isStep4Valid;
      default:
        return false;
    }
  }

  BookingState copyWith({
    int? currentStep,
    bool? isLoading,
    bool? isCatalogLoading,
    bool? isLoadingSlots,
    bool? isLockingSlot,
    int? showErrorsForStep,
    bool? isValidatingVoucher,
    String? errorMessage,
    List<WorkshopEntity>? workshops,
    List<ServiceEntity>? availableServices,
    List<PackageEntity>? availablePackages,
    List<VariantEntity>? availableVariants,
    List<RegencyEntity>? regencyResults,
    List<BookingAvailabilityEntity>? timeSlots,
    Map<String, WorkingHours>? workingHours,
    List<VoucherEntity>? availableVouchers,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? custAddress,
    int? cityId,
    String? cityName,
    String? referralSource,
    bool? hasVisited,
    String? notes,
    String? vehicleType,
    bool? isEv,
    String? vehicleModel,
    String? vehiclePlat,
    String? vehicleColor,
    List<ServiceEntity>? selectedServices,
    List<PackageEntity>? selectedPackages,
    List<BookingVariantItemEntity>? selectedVariants,
    Map<int, Map<int, int>>? selectedPackageChildren,
    Map<int, Set<int>>? selectedAddonIds,
    bool? applyDiscount,
    WorkshopEntity? selectedWorkshop,
    DateTime? selectedDate,
    String? selectedHour,
    bool clearSelectedHour = false,
    String? endDate,
    bool? isMultiDay,
    SlotValidationResult? slotConflict,
    bool clearSlotConflict = false,
    int? reviewSecondsRemaining,
    VoucherEntity? appliedVoucher,
    bool clearVoucher = false,
    num? voucherDiscount,
    bool? isEditing,
    String? editingTicket,
    BookingSubmissionStatus? submissionStatus,
    BookingEntity? submittedBooking,
    bool clearError = false,
  }) {
    return BookingState(
      currentStep: currentStep ?? this.currentStep,
      isLoading: isLoading ?? this.isLoading,
      isCatalogLoading: isCatalogLoading ?? this.isCatalogLoading,
      isLoadingSlots: isLoadingSlots ?? this.isLoadingSlots,
      isLockingSlot: isLockingSlot ?? this.isLockingSlot,
      showErrorsForStep: showErrorsForStep ?? this.showErrorsForStep,
      isValidatingVoucher: isValidatingVoucher ?? this.isValidatingVoucher,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      workshops: workshops ?? this.workshops,
      availableServices: availableServices ?? this.availableServices,
      availablePackages: availablePackages ?? this.availablePackages,
      availableVariants: availableVariants ?? this.availableVariants,
      regencyResults: regencyResults ?? this.regencyResults,
      timeSlots: timeSlots ?? this.timeSlots,
      workingHours: workingHours ?? this.workingHours,
      availableVouchers: availableVouchers ?? this.availableVouchers,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerEmail: customerEmail ?? this.customerEmail,
      custAddress: custAddress ?? this.custAddress,
      cityId: cityId ?? this.cityId,
      cityName: cityName ?? this.cityName,
      referralSource: referralSource ?? this.referralSource,
      hasVisited: hasVisited ?? this.hasVisited,
      notes: notes ?? this.notes,
      vehicleType: vehicleType ?? this.vehicleType,
      isEv: isEv ?? this.isEv,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      vehiclePlat: vehiclePlat ?? this.vehiclePlat,
      vehicleColor: vehicleColor ?? this.vehicleColor,
      selectedServices: selectedServices ?? this.selectedServices,
      selectedPackages: selectedPackages ?? this.selectedPackages,
      selectedVariants: selectedVariants ?? this.selectedVariants,
      selectedPackageChildren: selectedPackageChildren ?? this.selectedPackageChildren,
      selectedAddonIds: selectedAddonIds ?? this.selectedAddonIds,
      applyDiscount: applyDiscount ?? this.applyDiscount,
      selectedWorkshop: selectedWorkshop ?? this.selectedWorkshop,
      selectedDate: selectedDate ?? this.selectedDate,
      selectedHour: clearSelectedHour ? null : (selectedHour ?? this.selectedHour),
      endDate: endDate ?? this.endDate,
      isMultiDay: isMultiDay ?? this.isMultiDay,
      slotConflict: clearSlotConflict ? null : (slotConflict ?? this.slotConflict),
      reviewSecondsRemaining: reviewSecondsRemaining ?? this.reviewSecondsRemaining,
      appliedVoucher: clearVoucher ? null : (appliedVoucher ?? this.appliedVoucher),
      voucherDiscount: clearVoucher ? 0 : (voucherDiscount ?? this.voucherDiscount),
      isEditing: isEditing ?? this.isEditing,
      editingTicket: editingTicket ?? this.editingTicket,
      submissionStatus: submissionStatus ?? this.submissionStatus,
      submittedBooking: submittedBooking ?? this.submittedBooking,
    );
  }

  @override
  List<Object?> get props => [
        currentStep,
        isLoading,
        isCatalogLoading,
        isLoadingSlots,
        isLockingSlot,
        showErrorsForStep,
        isValidatingVoucher,
        errorMessage,
        workshops,
        availableServices,
        availablePackages,
        availableVariants,
        regencyResults,
        timeSlots,
        workingHours,
        availableVouchers,
        customerName,
        customerPhone,
        customerEmail,
        custAddress,
        cityId,
        cityName,
        referralSource,
        hasVisited,
        notes,
        vehicleType,
        isEv,
        vehicleModel,
        vehiclePlat,
        vehicleColor,
        selectedServices,
        selectedPackages,
        selectedVariants,
        selectedPackageChildren,
        selectedAddonIds,
        applyDiscount,
        selectedWorkshop,
        selectedDate,
        selectedHour,
        endDate,
        isMultiDay,
        slotConflict,
        reviewSecondsRemaining,
        appliedVoucher,
        voucherDiscount,
        isEditing,
        editingTicket,
        submissionStatus,
        submittedBooking,
      ];
}
