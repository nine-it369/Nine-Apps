import 'dart:math' as math;

import 'package:intl/intl.dart';
import '../entities/booking_availability_entity.dart';
import '../entities/package_entity.dart';
import '../entities/service_entity.dart';

/// Opening and closing time of a branch on one day, in minutes after midnight.
typedef WorkingHours = ({int open, int close});

/// Works out when a job is finished. Only Bi-LED jobs may run over several days.
class DurationCalculator {
  static const int workingMinutesPerDay = 540;
  static const int slotMinutes = 30;
  static const int _maxDays = 15; // longest range the availability API accepts
  static const WorkingHours _defaultHours = (open: 9 * 60, close: 18 * 60);
  static final DateFormat _apiDate = DateFormat('yyyy-MM-dd');

  /// The backend looks at the service names, also for packages.
  static bool hasBiledService({
    required List<ServiceEntity> services,
    required List<PackageEntity> packages,
  }) =>
      services.any((s) => isBiledServiceName(s.name)) ||
      packages.any((p) => p.services.any((s) => isBiledServiceName(s.name)));

  static bool isBiledServiceName(String? name) =>
      name != null && RegExp(r'bi[- ]?led', caseSensitive: false).hasMatch(name);

  /// Number of days whose opening hours are needed to place [minutes] of work.
  static int daysToLoad({required int minutes, required bool hasBiled}) => hasBiled
      ? math.min(_maxDays, math.max(2, (minutes / workingMinutesPerDay).ceil() + 1) + 1)
      : 1;

  /// Opening hours per date, read from the slots the backend offers.
  static Map<String, WorkingHours> workingHoursOf(List<BookingAvailabilityEntity> slots) {
    final result = <String, WorkingHours>{};
    for (final slot in slots) {
      final date = slot.date;
      final start = _minutesOf(slot.hour);
      if (date == null || start == null) continue;
      final end = start + slotMinutes;
      final known = result[date];
      result[date] = known == null
          ? (open: start, close: end)
          : (open: math.min(known.open, start), close: math.max(known.close, end));
    }
    return result;
  }

  /// Finish date of the job. A date missing from [workingHours] but before its last
  /// entry is a closed day; later dates fall back to the usual nine hours.
  static ({String endDate, bool isMultiDay}) calculateEndDate({
    required String startDateStr,
    required int totalEstimatedMinutes,
    String? startHourStr,
    required bool hasBiled,
    Map<String, WorkingHours> workingHours = const {},
  }) {
    final sameDay = (endDate: startDateStr, isMultiDay: false);
    final start = _apiDate.tryParse(startDateStr);
    if (!hasBiled || totalEstimatedMinutes <= 0 || start == null) return sameDay;

    final firstDay = workingHours[startDateStr] ?? _defaultHours;
    final startMinutes = _minutesOf(startHourStr ?? '') ?? firstDay.open;
    var remaining = totalEstimatedMinutes - math.max(0, firstDay.close - startMinutes);
    if (remaining <= 0) return sameDay;

    final lastKnown = workingHours.keys.fold('', (a, b) => a.compareTo(b) > 0 ? a : b);
    var date = startDateStr;
    for (var day = 1; day <= 30 && remaining > 0; day++) {
      date = _apiDate.format(DateTime(start.year, start.month, start.day + day));
      final hours =
          workingHours[date] ?? (date.compareTo(lastKnown) > 0 ? _defaultHours : null);
      if (hours != null) remaining -= hours.close - hours.open;
    }
    return (endDate: date, isMultiDay: true);
  }

  static int? _minutesOf(String time) {
    final parts = time.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    return hour == null || minute == null ? null : hour * 60 + minute;
  }
}
