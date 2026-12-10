import 'package:intl/intl.dart';

/// Pure presentation formatters for Home Cockpit, Search, and DriveClub.
class HomeFormatters {
  HomeFormatters._();

  static final NumberFormat _intFormat = NumberFormat('#,###', 'id_ID');

  static String formatKm(int km) => '${_intFormat.format(km)} km';

  static String formatPoints(int points) => '${_intFormat.format(points)} Poin';

  static String formatStorage(double usedGb, double totalGb) {
    final used = usedGb.toStringAsFixed(1).replaceAll('.', ',');
    final total = totalGb.toStringAsFixed(0);
    return '$used GB / $total GB';
  }

  static String formatStoragePercent(double ratio) => '${(ratio * 100).round()}% Terpakai';

  static String formatRelativeUpdate(DateTime updatedAt, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(updatedAt);
    if (diff.inSeconds < 5) return 'Diperbarui baru saja';
    if (diff.inSeconds < 60) return 'Diperbarui ${diff.inSeconds} dtk lalu';
    if (diff.inMinutes < 60) return 'Diperbarui ${diff.inMinutes} mnt lalu';
    return 'Diperbarui ${diff.inHours} jam lalu';
  }

  static String formatSeasonRemainingDays(DateTime endsAt, {DateTime? now}) {
    final diff = endsAt.difference(now ?? DateTime.now());
    final days = diff.inDays.clamp(0, 365);
    if (days == 0) return 'Hari Terakhir';
    return '$days Hari Lagi';
  }
}
