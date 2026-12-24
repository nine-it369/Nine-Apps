import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../models/user_model.dart';

/// Customer auth API. Contract follows the garage backend
/// (`internal/shared/auth/handler/http/auth`). Error responses are turned into
/// `DioException(error: ServerException/NetworkException)` by `ErrorInterceptor`.
abstract class IAuthRemoteDataSource {
  /// Returns the session token.
  Future<String> login({required String phone, required String password});

  /// Creates an unverified account. No token is issued until
  /// [verifyRegistration] succeeds.
  Future<void> register({
    required String name,
    required String phone,
    required String password,
    String? email,
  });

  /// Sends a WhatsApp OTP to [phone].
  Future<void> sendOtp({required String phone});

  /// Verifies the registration OTP and returns the session token.
  Future<String> verifyRegistration({required String phone, required String otpCode});

  /// Starts a password reset; the customer verifies it via WhatsApp.
  Future<void> requestPasswordReset({required String identifier});

  /// Completes a WhatsApp-verified password reset.
  Future<void> confirmPasswordReset({
    required String identifier,
    required String newPassword,
    required String confirmPassword,
  });

  Future<UserModel> getCurrentUser();
}

class AuthRemoteDataSourceImpl implements IAuthRemoteDataSource {
  final ApiClient apiClient;

  /// Accounts are shared, but only the Mall server can send an OTP.
  final ApiClient mallClient;

  AuthRemoteDataSourceImpl(this.apiClient, {required this.mallClient});

  @override
  Future<String> login({required String phone, required String password}) async {
    final response = await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.login,
      data: {'customer_phone': phone, 'password': password},
    );
    return _token(response);
  }

  @override
  Future<void> register({
    required String name,
    required String phone,
    required String password,
    String? email,
  }) async {
    final trimmedEmail = email?.trim();
    await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.register,
      data: {
        'customer_name': name,
        'customer_phone': phone,
        'password': password,
        'confirm_password': password,
        if (trimmedEmail != null && trimmedEmail.isNotEmpty) 'customer_email': trimmedEmail,
      },
    );
  }

  @override
  Future<void> sendOtp({required String phone}) async {
    await mallClient.post<Map<String, dynamic>>(
      ApiEndpoints.sendOtp,
      data: {'customer_phone': phone},
    );
  }

  @override
  Future<String> verifyRegistration({required String phone, required String otpCode}) async {
    final response = await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.verifyRegistration,
      data: {'customer_phone': phone, 'otp': otpCode},
    );
    return _token(response);
  }

  @override
  Future<void> requestPasswordReset({required String identifier}) async {
    await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.passwordResetRequest,
      data: {'identifier': identifier},
    );
  }

  @override
  Future<void> confirmPasswordReset({
    required String identifier,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.passwordResetConfirm,
      data: {
        'identifier': identifier,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      },
    );
  }

  @override
  Future<UserModel> getCurrentUser() async {
    final response = await apiClient.get<Map<String, dynamic>>(ApiEndpoints.customerProfile);
    final user = _data(response)['user'];
    if (user is! Map<String, dynamic>) {
      throw const ServerException(message: 'Data akun tidak ditemukan.');
    }
    return UserModel.fromJson(user);
  }

  Map<String, dynamic> _data(Response<Map<String, dynamic>> response) {
    final data = response.data?['data'];
    return data is Map<String, dynamic> ? data : const {};
  }

  String _token(Response<Map<String, dynamic>> response) {
    final token = _data(response)['token'];
    if (token is! String || token.isEmpty) {
      throw ServerException(
        message: 'Sesi masuk tidak diterima dari server.',
        statusCode: response.statusCode,
      );
    }
    return token;
  }
}
