class InputValidators {
  InputValidators._();

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  static final RegExp _phoneCleanRegex = RegExp(r'[^0-9]');

  static String? required(String? value, [String message = 'Wajib diisi']) {
    if (value == null || value.trim().isEmpty) {
      return message;
    }
    return null;
  }

  static String? name(String? value) {
    if (value == null || value.trim().length < 3) {
      return 'Nama lengkap minimal 3 karakter';
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nomor WhatsApp wajib diisi';
    }
    final cleanPhone = value.replaceAll(_phoneCleanRegex, '');
    if (cleanPhone.length < 9 || cleanPhone.length > 15) {
      return 'Nomor WhatsApp tidak valid (9-15 digit)';
    }
    return null;
  }

  static String? email(String? value, {bool required = false}) {
    if (value == null || value.trim().isEmpty) {
      return required ? 'Alamat email wajib diisi' : null;
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Format email tidak valid';
    }
    return null;
  }

  static String? phoneOrEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nomor handphone atau email wajib diisi';
    }
    final trimmed = value.trim();
    if (trimmed.contains('@')) {
      return email(trimmed, required: true);
    }
    return phone(trimmed);
  }

  static String? password(String? value, {int minLength = 8}) {
    if (value == null || value.isEmpty) {
      return 'Kata sandi wajib diisi';
    }
    if (value.length < minLength) {
      return 'Kata sandi minimal $minLength karakter';
    }
    return null;
  }

  static int passwordStrengthScore(String password) {
    if (password.isEmpty) return 0;
    int score = 0;
    if (password.length >= 6) score++;
    if (password.length >= 8 && RegExp(r'[A-Z]').hasMatch(password)) score++;
    if (RegExp(r'[0-9]').hasMatch(password)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password) || password.length >= 12) {
      score++;
    }
    return score.clamp(1, 4);
  }

  static String? otpCode(String? value, {int length = 6}) {
    if (value == null || value.trim().isEmpty) {
      return 'Kode OTP wajib diisi';
    }
    final digits = value.replaceAll(_phoneCleanRegex, '');
    if (digits.length != length) {
      return 'Masukkan $length digit kode OTP';
    }
    return null;
  }

  static String? licensePlate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nomor polisi wajib diisi';
    }
    final upper = value.trim().toUpperCase();
    if (upper.length < 3 || upper.length > 15) {
      return 'Format plat nomor tidak valid';
    }
    return null;
  }

  /// Adds the local `0` prefix to a number typed after a fixed `+62` field
  /// (e.g. `81234…` → `081234…`). Empty input stays empty.
  static String withLocalPrefix(String raw) {
    final value = raw.trim();
    if (value.isEmpty || value.startsWith('0') || value.startsWith('62') || value.startsWith('+')) {
      return value;
    }
    return '0$value';
  }

  /// The digits shown after a fixed `+62` field (`0899…`, `62899…` → `899…`).
  static String withoutCountryPrefix(String raw) =>
      raw.replaceAll(_phoneCleanRegex, '').replaceFirst(RegExp('^(62|0)'), '');

  /// Same rule as the garage website: 08…, 628… or 8…, at least 10 digits.
  static bool isIndonesianMobile(String raw) {
    final digits = raw.replaceAll(_phoneCleanRegex, '');
    return digits.length >= 10 && RegExp(r'^(08|628|8)').hasMatch(digits);
  }

  static String normalizePhoneForBackend(String raw) {
    final digits = raw.replaceAll(_phoneCleanRegex, '');
    if (digits.startsWith('08')) {
      return '62${digits.substring(1)}';
    }
    // Typed after the fixed "+62" chip.
    if (digits.startsWith('8')) return '62$digits';
    return digits;
  }
}
