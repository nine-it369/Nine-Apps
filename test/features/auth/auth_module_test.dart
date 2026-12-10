import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/errors/exceptions.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/core/utils/input_validators.dart';
import 'package:nine_apps/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:nine_apps/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:nine_apps/features/auth/data/models/user_model.dart';
import 'package:nine_apps/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:nine_apps/features/auth/domain/usecases/auth_usecases.dart';
import 'package:nine_apps/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:nine_apps/features/auth/presentation/blocs/auth_event.dart';
import 'package:nine_apps/features/auth/presentation/blocs/auth_state.dart';
import 'package:nine_apps/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:nine_apps/features/auth/presentation/screens/login_screen.dart';
import 'package:nine_apps/features/auth/presentation/screens/register_screen.dart';

class _FakeAuthRemoteDataSource implements IAuthRemoteDataSource {
  @override
  Future<UserModel> getCurrentUser() async => const UserModel(
        id: 7,
        name: 'Aditya Pratama',
        phone: '628123456789',
        email: 'aditya@nine.id',
        referralCode: 'AP-NINE99',
        nineKoinBalance: 2450,
        isActive: true,
        isVerified: true,
      );

  @override
  Future<Map<String, dynamic>> login({
    required String phone,
    required String password,
  }) async {
    if (password == 'wrong') {
      throw const ServerException(
        message: 'Kata sandi yang Anda masukkan salah.',
        statusCode: 401,
      );
    }
    return {'token': 'jwt-token-123', 'customer_id': 7};
  }

  @override
  Future<Map<String, dynamic>> loginWithGoogle({
    required String email,
    required String displayName,
  }) async {
    return {
      'token': 'google-jwt-123',
      'customer_id': 7,
      'customer_name': displayName,
      'customer_phone': '08123456789',
      'referral_code': 'AP-NINE99',
      'nine_koin_balance': 2450,
    };
  }

  @override
  Future<Map<String, dynamic>> register({
    required String name,
    required String phone,
    required String password,
    String? email,
  }) async {
    return {
      'token': 'reg-jwt-123',
      'customer_id': 9,
      'referral_code': 'NINE-NEW9',
    };
  }

  @override
  Future<String> requestPasswordReset({
    required String identifier,
    required String channel,
  }) async {
    return 'Tautan reset password telah dikirim via $channel ke $identifier.';
  }

  @override
  Future<String> requestWhatsAppOtp({required String phone}) async {
    return 'Kode OTP telah dikirim ke $phone.';
  }

  @override
  Future<Map<String, dynamic>> verifyWhatsAppOtp({
    required String phone,
    required String otpCode,
  }) async {
    if (otpCode != '123456') {
      throw const ServerException(
        message: 'Kode OTP tidak valid.',
        statusCode: 400,
      );
    }
    return {
      'token': 'otp-jwt-123',
      'customer_id': 7,
      'customer_name': 'Aditya Pratama',
    };
  }
}

class _FakeAuthLocalDataSource implements IAuthLocalDataSource {
  String? _token;
  UserModel? _user;
  bool _remember = true;

  @override
  Future<void> clearSession() async {
    _token = null;
    _user = null;
  }

  @override
  UserModel? getCachedUser() => _user;

  @override
  bool getRememberDevice() => _remember;

  @override
  String? getToken() => _token;

  @override
  Future<void> saveCachedUser(UserModel user) async => _user = user;

  @override
  Future<void> saveToken(String token) async => _token = token;

  @override
  Future<void> setRememberDevice(bool remember) async => _remember = remember;
}

AuthBloc _createTestAuthBloc() {
  final repo = AuthRepositoryImpl(
    remoteDataSource: _FakeAuthRemoteDataSource(),
    localDataSource: _FakeAuthLocalDataSource(),
  );
  return AuthBloc(
    loginUseCase: LoginUseCase(repo),
    registerUseCase: RegisterUseCase(repo),
    requestWhatsAppOtpUseCase: RequestWhatsAppOtpUseCase(repo),
    verifyWhatsAppOtpUseCase: VerifyWhatsAppOtpUseCase(repo),
    loginWithGoogleUseCase: LoginWithGoogleUseCase(repo),
    requestPasswordResetUseCase: RequestPasswordResetUseCase(repo),
    getCurrentUserUseCase: GetCurrentUserUseCase(repo),
    logoutUseCase: LogoutUseCase(repo),
  );
}

void main() {
  group('Auth Validators Unit Tests (Agents SOP 3.1)', () {
    test('phone, email, phoneOrEmail, password, and otpCode validators enforce rules', () {
      expect(InputValidators.phone('08123456789'), isNull);
      expect(InputValidators.phone('12345'), isNotNull);
      expect(InputValidators.normalizePhoneForBackend('0812-3456-789'), '628123456789');

      expect(InputValidators.email('aditya@nine.id', required: true), isNull);
      expect(InputValidators.email('', required: true), isNotNull);
      expect(InputValidators.email('invalid-email', required: true), isNotNull);

      expect(InputValidators.phoneOrEmail('08123456789'), isNull);
      expect(InputValidators.phoneOrEmail('aditya@nine.id'), isNull);
      expect(InputValidators.phoneOrEmail(''), isNotNull);

      expect(InputValidators.password('1234567'), isNotNull);
      expect(InputValidators.password('Nine2026!'), isNull);
      expect(InputValidators.passwordStrengthScore(''), 0);
      expect(InputValidators.passwordStrengthScore('abc123'), 2);
      expect(InputValidators.passwordStrengthScore('NineSuperApp2026!'), 4);

      expect(InputValidators.otpCode('123456'), isNull);
      expect(InputValidators.otpCode('123'), isNotNull);
    });
  });

  group('AuthBloc Full Flow Unit Tests', () {
    test('handles password login, WhatsApp OTP flow, Google login, Register, and Password Reset', () async {
      final bloc = _createTestAuthBloc();

      // 1. WhatsApp OTP request & verify
      bloc.add(const RequestWhatsAppOtpEvent(phone: '628123456789'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.status, AuthStatus.otpSent);
      expect(bloc.state.otpPhone, '628123456789');

      bloc.add(
        const VerifyWhatsAppOtpEvent(
          phone: '628123456789',
          otpCode: '123456',
          rememberDevice: true,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.status, AuthStatus.authenticated);
      expect(bloc.state.user?.name, 'Aditya Pratama');

      // 2. Logout & Google login
      bloc.add(const LogoutEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.status, AuthStatus.unauthenticated);

      bloc.add(
        const LoginWithGoogleEvent(
          email: 'aditya@nine.id',
          displayName: 'Aditya Nine Garage',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.status, AuthStatus.authenticated);
      expect(bloc.state.user?.email, 'aditya@nine.id');

      // 3. Register with email
      bloc.add(
        const RegisterCustomerEvent(
          name: 'Budi Santoso',
          phone: '628199887766',
          password: 'NineUser2026!',
          email: 'budi@nine.id',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.status, AuthStatus.authenticated);
      expect(bloc.state.user?.name, 'Budi Santoso');
      expect(bloc.state.user?.email, 'budi@nine.id');

      // 4. Forgot password reset request
      bloc.add(
        const RequestPasswordResetEvent(
          identifier: 'budi@nine.id',
          channel: 'email',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.status, AuthStatus.passwordResetSent);
      expect(bloc.state.infoMessage, contains('budi@nine.id'));

      await bloc.close();
    });
  });

  group('Auth Screens Widget & Responsiveness Tests (360x640, 390x844, 768x1024)', () {
    final viewports = <String, Size>{
      'Small Phone (360x640)': const Size(360, 640),
      'Standard Phone (390x844)': const Size(390, 844),
      'Tablet (768x1024)': const Size(768, 1024),
    };

    for (final entry in viewports.entries) {
      testWidgets('LoginScreen, RegisterScreen, and ForgotPasswordScreen render cleanly on ${entry.key}', (tester) async {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final bloc = _createTestAuthBloc();
        addTearDown(bloc.close);

        final errorMessages = <String>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) => errorMessages.add(details.exceptionAsString());

        try {
          // 1. LoginScreen (Password + WhatsApp OTP tabs + no demo button)
          await tester.pumpWidget(
            BlocProvider.value(
              value: bloc,
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: const LoginScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Masuk ke Akun Nine'), findsOneWidget);
          expect(find.text('Password'), findsOneWidget);
          expect(find.text('WhatsApp OTP'), findsOneWidget);
          expect(find.text('Ingat perangkat ini'), findsOneWidget);
          expect(find.text('Lupa Password?'), findsOneWidget);
          expect(find.text('Lanjutkan dengan Akun Google'), findsOneWidget);
          expect(find.textContaining('Demo Aditya'), findsNothing);

          // Switch to WhatsApp OTP tab
          await tester.tap(find.text('WhatsApp OTP'));
          await tester.pumpAndSettle();
          expect(find.text('Kirim Kode OTP WhatsApp'), findsOneWidget);

          // 2. RegisterScreen
          await tester.pumpWidget(
            BlocProvider.value(
              value: bloc,
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: const RegisterScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Daftar Akun Baru'), findsWidgets);
          expect(find.text('Bergabung dengan Nine®'), findsOneWidget);
          expect(find.text('Untuk E-Warranty'), findsOneWidget);
          expect(find.text('Daftar dengan Akun Google'), findsOneWidget);

          // 3. ForgotPasswordScreen
          await tester.pumpWidget(
            BlocProvider.value(
              value: bloc,
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: const ForgotPasswordScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Lupa Password'), findsOneWidget);
          expect(find.text('Email Resmi Akun'), findsOneWidget);
          expect(find.text('WhatsApp Official OTP'), findsOneWidget);
          expect(find.text('Kirim Tautan Reset Password'), findsOneWidget);
        } finally {
          FlutterError.onError = prevOnError;
        }

        expect(
          errorMessages,
          isEmpty,
          reason: errorMessages.join('\n---\n'),
        );
      });
    }
  });
}
