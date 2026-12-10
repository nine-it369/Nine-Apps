import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../models/user_model.dart';

abstract class IAuthRemoteDataSource {
  Future<Map<String, dynamic>> login({
    required String phone,
    required String password,
  });

  Future<Map<String, dynamic>> register({
    required String name,
    required String phone,
    required String password,
    String? email,
  });

  Future<String> requestWhatsAppOtp({
    required String phone,
  });

  Future<Map<String, dynamic>> verifyWhatsAppOtp({
    required String phone,
    required String otpCode,
  });

  Future<Map<String, dynamic>> loginWithGoogle({
    required String email,
    required String displayName,
  });

  Future<String> requestPasswordReset({
    required String identifier,
    required String channel,
  });

  Future<UserModel> getCurrentUser();
}

class AuthRemoteDataSourceImpl implements IAuthRemoteDataSource {
  final ApiClient apiClient;

  AuthRemoteDataSourceImpl(this.apiClient);

  @override
  Future<Map<String, dynamic>> login({
    required String phone,
    required String password,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.loginOtp,
      data: {
        'customer_phone': phone,
        'password': password,
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final data = response.data['data'] as Map<String, dynamic>? ?? {};
      return data;
    }
    throw const ServerException(message: 'Gagal melakukan login.');
  }

  @override
  Future<Map<String, dynamic>> register({
    required String name,
    required String phone,
    required String password,
    String? email,
  }) async {
    final payload = <String, dynamic>{
      'customer_name': name,
      'customer_phone': phone,
      'password': password,
    };
    if (email != null && email.trim().isNotEmpty) {
      payload['customer_email'] = email.trim();
    }

    final response = await apiClient.post(
      ApiEndpoints.register,
      data: payload,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = response.data['data'] as Map<String, dynamic>? ?? {};
      return data;
    }
    throw const ServerException(message: 'Gagal melakukan pendaftaran akun.');
  }

  @override
  Future<String> requestWhatsAppOtp({
    required String phone,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.requestOtp,
      data: {'customer_phone': phone},
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final msg = response.data?['message'] as String?;
      return msg ?? 'Kode OTP WhatsApp telah dikirim.';
    }
    throw const ServerException(message: 'Gagal mengirim kode OTP WhatsApp.');
  }

  @override
  Future<Map<String, dynamic>> verifyWhatsAppOtp({
    required String phone,
    required String otpCode,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.verifyOtp,
      data: {
        'customer_phone': phone,
        'otp_code': otpCode,
      },
    );
    if (response.statusCode == 200 && response.data != null) {
      return response.data['data'] as Map<String, dynamic>? ?? {};
    }
    throw const ServerException(message: 'Kode OTP tidak valid atau telah kedaluwarsa.');
  }

  @override
  Future<Map<String, dynamic>> loginWithGoogle({
    required String email,
    required String displayName,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.loginGoogle,
      data: {
        'email': email,
        'name': displayName,
      },
    );
    if (response.statusCode == 200 && response.data != null) {
      return response.data['data'] as Map<String, dynamic>? ?? {};
    }
    throw const ServerException(message: 'Gagal masuk dengan akun Google.');
  }

  @override
  Future<String> requestPasswordReset({
    required String identifier,
    required String channel,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.forgotPassword,
      data: {
        'identifier': identifier,
        'channel': channel,
      },
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final msg = response.data?['message'] as String?;
      return msg ?? 'Tautan reset password telah dikirim.';
    }
    throw const ServerException(message: 'Gagal mengirim instruksi reset password.');
  }

  @override
  Future<UserModel> getCurrentUser() async {
    final response = await apiClient.get(ApiEndpoints.customerProfile);
    if (response.statusCode == 200 && response.data != null) {
      final data = response.data['data'] as Map<String, dynamic>? ?? {};
      final userData = data['user'] as Map<String, dynamic>? ?? data;
      return UserModel.fromJson(userData);
    }
    throw const ServerException(message: 'Gagal memuat profil pengguna.');
  }
}
