import 'package:equatable/equatable.dart';

/// Where the customer signs in from. Garage and Mall each have their own server
/// and WhatsApp bot, so one verification must stay on one channel.
enum AuthChannel {
  garage('62895622655759'),
  mall('62895622655758');

  final String botPhone;

  const AuthChannel(this.botPhone);
}

enum VerificationPurpose { register, login, passwordReset }

/// A phone number that must still be proven by messaging the Nine WhatsApp bot.
class PendingVerification extends Equatable {
  final String phone;
  final VerificationPurpose purpose;

  const PendingVerification(this.phone, this.purpose);

  /// Text the bot recognises. The backend matches the code with the sender.
  String get message {
    final subject =
        purpose == VerificationPurpose.passwordReset ? 'Lupa Password' : 'Pendaftaran';
    return '#Jangan ubah pesan ini#\n\nKode Verifikasi $subject saya adalah : VERIFY_$phone';
  }

  @override
  List<Object?> get props => [phone, purpose];
}

/// `GET /user/verification-status`.
class WhatsappVerificationStatus extends Equatable {
  final bool isPhoneVerified;
  final bool isResetVerified;

  const WhatsappVerificationStatus({
    required this.isPhoneVerified,
    required this.isResetVerified,
  });

  bool confirms(VerificationPurpose purpose) =>
      purpose == VerificationPurpose.passwordReset ? isResetVerified : isPhoneVerified;

  @override
  List<Object?> get props => [isPhoneVerified, isResetVerified];
}
