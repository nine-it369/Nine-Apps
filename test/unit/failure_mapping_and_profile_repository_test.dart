import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/errors/exceptions.dart';
import 'package:nine_apps/core/errors/failure_mapper.dart';
import 'package:nine_apps/core/errors/failures.dart';
import 'package:nine_apps/core/utils/error_sanitizer.dart';
import 'package:nine_apps/features/auth/data/models/user_model.dart';
import 'package:nine_apps/features/garage/data/models/voucher_model.dart';
import 'package:nine_apps/features/profile/data/datasources/profile_demo_datasource.dart';
import 'package:nine_apps/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:nine_apps/features/profile/data/models/customer_address_model.dart';
import 'package:nine_apps/features/profile/data/models/customer_order_summary_model.dart';
import 'package:nine_apps/features/profile/data/repositories/profile_repository_impl.dart';

/// Every call fails like an unreachable or rejecting backend.
class _FailingProfileRemote implements IProfileRemoteDataSource {
  @override
  Future<UserModel> getProfile() => throw const NetworkException('SocketException: Connection refused');

  @override
  Future<UserModel> updateProfile({required String name, String? email}) =>
      throw const ServerException(message: 'Unauthorized', statusCode: 401);

  @override
  Future<void> changePassword({required String newPassword}) =>
      throw StateError('Bad state: no element');

  @override
  Future<List<VoucherModel>> getCustomerVouchers() =>
      throw const ServerException(message: 'pq: relation does not exist', statusCode: 500);

  @override
  Future<List<CustomerAddressModel>> getAddresses() => throw Exception('boom');

  @override
  Future<List<CustomerOrderSummaryModel>> getOrders() => throw Exception('boom');
}

class _GuestProfileRemote extends _FailingProfileRemote {
  @override
  Future<UserModel> getProfile() =>
      throw const ServerException(message: 'Unauthorized', statusCode: 401);
}

void main() {
  group('mapExceptionToFailure', () {
    test('unknown errors never leak their toString()', () {
      final failure = mapExceptionToFailure(Exception('Bluetooth off'), fallback: 'Bluetooth mati.');
      expect(failure, isA<ServerFailure>());
      expect(failure.message, 'Bluetooth mati.');
    });

    test('a failed response without a server message never shows the text of Dio', () {
      final request = RequestOptions(path: '/packages');
      final error = DioException.badResponse(
        statusCode: 400,
        requestOptions: request,
        response: Response(requestOptions: request, statusCode: 400),
      );
      expect(ErrorSanitizer.sanitize(error.message), ErrorSanitizer.defaultFallback);
    });

    test('NetworkException becomes a friendly NetworkFailure', () {
      final failure = mapExceptionToFailure(const NetworkException('SocketException: Connection refused'));
      expect(failure, isA<NetworkFailure>());
      expect(ErrorSanitizer.isTechnicalError(failure.message), isFalse);
    });

    test('ServerException keeps status code and sanitizes SQL text', () {
      final failure = mapExceptionToFailure(
        const ServerException(message: 'SQLSTATE[23505] unique violation', statusCode: 500),
      );
      expect(failure.code, 500);
      expect(failure.message, ErrorSanitizer.defaultFallback);
    });

    test('DioException wrapping a ServerException is unwrapped', () {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/bookings'),
        error: const ServerException(message: 'slot already booked', statusCode: 422),
      );
      final failure = mapExceptionToFailure(dioError);
      expect(failure.code, 422);
      expect(failure.message, contains('Slot jam kedatangan'));
    });
  });

  group('ErrorSanitizer typed error prefixes (SOP 3.8)', () {
    test('Dart/platform exception prefixes are treated as technical', () {
      expect(ErrorSanitizer.isTechnicalError('Exception: Bluetooth off'), isTrue);
      expect(ErrorSanitizer.isTechnicalError('StateError: no element'), isTrue);
      expect(ErrorSanitizer.isTechnicalError('PlatformException(error, x)'), isTrue);
      expect(ErrorSanitizer.isTechnicalError('Kata sandi lama tidak sesuai.'), isFalse);
    });
  });

  group('ProfileRepositoryImpl without demo data (staging/prod)', () {
    final repo = ProfileRepositoryImpl(_FailingProfileRemote());

    Future<void> expectFriendlyFailure(Future<dynamic> call) async {
      final result = await call;
      expect(result.isLeft, isTrue, reason: 'must not fake success');
      final String msg = result.fold((f) => f.message, (_) => '');
      expect(msg, isNotEmpty);
      expect(ErrorSanitizer.isTechnicalError(msg), isFalse);
    }

    test('changePassword reports failure instead of fake success', () async {
      await expectFriendlyFailure(repo.changePassword(newPassword: 'b'));
    });

    test('updateProfile reports failure instead of fake success', () async {
      await expectFriendlyFailure(repo.updateProfile(name: 'Budi'));
    });

    test('read operations surface failures', () async {
      await expectFriendlyFailure(repo.getProfile());
      await expectFriendlyFailure(repo.getCustomerVouchers());
      await expectFriendlyFailure(repo.getAddresses());
      await expectFriendlyFailure(repo.getOrders());
    });
  });

  group('ProfileRepositoryImpl with demo data (dev flavor)', () {
    final repo = ProfileRepositoryImpl(
      _FailingProfileRemote(),
      demoDataSource: const ProfileDemoDataSource(),
    );

    test('reads fall back to demo data', () async {
      expect((await repo.getProfile()).isRight, isTrue);
      expect((await repo.getAddresses()).fold((_) => 0, (r) => r.length), 2);
      expect((await repo.getOrders()).fold((_) => 0, (r) => r.length), 2);
      expect((await repo.getCustomerVouchers()).fold((_) => 0, (r) => r.length), 3);
    });

    test('a guest gets a sign-in failure, never the demo customer', () async {
      final guest = ProfileRepositoryImpl(
        _GuestProfileRemote(),
        demoDataSource: const ProfileDemoDataSource(),
      );
      final result = await guest.getProfile();
      expect(result.fold((f) => f.code, (_) => null), 401);
    });

    test('mutations still never fake success', () async {
      expect((await repo.changePassword(newPassword: 'b')).isLeft, isTrue);
      expect((await repo.updateProfile(name: 'Budi')).isLeft, isTrue);
    });
  });
}
