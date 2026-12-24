import 'package:intl/intl.dart';

class DateTimeUtils {
  DateTimeUtils._();

  static final DateFormat _displayDateFormat = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
  static final DateFormat _shortDateFormat = DateFormat('d MMM yyyy', 'id_ID');
  static final DateFormat _apiDateFormat = DateFormat('yyyy-MM-dd');

  static String formatDisplayDate(DateTime dateTime) {
    try {
      return _displayDateFormat.format(dateTime);
    } catch (_) {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }

  static String formatShortDate(DateTime dateTime) {
    try {
      return _shortDateFormat.format(dateTime);
    } catch (_) {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }

  static String formatForApi(DateTime dateTime) {
    return _apiDateFormat.format(dateTime);
  }

  // Written out here because `DateFormat('…', 'id_ID')` needs locale data that is
  // loaded asynchronously and is not available on every screen.
  static const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
  static const _months = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', //
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];
  static const _shortMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// `RAB`
  static String dayAbbreviation(DateTime d) =>
      _days[d.weekday - 1].substring(0, 3).toUpperCase();

  /// `November 2026`
  static String monthYear(DateTime d) => '${_months[d.month - 1]} ${d.year}';

  /// `Rabu, 04 Nov 2026`
  static String dayAndDate(DateTime d) =>
      '${_days[d.weekday - 1]}, ${_two(d.day)} ${_shortMonths[d.month - 1]} ${d.year}';

  /// `Rabu, 04 Nov 2026` for an API date, or the raw text when it is not a date.
  static String apiDateLabel(String raw) {
    final date = DateTime.tryParse(raw);
    return date == null ? raw : dayAndDate(date);
  }
}
