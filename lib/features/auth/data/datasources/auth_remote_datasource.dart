import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/whatsapp_verification.dart';
import '../models/user_model.dart';

/// Customer auth API. Contract follows the garage backend
/// (`internal/shared/auth/handler/http/auth`). Error responses are turned into
/// `DioException(error: ServerException/NetworkException)` by `ErrorInterceptor`.
abstract class IAuthRemoteDataSource {
  /// Returns the session token.
  Future<String> login({required String phone, required String password});

  /// Creates an unverified account and returns the one-time verification token that
  /// [verifyRegistration] exchanges for a session.
  Future<String> register({
    required String name,
    required String phone,
    required String password,
    String? email,
    required AuthChannel channel,
  });

  /// Tells whether the WhatsApp bot has received the message from [phone].
  Future<WhatsappVerificationStatus> getVerificationStatus({
    required String phone,
    required AuthChannel channel,
  });

  /// Completes a registration confirmed by WhatsApp and returns the session token.
  Future<String> verifyRegistration({
    required String phone,
    required String verificationToken,
    required AuthChannel channel,
  });

  /// Starts a password reset; the customer verifies it via WhatsApp.
  Future<void> requestPasswordReset({required String identifier, required AuthChannel channel});

  /// Completes a WhatsApp-verified password reset.
  Future<void> confirmPasswordReset({
    required String identifier,
    required String newPassword,
    required String confirmPassword,
    required AuthChannel channel,
  });

  Future<UserModel> getCurrentUser();
}

class AuthRemoteDataSourceImpl implements IAuthRemoteDataSource {
  final ApiClient apiClient;
  final ApiClient mallClient;

  AuthRemoteDataSourceImpl(this.apiClient, {required this.mallClient});

  ApiClient _client(AuthChannel channel) => switch (channel) {
        AuthChannel.garage => apiClient,
        AuthChannel.mall => mallClient,
      };

  @override
  Future<String> login({required String phone, required String password}) async {
    final response = await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.login,
      data: {'customer_phone': phone, 'password': password},
    );
    return _token(response);
  }

  @override
  Future<String> register({
    required String name,
    required String phone,
    required String password,
    String? email,
    required AuthChannel channel,
  }) async {
    final trimmedEmail = email?.trim();
    final response = await _client(channel).post<Map<String, dynamic>>(
      ApiEndpoints.register,
      data: {
        'customer_name': name,
        'customer_phone': phone,
        'password': password,
        'confirm_password': password,
        if (trimmedEmail != null && trimmedEmail.isNotEmpty) 'customer_email': trimmedEmail,
      },
    );
    return _token(response, 'verification_token');
  }

  @override
  Future<WhatsappVerificationStatus> getVerificationStatus({
    required String phone,
    required AuthChannel channel,
  }) async {
    final response = await _client(channel).get<Map<String, dynamic>>(
      ApiEndpoints.verificationStatus,
      queryParameters: {'phone': phone},
    );
    final data = _data(response);
    return WhatsappVerificationStatus(
      isPhoneVerified: data['is_verified'] == true || data['is_wa_received'] == true,
      isResetVerified: data['is_reset_verified'] == true,
    );
  }

  @override
  Future<String> verifyRegistration({
    required String phone,
    required String verificationToken,
    required AuthChannel channel,
  }) async {
    final response = await _client(channel).post<Map<String, dynamic>>(
      ApiEndpoints.verifyRegistration,
      data: {'customer_phone': phone, 'verification_token': verificationToken},
    );
    return _token(response);
  }

  @override
  Future<void> requestPasswordReset({
    required String identifier,
    required AuthChannel channel,
  }) async {
    await _client(channel).post<Map<String, dynamic>>(
      ApiEndpoints.passwordResetRequest,
      data: {'identifier': identifier},
    );
  }

  @override
  Future<void> confirmPasswordReset({
    required String identifier,
    required String newPassword,
    required String confirmPassword,
    required AuthChannel channel,
  }) async {
    await _client(channel).post<Map<String, dynamic>>(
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

  String _token(Response<Map<String, dynamic>> response, [String field = 'token']) {
    final token = _data(response)[field];
    if (token is! String || token.isEmpty) {
      throw ServerException(
        message: 'Sesi masuk tidak diterima dari server.',
        statusCode: response.statusCode,
      );
    }
    return token;
  }
}
