import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/network/api_client.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/core/utils/error_sanitizer.dart';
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
import 'package:nine_apps/features/auth/presentation/screens/reset_password_confirm_screen.dart';

/// In-memory backend behind the real `ApiClient` (interceptors included), so
/// errors reach the repository wrapped in `DioException` exactly like in the app.
class _FakeBackend implements HttpClientAdapter {
  final Map<String, (int, Map<String, dynamic>)> routes = {};
  final Set<String> offline = {};
  final List<RequestOptions> requests = [];

  void on(String route, int status, [Map<String, dynamic> body = const {}]) =>
      routes[route] = (status, body);

  List<String> get calls => requests.map((r) => '${r.method} ${r.path}').toList();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final route = '${options.method} ${options.path}';
    requests.add(options);
    if (offline.contains(route)) {
      throw DioException.connectionError(requestOptions: options, reason: 'SocketException');
    }
    final (status, body) = routes[route] ?? (404, {'message': 'not found'});
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _me = {
  'data': {
    'user': {
      'id': 7,
      'customer_name': 'Budi Santoso',
      'customer_phone': '628199887766',
      'customer_email': 'budi@nine.id',
      'referral_code': 'BUDI7',
      'is_verified': true,
    },
  },
};

const _tokenBody = {
  'data': {'token': 'jwt-abc', 'customer_id': 7},
};

class _Harness {
  final backend = _FakeBackend();
  late final ApiClient api;
  late final AuthLocalDataSourceImpl local;
  late final AuthRepositoryImpl repo;

  _Harness() {
    api = ApiClient.create(customBaseUrl: 'http://nine.test/api/v1');
    api.dio.httpClientAdapter = backend;
    local = AuthLocalDataSourceImpl(api);
    repo = AuthRepositoryImpl(
      remoteDataSource: AuthRemoteDataSourceImpl(api, mallClient: api),
      localDataSource: local,
    );
  }

  AuthBloc bloc({DateTime Function()? now}) => AuthBloc(
        loginUseCase: LoginUseCase(repo),
        registerUseCase: RegisterUseCase(repo),
        resendRegistrationOtpUseCase: ResendRegistrationOtpUseCase(repo),
        verifyRegistrationUseCase: VerifyRegistrationUseCase(repo),
        requestPasswordResetUseCase: RequestPasswordResetUseCase(repo),
        confirmPasswordResetUseCase: ConfirmPasswordResetUseCase(repo),
        getCurrentUserUseCase: GetCurrentUserUseCase(repo),
        logoutUseCase: LogoutUseCase(repo),
        now: now,
      );
}

String _message(dynamic either) => either.fold((f) => f.message as String, (_) => '');

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  group('Validators (Agents SOP 3.1)', () {
    test('phone, email, password, OTP and local prefix', () {
      expect(InputValidators.phone('08123456789'), isNull);
      expect(InputValidators.phone('12345'), isNotNull);
      expect(InputValidators.normalizePhoneForBackend('0812-3456-789'), '628123456789');
      expect(InputValidators.withLocalPrefix('8123456789'), '08123456789');
      expect(InputValidators.withLocalPrefix('08123456789'), '08123456789');
      expect(InputValidators.withLocalPrefix(''), '');

      expect(InputValidators.email('aditya@nine.id', required: true), isNull);
      expect(InputValidators.email('invalid-email', required: true), isNotNull);
      expect(InputValidators.phoneOrEmail('aditya@nine.id'), isNull);
      expect(InputValidators.phoneOrEmail(''), isNotNull);

      expect(InputValidators.password('1234567'), isNotNull);
      expect(InputValidators.password('Nine2026!'), isNull);
      expect(InputValidators.otpCode('123456'), isNull);
      expect(InputValidators.otpCode('123'), isNotNull);
    });
  });

  group('UserModel.fromJson', () {
    test('parses the /customers/me payload', () {
      final user = UserModel.fromJson(_me['data']!['user']!);
      expect(user.id, 7);
      expect(user.name, 'Budi Santoso');
      expect(user.nineKoinBalance, 0);
    });

    test('rejects payloads without identity instead of inventing placeholder data', () {
      expect(() => UserModel.fromJson({'id': 1}), throwsFormatException);
    });
  });

  group('ErrorSanitizer — backend auth messages', () {
    test('wrong password and unknown phone share one message', () {
      const msg = 'Nomor WhatsApp atau kata sandi tidak sesuai.';
      expect(ErrorSanitizer.sanitize('incorrect password'), msg);
      expect(ErrorSanitizer.sanitize('phone number not registered'), msg);
    });

    test('registration messages are translated', () {
      expect(ErrorSanitizer.sanitize('phone number already registered'), contains('sudah terdaftar'));
      expect(ErrorSanitizer.sanitize('invalid or expired OTP'), contains('OTP tidak valid'));
    });
  });

  group('AuthRepositoryImpl against the backend contract', () {
    test('login sends the backend payload, loads the real profile and persists the session', () async {
      final h = _Harness()
        ..backend.on('POST /auth/login', 200, _tokenBody)
        ..backend.on('GET /customers/me', 200, _me);

      final result = await h.repo.login(phone: '628199887766', password: 'Nine2026!', rememberDevice: true);

      expect(result.isRight, isTrue);
      expect(result.fold((_) => null, (u) => u.name), 'Budi Santoso');
      expect(h.backend.requests.first.data, {'customer_phone': '628199887766', 'password': 'Nine2026!'});
      expect(h.backend.requests.last.headers['Authorization'], 'Bearer jwt-abc');

      final restarted = AuthLocalDataSourceImpl(h.api);
      expect(await restarted.getToken(), 'jwt-abc');
      expect((await restarted.getCachedUser())?.name, 'Budi Santoso');
    });

    test('"Ingat perangkat" off keeps the session in memory only', () async {
      final h = _Harness()
        ..backend.on('POST /auth/login', 200, _tokenBody)
        ..backend.on('GET /customers/me', 200, _me);

      await h.repo.login(phone: '628199887766', password: 'Nine2026!', rememberDevice: false);

      expect(await h.local.getToken(), 'jwt-abc');
      expect(await AuthLocalDataSourceImpl(h.api).getToken(), isNull);
    });

    test('wrong password returns a friendly failure and no session', () async {
      final h = _Harness()..backend.on('POST /auth/login', 401, {'message': 'incorrect password'});

      final result = await h.repo.login(phone: '628199887766', password: 'x', rememberDevice: true);

      expect(result.isLeft, isTrue);
      expect(_message(result), 'Nomor WhatsApp atau kata sandi tidak sesuai.');
      expect(await h.local.getToken(), isNull);
    });

    test('server error or offline never produces a fake user', () async {
      final h = _Harness()
        ..backend.on('POST /auth/login', 500, {'message': 'panic: nil pointer'})
        ..backend.offline.add('POST /auth/register/verify');

      final login = await h.repo.login(phone: '628199887766', password: 'x', rememberDevice: true);
      expect(login.isLeft, isTrue);
      expect(ErrorSanitizer.isTechnicalError(_message(login)), isFalse);

      // The old "123456" backdoor must be gone.
      final otp = await h.repo.verifyRegistration(phone: '628199887766', otpCode: '123456', rememberDevice: true);
      expect(otp.isLeft, isTrue);
      expect(await h.local.getCachedUser(), isNull);
    });

    test('token without a loadable profile discards the partial session', () async {
      final h = _Harness()
        ..backend.on('POST /auth/login', 200, _tokenBody)
        ..backend.on('GET /customers/me', 404, {'message': 'customer not found'});

      final result = await h.repo.login(phone: '628199887766', password: 'Nine2026!', rememberDevice: true);

      expect(result.isLeft, isTrue);
      expect(await h.local.getToken(), isNull);
    });

    test('register creates the account then sends the OTP, without a token', () async {
      final h = _Harness()
        ..backend.on('POST /auth/register', 200)
        ..backend.on('POST /auth/otp/send', 200);

      final result = await h.repo.register(
        name: 'Budi Santoso',
        phone: '628199887766',
        password: 'Nine2026!',
        email: 'budi@nine.id',
      );

      expect(result.isRight, isTrue);
      expect(h.backend.calls, ['POST /auth/register', 'POST /auth/otp/send']);
      expect(h.backend.requests.first.data, containsPair('confirm_password', 'Nine2026!'));
      expect(await h.local.getToken(), isNull);
    });

    test('duplicate phone on register is reported in Indonesian', () async {
      final h = _Harness()
        ..backend.on('POST /auth/register', 409, {'message': 'phone number already registered'});

      final result = await h.repo.register(name: 'Budi', phone: '628199887766', password: 'Nine2026!');

      expect(_message(result), contains('sudah terdaftar'));
      expect(h.backend.calls, ['POST /auth/register']);
    });

    test('password reset failure is not reported as sent', () async {
      final h = _Harness()..backend.offline.add('POST /auth/password/reset-request');

      final result = await h.repo.requestPasswordReset(identifier: '628199887766');

      expect(result.isLeft, isTrue);
    });

    test('confirmPasswordReset sends identifier, new_password and confirm_password', () async {
      final h = _Harness()
        ..backend.on('POST /auth/password/reset-confirm', 200, {'message': 'ok'});

      final result = await h.repo.confirmPasswordReset(
        identifier: '628199887766',
        newPassword: 'NewPassword2026!',
        confirmPassword: 'NewPassword2026!',
      );

      expect(result.isRight, isTrue);
      expect(h.backend.requests.last.path, '/auth/password/reset-confirm');
      expect(h.backend.requests.last.data, {
        'identifier': '628199887766',
        'new_password': 'NewPassword2026!',
        'confirm_password': 'NewPassword2026!',
      });
    });

    test('confirmPasswordReset failure returns sanitized failure', () async {
      final h = _Harness()
        ..backend.on('POST /auth/password/reset-confirm', 400, {
          'message': 'SQLSTATE[23505] duplicate key value',
        });

      final result = await h.repo.confirmPasswordReset(
        identifier: '628199887766',
        newPassword: 'NewPassword2026!',
        confirmPassword: 'NewPassword2026!',
      );

      expect(result.isLeft, isTrue);
      expect(ErrorSanitizer.isTechnicalError(_message(result)), isFalse);
    });

    test('getCurrentUser: no token → null; 401 → session cleared; offline → cached profile', () async {
      final h = _Harness();
      expect((await h.repo.getCurrentUser()).fold((_) => 'x', (u) => u), isNull);

      await h.local.saveToken('jwt-abc', persist: true);
      await h.local.saveCachedUser(UserModel.fromJson(_me['data']!['user']!));

      h.backend.offline.add('GET /customers/me');
      expect((await h.repo.getCurrentUser()).fold((_) => null, (u) => u?.name), 'Budi Santoso');

      h.backend.offline.clear();
      h.backend.on('GET /customers/me', 401, {'message': 'invalid or expired token'});
      expect((await h.repo.getCurrentUser()).fold((_) => 'x', (u) => u), isNull);
      expect(await h.local.getToken(), isNull);
    });
  });

  group('AuthBloc registration & OTP cooldown (F1-07)', () {
    test('register → OTP sent with 60s cooldown; early resend is blocked; verify signs in', () async {
      var now = DateTime(2026, 12, 10, 13);
      final h = _Harness()
        ..backend.on('POST /auth/register', 200)
        ..backend.on('POST /auth/otp/send', 200)
        ..backend.on('POST /auth/register/verify', 201, _tokenBody)
        ..backend.on('GET /customers/me', 200, _me);
      final bloc = h.bloc(now: () => now);
      addTearDown(bloc.close);

      bloc.add(const RegisterCustomerEvent(name: 'Budi', phone: '628199887766', password: 'Nine2026!'));
      await expectLater(bloc.stream, emitsThrough(predicate<AuthState>((s) => s.status == AuthStatus.otpSent)));
      expect(bloc.state.otpPhone, '628199887766');
      expect(bloc.state.otpResendAvailableAt, now.add(AuthBloc.otpResendCooldown));

      now = now.add(const Duration(seconds: 10));
      bloc.add(const ResendRegistrationOtpEvent());
      await expectLater(bloc.stream, emits(predicate<AuthState>((s) => s.errorMessage?.contains('Tunggu') ?? false)));
      expect(h.backend.calls.where((c) => c == 'POST /auth/otp/send').length, 1);

      now = now.add(const Duration(seconds: 60));
      bloc.add(const ResendRegistrationOtpEvent());
      await expectLater(bloc.stream, emitsThrough(predicate<AuthState>((s) => s.status == AuthStatus.otpSent)));
      expect(h.backend.calls.where((c) => c == 'POST /auth/otp/send').length, 2);

      bloc.add(const VerifyRegistrationOtpEvent(otpCode: '654321'));
      await expectLater(bloc.stream, emitsThrough(predicate<AuthState>((s) => s.status == AuthStatus.authenticated)));
      expect(bloc.state.user?.name, 'Budi Santoso');
      expect(bloc.state.otpPhone, isNull);
      expect(h.backend.requests.last.path, '/customers/me');
    });

    test('cancelling the OTP step returns to the form', () async {
      final h = _Harness()
        ..backend.on('POST /auth/register', 200)
        ..backend.on('POST /auth/otp/send', 200);
      final bloc = h.bloc();
      addTearDown(bloc.close);

      bloc.add(const RegisterCustomerEvent(name: 'Budi', phone: '628199887766', password: 'Nine2026!'));
      await expectLater(bloc.stream, emitsThrough(predicate<AuthState>((s) => s.otpPhone != null)));

      bloc.add(const CancelPendingRegistrationEvent());
      await expectLater(bloc.stream, emits(predicate<AuthState>((s) => s.otpPhone == null)));
    });
  });

  group('AuthBloc login, session, reset & logout', () {
    test('login success then logout', () async {
      final h = _Harness()
        ..backend.on('POST /auth/login', 200, _tokenBody)
        ..backend.on('GET /customers/me', 200, _me);
      final bloc = h.bloc();
      addTearDown(bloc.close);

      bloc.add(const LoginWithPhonePasswordEvent(phone: '628199887766', password: 'Nine2026!'));
      await expectLater(bloc.stream, emitsThrough(predicate<AuthState>((s) => s.status == AuthStatus.authenticated)));

      bloc.add(const LogoutEvent());
      await expectLater(bloc.stream, emits(predicate<AuthState>((s) => s.user == null)));
      expect(await h.local.getToken(), isNull);
    });

    test('login failure shows a friendly error, then feedback can be cleared', () async {
      final h = _Harness()..backend.on('POST /auth/login', 401, {'message': 'incorrect password'});
      final bloc = h.bloc();
      addTearDown(bloc.close);

      bloc.add(const LoginWithPhonePasswordEvent(phone: '628199887766', password: 'x'));
      await expectLater(bloc.stream, emitsThrough(predicate<AuthState>((s) => s.status == AuthStatus.error)));
      expect(bloc.state.errorMessage, 'Nomor WhatsApp atau kata sandi tidak sesuai.');

      bloc.add(const ClearAuthFeedbackEvent());
      await expectLater(bloc.stream, emits(predicate<AuthState>((s) => s.status == AuthStatus.unauthenticated)));
      expect(bloc.state.errorMessage, isNull);
    });

    test('check session restores a saved session', () async {
      FlutterSecureStorage.setMockInitialValues({'nine_auth_token': 'jwt-abc'});
      final h = _Harness()..backend.on('GET /customers/me', 200, _me);
      final bloc = h.bloc();
      addTearDown(bloc.close);

      bloc.add(const CheckAuthSessionEvent());
      await expectLater(bloc.stream, emitsThrough(predicate<AuthState>((s) => s.status == AuthStatus.authenticated)));
      expect(bloc.state.user?.name, 'Budi Santoso');
    });

    test('password reset success and failure', () async {
      final h = _Harness()..backend.on('POST /auth/password/reset-request', 200);
      final bloc = h.bloc();
      addTearDown(bloc.close);

      bloc.add(const RequestPasswordResetEvent('628199887766'));
      await expectLater(bloc.stream, emitsThrough(predicate<AuthState>((s) => s.status == AuthStatus.passwordResetSent)));
      expect(h.backend.requests.single.data, {'identifier': '628199887766'});

      h.backend.offline.add('POST /auth/password/reset-request');
      bloc.add(const RequestPasswordResetEvent('628199887766'));
      await expectLater(bloc.stream, emitsThrough(predicate<AuthState>((s) => s.status == AuthStatus.error)));
    });
  });

  group('Auth screens — form interaction', () {
    Future<AuthBloc> pump(WidgetTester tester, _Harness h, Widget screen) async {
      final bloc = h.bloc();
      addTearDown(bloc.close);
      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp(theme: AppTheme.lightTheme, home: screen),
        ),
      );
      await tester.pumpAndSettle();
      return bloc;
    }

    testWidgets('login validates input, then signs in', (tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = _Harness()
        ..backend.on('POST /auth/login', 200, _tokenBody)
        ..backend.on('GET /customers/me', 200, _me);
      final bloc = await pump(tester, h, const LoginScreen());

      await tester.tap(find.text('Masuk ke Akun'));
      await tester.pump();
      expect(find.text('Password akun wajib diisi'), findsOneWidget);
      expect(h.backend.requests, isEmpty);

      final fields = find.byType(EditableText);
      await tester.enterText(fields.at(0), '8199887766');
      await tester.enterText(fields.at(1), 'Nine2026!');
      await tester.tap(find.text('Masuk ke Akun'));
      await tester.pumpAndSettle();

      expect(bloc.state.status, AuthStatus.authenticated);
      expect(h.backend.requests.first.data, containsPair('customer_phone', '628199887766'));
    });

    testWidgets('register validates, then moves to the OTP step', (tester) async {
      tester.view.physicalSize = const Size(390, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = _Harness()
        ..backend.on('POST /auth/register', 200)
        ..backend.on('POST /auth/otp/send', 200);
      await pump(tester, h, const RegisterScreen());

      await tester.tap(find.text('Daftar & Kirim Kode OTP'));
      await tester.pump();
      expect(find.text('Nama lengkap minimal 3 karakter'), findsOneWidget);

      final fields = find.byType(EditableText);
      await tester.enterText(fields.at(0), 'Budi Santoso');
      await tester.enterText(fields.at(1), '8199887766');
      await tester.enterText(fields.at(2), 'budi@nine.id');
      await tester.enterText(fields.at(3), 'Nine2026!');
      await tester.tap(find.text('Daftar & Kirim Kode OTP'));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Verifikasi Nomor WhatsApp'), findsOneWidget);
      expect(h.backend.calls, ['POST /auth/register', 'POST /auth/otp/send']);
    });

    testWidgets('forgot password validates, then shows the sent notice', (tester) async {
      final h = _Harness()..backend.on('POST /auth/password/reset-request', 200);
      await pump(tester, h, const ForgotPasswordScreen());

      await tester.tap(find.text('Kirim Permintaan Reset'));
      await tester.pump();
      expect(h.backend.requests, isEmpty);

      await tester.enterText(find.byType(EditableText).first, 'budi@nine.id');
      await tester.tap(find.text('Kirim Permintaan Reset'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Permintaan terkirim'), findsOneWidget);
      expect(find.text('Sudah Verifikasi? Buat Password Baru'), findsOneWidget);
    });

    testWidgets('ResetPasswordConfirmScreen validates mismatch and submits confirm reset', (tester) async {
      final h = _Harness()
        ..backend.on('POST /auth/password/reset-confirm', 200, {'message': 'ok'});
      final bloc = h.bloc();
      addTearDown(bloc.close);

      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ResetPasswordConfirmScreen(initialIdentifier: '628199887766'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Mismatch password validation blocks submit
      final fields = find.byType(EditableText);
      await tester.enterText(fields.at(1), 'NineNewPass2026!');
      await tester.enterText(fields.at(2), 'DifferentPass!');
      await tester.ensureVisible(find.text('Simpan Password Baru'));
      await tester.tap(find.text('Simpan Password Baru'));
      await tester.pump();
      expect(find.text('Konfirmasi password tidak cocok'), findsOneWidget);
      expect(h.backend.requests, isEmpty);

      // Matching passwords submit to /auth/password/reset-confirm
      await tester.enterText(fields.at(2), 'NineNewPass2026!');
      await tester.ensureVisible(find.text('Simpan Password Baru'));
      await tester.tap(find.text('Simpan Password Baru'));
      await tester.pumpAndSettle();
      expect(h.backend.calls, contains('POST /auth/password/reset-confirm'));
    });
  });

  group('Auth screens (360x640, 390x844, 768x1024)', () {
    const viewports = {
      '360x640': Size(360, 640),
      '390x844': Size(390, 844),
      '768x1024': Size(768, 1024),
    };

    Future<void> pumpScreen(WidgetTester tester, AuthBloc bloc, Widget screen) async {
      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp(theme: AppTheme.lightTheme, home: screen),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final entry in viewports.entries) {
      testWidgets('render without overflow on ${entry.key}', (tester) async {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final h = _Harness()
          ..backend.on('POST /auth/register', 200)
          ..backend.on('POST /auth/otp/send', 200);
        final bloc = h.bloc();
        addTearDown(bloc.close);

        final errors = <String>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) => errors.add(details.toString());
        try {
          await pumpScreen(tester, bloc, const LoginScreen());
          expect(find.text('Masuk ke Akun Nine'), findsOneWidget);
          expect(find.text('Ingat perangkat ini'), findsOneWidget);
          expect(find.text('Lupa Password?'), findsOneWidget);
          expect(find.textContaining('Google'), findsNothing);
          expect(find.text('WhatsApp OTP'), findsNothing);

          await pumpScreen(tester, bloc, const RegisterScreen());
          expect(find.text('Bergabung dengan Nine®'), findsOneWidget);
          expect(find.textContaining('Google'), findsNothing);

          bloc.add(const RegisterCustomerEvent(name: 'Budi', phone: '628199887766', password: 'Nine2026!'));
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('Verifikasi Nomor WhatsApp'), findsOneWidget);
          expect(find.text('Ubah Data Pendaftaran'), findsOneWidget);
          bloc.add(const CancelPendingRegistrationEvent());
          await tester.pumpAndSettle();

          await pumpScreen(tester, bloc, const ForgotPasswordScreen());
          expect(find.text('Lupa Password'), findsOneWidget);
          expect(find.text('Kirim Permintaan Reset'), findsOneWidget);

          await pumpScreen(
            tester,
            bloc,
            const ResetPasswordConfirmScreen(initialIdentifier: '628199887766'),
          );
          expect(find.text('Buat Password Baru'), findsOneWidget);
          expect(find.text('Simpan Password Baru'), findsOneWidget);
        } finally {
          FlutterError.onError = prevOnError;
        }

        expect(errors, isEmpty, reason: errors.join('\n---\n'));
      });
    }
  });
}
