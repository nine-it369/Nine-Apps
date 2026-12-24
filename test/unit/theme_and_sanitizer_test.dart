import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/errors/exceptions.dart';
import 'package:nine_apps/core/theme/app_colors.dart';
import 'package:nine_apps/core/theme/app_text_styles.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/core/utils/error_sanitizer.dart';
import 'package:nine_apps/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:nine_apps/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:nine_apps/features/auth/domain/entities/whatsapp_verification.dart';
import 'package:nine_apps/features/auth/data/models/user_model.dart';
import 'package:nine_apps/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:nine_apps/features/mall/data/datasources/mall_remote_datasource.dart';
import 'package:nine_apps/features/mall/data/models/mall_models.dart';
import 'package:nine_apps/features/mall/domain/entities/mall_entities.dart';
import 'package:nine_apps/features/mall/data/repositories/mall_repository_impl.dart';
import 'package:nine_ui_app/nine_ui.dart';

class _FailingAuthRemoteDataSource implements IAuthRemoteDataSource {
  @override
  Future<UserModel> getCurrentUser() =>
      throw const ServerException(message: 'SQLSTATE[23505] unique violation', statusCode: 500);

  @override
  Future<String> login({required String phone, required String password}) =>
      throw const NetworkException('SocketException: Connection refused');

  @override
  Future<String> register({
    required String name,
    required String phone,
    required String password,
    String? email,
    required AuthChannel channel,
  }) =>
      throw const ServerException(message: 'DioException [bad response]: status code 500', statusCode: 500);

  @override
  Future<WhatsappVerificationStatus> getVerificationStatus({
    required String phone,
    required AuthChannel channel,
  }) =>
      throw const NetworkException('SocketException: Connection refused');

  @override
  Future<String> verifyRegistration({required String phone, required String verificationToken, required AuthChannel channel}) =>
      throw const ServerException(message: 'SQLSTATE[42P01] undefined table', statusCode: 400);

  @override
  Future<void> requestPasswordReset({
    required String identifier,
    required AuthChannel channel,
  }) =>
      throw const ServerException(message: 'panic: nil pointer dereference', statusCode: 400);

  @override
  Future<void> confirmPasswordReset({
    required String identifier,
    required String newPassword,
    required String confirmPassword,
    required AuthChannel channel,
  }) =>
      throw const ServerException(message: 'panic: nil pointer dereference', statusCode: 400);
}

class _MemoryAuthLocalDataSource implements IAuthLocalDataSource {
  String? _token;
  UserModel? _user;

  @override
  Future<void> clearSession() async {
    _token = null;
    _user = null;
  }

  @override
  Future<UserModel?> getCachedUser() async => _user;

  @override
  Future<String?> getToken() async => _token;

  @override
  Future<void> saveCachedUser(UserModel user) async => _user = user;

  @override
  Future<void> saveToken(String token, {required bool persist}) async => _token = token;
}

class _FailingMallRemoteDataSource implements IMallRemoteDataSource {
  @override
  Future<List<MallCarouselModel>> getCarousels() => throw Exception('DioException');

  @override
  Future<List<MallCategoryModel>> getCategories() => throw Exception('DioException');

  @override
  Future<List<MallWarehouseModel>> getWarehouses() => throw Exception('DioException');

  @override
  Future<MallCatalogPage> getVariants(MallCatalogQuery query) =>
      throw const ServerException(message: 'pq: relation "variants" does not exist', statusCode: 500);

  @override
  Future<List<MallHighlightModel>> getHighlights() => throw Exception('DioException');

  @override
  Future<List<MallCartItemModel>> getCart() => throw Exception('DioException');

  @override
  Future<void> addToCart(CartItemEntity item) => throw Exception('DioException');

  @override
  Future<void> updateCartQuantity(int cartId, int quantity) => throw Exception('DioException');

  @override
  Future<void> setCartChecked(int cartId, {required bool isChecked}) => throw Exception('DioException');

  @override
  Future<void> removeCartItem(int cartId) => throw Exception('DioException');

  @override
  Future<MallProductModel> getVariantDetail(int id, {int? warehouseId}) =>
      throw Exception('DioException');

  @override
  Future<List<MallProductModel>> getFlashSaleVariants({
    int? warehouseId,
    int limit = 8,
  }) =>
      throw Exception('DioException');

  @override
  Future<List<MallVideoModel>> getVideos() => throw Exception('DioException');

  @override
  Future<List<MallVoucherModel>> getVouchers() => throw Exception('DioException');

  @override
  Future<List<MallProductReviewModel>> getVariantReviews(
    String slug, {
    int page = 1,
    int limit = 10,
  }) =>
      throw Exception('DioException');

  @override
  Future<MallPaymentSessionModel> createOrderAndPayment(
    MallCheckoutRequest request,
  ) =>
      throw Exception('DioException');

  @override
  Future<List<MallPaymentMethodModel>> getPaymentMethods() => throw Exception('DioException');

  @override
  Future<MallOrderPreviewModel> previewOrder(MallCheckoutRequest request) =>
      throw Exception('DioException');

  @override
  Future<MallPaymentSessionModel> getPayment(String orderNumber) =>
      throw Exception('DioException');

  @override
  Future<MallShipmentTrackingModel> trackShipment(String awbOrOrderNumber) =>
      throw Exception('DioException');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Fase 0 Foundation — AppTheme & NineThemeData Unification', () {
    test('AppTheme.lightTheme registers NineThemeData with Agents.md HIG tokens', () {
      final theme = AppTheme.lightTheme;
      final ext = theme.extension<NineThemeData>();

      expect(ext, isNotNull);
      expect(theme.scaffoldBackgroundColor, AppColors.canvas);
      expect(ext!.canvas, AppColors.canvas);
      expect(ext.obsidian, AppColors.obsidian);
      expect(ext.obsidianSurface, AppColors.obsidianSurface);
      expect(ext.primary, AppColors.primary);
      expect(ext.prefersBorderlessTags, isTrue);
      // One typeface; codes only add tabular digits.
      expect(AppTextStyles.bodyMedium.fontFamily, 'InstrumentSans');
      expect(AppTextStyles.mono.fontFamily, 'InstrumentSans');
      expect(AppTextStyles.mono.fontFeatures, contains(const FontFeature.tabularFigures()));
    });
  });

  group('Fase 0 Foundation — ErrorSanitizer Repository Guardrails', () {
    test('AuthRepositoryImpl never leaks raw SocketException or DioException messages', () async {
      final repo = AuthRepositoryImpl(
        remoteDataSource: _FailingAuthRemoteDataSource(),
        localDataSource: _MemoryAuthLocalDataSource(),
      );

      final loginRes = await repo.login(phone: '08123456789', password: 'secret', rememberDevice: false);
      expect(loginRes.isLeft, isTrue);
      final loginMsg = loginRes.fold((f) => f.message, (_) => '');
      expect(ErrorSanitizer.isTechnicalError(loginMsg), isFalse);

      final regRes = await repo.register(
        name: 'Aditya',
        phone: '08123456789',
        password: 'secret',
        channel: AuthChannel.garage,
      );
      expect(regRes.isLeft, isTrue);
      final regMsg = regRes.fold((f) => f.message, (_) => '');
      expect(ErrorSanitizer.isTechnicalError(regMsg), isFalse);
    });

    test('MallRepositoryImpl sanitizes SQL/PQ exceptions on getVariants', () async {
      final repo = MallRepositoryImpl(_FailingMallRemoteDataSource());
      final res = await repo.getVariants(const MallCatalogQuery());

      expect(res.isLeft, isTrue);
      final msg = res.fold((f) => f.message, (_) => '');
      expect(msg.toLowerCase().contains('pq:'), isFalse);
      expect(ErrorSanitizer.isTechnicalError(msg), isFalse);
    });
  });
}
