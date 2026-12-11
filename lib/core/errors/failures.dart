import 'package:equatable/equatable.dart';

/// Also an [Exception] so it can travel through stream errors (`watchPaymentStatus`).
abstract class Failure extends Equatable implements Exception {
  final String message;
  final int? code;

  const Failure(this.message, [this.code]);

  @override
  List<Object?> get props => [message, code];
}

class ServerFailure extends Failure {
  const ServerFailure(super.message, [super.code]);
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Koneksi jaringan tidak stabil, silakan coba lagi.']);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Gagal membaca penyimpanan lokal']);
}

/// The feature exists in the app but its backend is not available yet.
class FeatureUnavailableFailure extends Failure {
  const FeatureUnavailableFailure(super.message);
}
