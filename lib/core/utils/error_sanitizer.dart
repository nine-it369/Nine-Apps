/// Converts raw technical error text into friendly, non-technical Indonesian
/// messages (Agents.md §3.8). Rules are table-driven so new cases are added
/// as data, not as more branches.
class ErrorSanitizer {
  ErrorSanitizer._();

  static const String defaultFallback =
      'Terjadi kendala pada sistem. Silakan coba beberapa saat lagi.';

  static const List<String> _technicalKeywords = [
    'dioexception',
    'socketexception',
    'platformexception',
    'failed host lookup',
    'econnrefused',
    'connection refused',
    'err_connection',
    'internal server error',
    'bad gateway',
    'service unavailable',
    'gateway timeout',
    'panic:',
    'runtime error:',
    'nil pointer',
    'null check operator',
    'bad state:',
    'nosuchmethoderror',
    'sql:',
    'pq:',
    'sqlstate',
    'duplicate key value',
    'violates unique constraint',
    'violates foreign key',
    'relation does not exist',
    'column does not exist',
    // Dio's own English text for a failed response without a server message.
    'requestoptions',
    'status code of',
    'status code 5',
    'status code 4',
    'stack trace',
    'xmlhttprequest',
    'object object',
  ];

  /// Matches Dart/platform type prefixes such as `Exception:`, `StateError:`,
  /// `FormatException:` or `PlatformException(`.
  static final RegExp _typedErrorPrefix =
      RegExp(r'^\w*(exception|error)\s*[:(]', caseSensitive: false);

  static final List<_Rule> _rules = [
    _Rule(
      (m) => m.contains('too many'),
      'Terlalu banyak percobaan. Tunggu beberapa menit, lalu coba lagi.',
    ),
    // Auth (garage backend). Wrong password and unknown phone share one
    // message so the app does not reveal which numbers are registered.
    _Rule(
      (m) => _containsAny(m, const [
        'incorrect password',
        'phone number not registered',
        'user not found',
        'customer account not found',
      ]),
      'Nomor WhatsApp atau kata sandi tidak sesuai.',
    ),
    _Rule(
      (m) => _containsAny(m, const ['already registered', 'already linked']),
      'Nomor ini sudah terdaftar. Silakan masuk atau gunakan Lupa Password.',
    ),
    _Rule(
      (m) => m.contains('invalid or expired otp'),
      'Kode OTP tidak valid atau sudah kedaluwarsa.',
    ),
    _Rule(
      (m) => m.contains('registration session expired') || m.contains('registration session corrupted'),
      'Sesi pendaftaran sudah berakhir. Silakan daftar ulang.',
    ),
    _Rule(
      (m) => m.contains('whatsapp message not received'),
      'Pesan WhatsApp belum kami terima. Kirim pesannya, lalu coba lagi.',
    ),
    _Rule(
      (m) => _containsAny(m, const ['invalid phone number format', 'invalid email or phone format']),
      'Format nomor WhatsApp atau email tidak valid.',
    ),
    _Rule(
      (m) => m.contains('sign in with google'),
      'Akun ini terdaftar lewat Google. Gunakan Lupa Password untuk membuat kata sandi.',
    ),
    _Rule(
      (m) => m.contains('password reset not verified'),
      'Reset password belum diverifikasi. Silakan konfirmasi lewat WhatsApp terlebih dahulu.',
    ),
    _Rule(
      (m) => _containsAny(m, const ['invalid or expired token', 'token has been revoked']),
      'Sesi akun Anda telah berakhir. Silakan masuk kembali untuk melanjutkan.',
    ),
    _Rule(
      (m) =>
          m.contains('already have a booking with the same') ||
          (m.contains('booking') && m.contains('at this time')),
      'Anda sudah memiliki jadwal reservasi aktif untuk layanan yang sama pada jam ini. Silakan pilih waktu lain.',
    ),
    _Rule(
      (m) => _containsAny(m, const [
        'already booked',
        'is locked',
        'held by another user',
        'capacity is full',
      ]),
      'Slot jam kedatangan ini baru saja dipesan atau sedang penuh. Silakan pilih jam atau tanggal lain.',
    ),
    _Rule(
      (m) => m.contains('no available technicians'),
      'Kapasitas mekanik pada jam tersebut sedang penuh. Silakan pilih waktu kedatangan lain.',
    ),
    _Rule(
      (m) => m.contains('cannot book for a past date'),
      'Tanggal kedatangan tidak boleh di masa lalu. Silakan pilih tanggal hari ini atau mendatang.',
    ),
    _Rule(
      (m) => _containsAny(m, const [
        'connection',
        'network',
        'econnrefused',
        'socket',
        'xmlhttprequest',
      ]),
      'Tidak dapat terhubung ke sistem. Pastikan koneksi internet Anda aktif, lalu coba lagi.',
    ),
    _Rule(
      (m) => _containsAny(m, const ['timeout', 'timed out', '504']),
      'Sistem membutuhkan waktu terlalu lama untuk merespons. Silakan coba lagi.',
    ),
    _Rule(
      (m) => _containsAny(m, const ['unauthorized', 'authorization header', '401']),
      'Sesi akun Anda telah berakhir. Silakan masuk kembali untuk melanjutkan.',
    ),
    _Rule(
      (m) => _containsAny(m, const ['not found', 'tidak ditemukan']),
      'Data yang Anda cari tidak ditemukan atau telah diperbarui.',
    ),
    _Rule(
      (m) => m.startsWith('cannot allocate schedule'),
      'Jadwal bengkel belum tersedia untuk durasi pengerjaan tersebut. Silakan pilih jam lebih awal.',
    ),
  ];

  static bool isTechnicalError(String? msg) {
    if (msg == null || msg.trim().isEmpty) return true;
    final lower = msg.toLowerCase().trim();

    return lower.startsWith('{') ||
        lower.startsWith('[') ||
        _typedErrorPrefix.hasMatch(lower) ||
        _containsAny(lower, _technicalKeywords);
  }

  static String sanitize(dynamic error, {String fallback = defaultFallback}) {
    final raw = error?.toString().trim() ?? '';
    if (raw.isEmpty) return fallback;

    final lower = raw.toLowerCase();
    for (final rule in _rules) {
      if (rule.matches(lower)) return rule.message;
    }

    return isTechnicalError(raw) ? fallback : raw;
  }

  static bool _containsAny(String text, List<String> patterns) =>
      patterns.any(text.contains);
}

class _Rule {
  final bool Function(String lowerMessage) matches;
  final String message;

  const _Rule(this.matches, this.message);
}
