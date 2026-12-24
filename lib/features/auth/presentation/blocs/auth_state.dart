import 'package:equatable/equatable.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/entities/whatsapp_verification.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  awaitingWhatsapp,
  passwordResetVerified,
  passwordResetCompleted,
  error,
}

class AuthState extends Equatable {
  final AuthStatus status;
  final UserEntity? user;
  final String? errorMessage;
  final String? infoMessage;

  /// Side of the app the auth screens were opened from.
  final AuthChannel channel;

  /// Phone number that still has to message the WhatsApp bot.
  final PendingVerification? pending;

  /// Identifier (phone or email) carried from Forgot Password to Reset Confirm.
  final String? resetIdentifier;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
    this.infoMessage,
    this.channel = AuthChannel.garage,
    this.pending,
    this.resetIdentifier,
  });

  bool get isLoading => status == AuthStatus.loading;

  PendingVerification? pendingFor(VerificationPurpose purpose) =>
      pending?.purpose == purpose ? pending : null;

  /// Feedback messages are one-shot: they are cleared unless passed again.
  AuthState copyWith({
    AuthStatus? status,
    UserEntity? user,
    bool clearUser = false,
    String? errorMessage,
    String? infoMessage,
    AuthChannel? channel,
    PendingVerification? pending,
    String? resetIdentifier,
    bool clearPending = false,
    bool clearResetIdentifier = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      errorMessage: errorMessage,
      infoMessage: infoMessage,
      channel: channel ?? this.channel,
      pending: clearPending ? null : (pending ?? this.pending),
      resetIdentifier: clearResetIdentifier
          ? null
          : (resetIdentifier ?? this.resetIdentifier),
    );
  }

  @override
  List<Object?> get props => [
        status,
        user,
        errorMessage,
        infoMessage,
        channel,
        pending,
        resetIdentifier,
      ];
}
