import 'package:intl/intl.dart';

/// Display formatting for accessory telemetry (presentation layer only).
class AccessoryFormatters {
  AccessoryFormatters._();

  static final NumberFormat _thousands = NumberFormat.decimalPattern('id_ID');

  /// 18.4 → "18.4 MB", 1228.8 → "1.2 GB".
  static String quota(double megabytes) {
    if (megabytes >= 1024) {
      return '${(megabytes / 1024).toStringAsFixed(1)} GB';
    }
    return '${megabytes.toStringAsFixed(1)} MB';
  }

  /// 14820 → "14.820 km".
  static String kilometers(int km) => '${_thousands.format(km)} km';

  /// 0.594 → "59%".
  static String percent(double ratio) => '${(ratio * 100).round()}%';

  static String lastUpdated(DateTime updatedAt, DateTime now) {
    final diff = now.difference(updatedAt);
    if (diff.inSeconds < 60) return 'Diperbarui ${diff.inSeconds.clamp(0, 59)} dtk lalu';
    if (diff.inMinutes < 60) return 'Diperbarui ${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return 'Diperbarui ${diff.inHours} jam lalu';
    return 'Diperbarui ${diff.inDays} hari lalu';
  }
}
