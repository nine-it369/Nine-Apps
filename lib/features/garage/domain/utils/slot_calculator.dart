import 'dart:math' as math;

import '../entities/booking_availability_entity.dart';
import '../entities/booking_variant_item_entity.dart';
import '../entities/package_addon_entity.dart';
import '../entities/package_entity.dart';
import '../entities/service_entity.dart';
import '../entities/variant_entity.dart';

class SlotValidationResult {
  final bool isValid;
  final List<String> conflictingSlots;
  final List<String> conflictReasons; // 'capacity', 'booked', 'locked', 'outside_hours'
  final List<String> suggestedSlots;
  final int requiredDuration;
  final int requiredSlots;
  final int requiredTechnicians;

  const SlotValidationResult({
    required this.isValid,
    this.conflictingSlots = const [],
    this.conflictReasons = const [],
    this.suggestedSlots = const [],
    required this.requiredDuration,
    required this.requiredSlots,
    required this.requiredTechnicians,
  });
}

class SlotCalculator {
  /// Menghitung total estimasi durasi dalam menit dari seluruh layanan, paket, dan varian yang dipilih.
  static int calculateEstimatedMinutes({
    required List<ServiceEntity> selectedServices,
    required List<PackageEntity> selectedPackages,
    required List<BookingVariantItemEntity> selectedVariants,
    required List<VariantEntity> allVariants,
    List<PackageAddonEntity> selectedAddons = const [],
    bool isEv = false,
  }) {
    int totalMinutes = 0;

    // 1. Layanan Satuan
    for (final service in selectedServices) {
      totalMinutes += service.estimatedMinutes > 0 ? service.estimatedMinutes : 30;
    }

    // 2. Paket Layanan (jumlah durasi jasa di dalam paket, sama dengan backend)
    for (final package in selectedPackages) {
      totalMinutes += package.estimatedMinutes(isEv);
    }

    // 3. Varian Produk Mandiri dengan Jasa Pasang (Durasi instalasi paralel: diambil nilai maksimum)
    int maxVariantMinutes = 0;
    for (final v in selectedVariants) {
      // Abaikan jika merupakan sub-varian milik paket atau tanpa instalasi
      if (v.packageId != null && v.packageId! > 0) continue;
      if (!v.withInstallation) continue;

      final variantObj = _findVariant(v.variantId, allVariants);
      final mins =
          _installService(v, variantObj)?.estimatedMinutes ?? variantObj?.estimatedMinutes ?? 0;
      if (mins > maxVariantMinutes) {
        maxVariantMinutes = mins;
      }
    }
    totalMinutes += maxVariantMinutes;

    // 4. Add-on paket yang berupa jasa
    for (final addon in selectedAddons) {
      totalMinutes += addon.estimatedMinutes;
    }

    return totalMinutes > 0 ? totalMinutes : 30;
  }

  /// Menghitung jumlah teknisi konkuren yang dibutuhkan. Satu jasa dengan 0 teknisi
  /// (mis. BiLED) membebaskan seluruh booking dari batas kapasitas slot.
  static int calculateRequiredTechnicians({
    required List<ServiceEntity> selectedServices,
    required List<PackageEntity> selectedPackages,
    required List<BookingVariantItemEntity> selectedVariants,
    required List<VariantEntity> allVariants,
    List<PackageAddonEntity> selectedAddons = const [],
    bool isEv = false,
  }) {
    final needs = [
      for (final s in selectedServices) s.requiredTechnicians,
      for (final p in selectedPackages) ...p.technicianNeeds(isEv),
      // Tanpa pemasangan pun produk tetap memakai teknisi, sama dengan backend.
      for (final v in selectedVariants)
        if ((v.packageId ?? 0) <= 0) _findVariant(v.variantId, allVariants)?.requiredTechnicians ?? 1,
      for (final a in selectedAddons) ?a.requiredTechnicians,
    ];
    return needs.isEmpty || needs.contains(0) ? 0 : needs.reduce(math.max);
  }

  /// Jumlah slot 30 menit yang dibutuhkan
  static int slotsNeeded(int minutes) {
    if (minutes <= 0) return 1;
    return (minutes / 30).ceil();
  }

  /// Mencari slot awal alternatif yang memiliki ketersediaan berurutan (Paritas 100% Web Frontend)
  static List<String> findAvailableConsecutiveSlots({
    required List<BookingAvailabilityEntity> availability,
    required int neededSlots,
    required int techniciansNeeded,
  }) {
    final suggestions = <String>[];

    for (final slot in availability) {
      final isAvailable =
          slot.status == 'available' || (techniciansNeeded == 0 && slot.status == 'full');
      final hasCapacity =
          techniciansNeeded == 0 || slot.remainingCapacity >= techniciansNeeded;

      if (isAvailable && hasCapacity) {
        suggestions.add(slot.hour);
      }
    }

    return suggestions;
  }

  /// Validasi slot yang dipilih apakah berurutan dan cukup kapasitas teknisinya (Paritas 100% Web Frontend)
  static SlotValidationResult validateConsecutiveSlots({
    required String startHour,
    required List<BookingAvailabilityEntity> availability,
    required int totalMinutes,
    required int techniciansNeeded,
  }) {
    final needed = slotsNeeded(totalMinutes);
    final startIndex = availability.indexWhere((a) => a.hour == startHour);
    final conflictingSlots = <String>[];
    final conflictReasons = <String>[];

    if (startIndex == -1) {
      return SlotValidationResult(
        isValid: false,
        conflictingSlots: [startHour],
        conflictReasons: ['outside_hours'],
        suggestedSlots: const [],
        requiredDuration: totalMinutes,
        requiredSlots: needed,
        requiredTechnicians: techniciansNeeded,
      );
    }

    final slot = availability[startIndex];
    final isAvailable =
        slot.status == 'available' || (techniciansNeeded == 0 && slot.status == 'full');
    final hasCapacity =
        techniciansNeeded == 0 || slot.remainingCapacity >= techniciansNeeded;

    if (!isAvailable || !hasCapacity) {
      conflictingSlots.add(startHour);
      conflictReasons.add(!hasCapacity ? 'capacity' : 'booked');
    }

    final suggested = findAvailableConsecutiveSlots(
      availability: availability,
      neededSlots: needed,
      techniciansNeeded: techniciansNeeded,
    );

    return SlotValidationResult(
      isValid: conflictingSlots.isEmpty,
      conflictingSlots: conflictingSlots,
      conflictReasons: conflictReasons,
      suggestedSlots: suggested.take(3).toList(),
      requiredDuration: totalMinutes,
      requiredSlots: needed,
      requiredTechnicians: techniciansNeeded,
    );
  }

  static VariantRequiredServiceEntity? _installService(
    BookingVariantItemEntity item,
    VariantEntity? variant,
  ) {
    for (final s in variant?.requiredServices ?? const <VariantRequiredServiceEntity>[]) {
      if (s.serviceId == item.serviceId) return s;
    }
    return null;
  }

  static VariantEntity? _findVariant(int variantId, List<VariantEntity> allVariants) {
    for (final v in allVariants) {
      if (v.id == variantId) return v;
      for (final child in v.children) {
        // Children often come without their own service list.
        if (child.id == variantId) return child.requiredServices.isEmpty ? v : child;
      }
    }
    return null;
  }
}
