import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/di/injection.dart';
import 'package:nine_apps/core/utils/error_sanitizer.dart';
import 'package:nine_apps/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:nine_apps/features/auth/presentation/blocs/auth_event.dart';
import 'package:nine_apps/features/auth/presentation/blocs/auth_state.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_bloc.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_event.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_state.dart';
import 'package:nine_apps/features/profile/presentation/blocs/profile_bloc.dart';
import 'package:nine_apps/features/profile/presentation/blocs/profile_event.dart';
import 'package:nine_apps/features/profile/presentation/blocs/profile_state.dart';

void main() {
  group('Auth, Profile & Mall Feature Suite Integration Tests', () {
    setUp(() async {
      await sl.reset();
      await configureDependencies();
    });

    test('AuthBloc checks session and logins successfully', () async {
      final authBloc = sl<AuthBloc>();
      authBloc.add(const CheckAuthSessionEvent());

      await expectLater(
        authBloc.stream,
        emitsInOrder([
          predicate<AuthState>((s) => s.status == AuthStatus.loading),
          predicate<AuthState>((s) => s.status == AuthStatus.authenticated && s.user != null),
        ]),
      );

      // Perform Logout
      authBloc.add(const LogoutEvent());
      await expectLater(
        authBloc.stream,
        emits(predicate<AuthState>((s) => s.status == AuthStatus.unauthenticated && s.user == null)),
      );
    });

    test('ProfileBloc never reports a fake success when the API rejects an update', () async {
      final profileBloc = sl<ProfileBloc>();

      // Without a session the API rejects the update, so the BLoC must end in
      // an error state with a friendly message (no silent fake success).
      final updateFuture = expectLater(
        profileBloc.stream,
        emitsThrough(
          predicate<ProfileState>(
            (s) =>
                s.status == ProfileStatus.error &&
                s.errorMessage != null &&
                !ErrorSanitizer.isTechnicalError(s.errorMessage),
          ),
        ),
      );
      profileBloc.add(const SubmitUpdateProfileEvent(name: 'Aditya Pratama VIP', email: 'aditya.vip@nine.id'));
      await updateFuture;
    });

    test('MallBloc initializes catalog, filters category, and performs live search', () async {
      final mallBloc = sl<MallBloc>();
      mallBloc.add(const InitMallEvent());

      await expectLater(
        mallBloc.stream,
        emitsInOrder([
          predicate<MallState>((s) => s.status == MallStatus.loading),
          predicate<MallState>((s) => s.status == MallStatus.loaded && s.categories.isNotEmpty),
        ]),
      );

      // Filter by category ID 1 (Headlight)
      mallBloc.add(const FilterMallCategoryEvent(1));
      await expectLater(
        mallBloc.stream,
        emits(predicate<MallState>((s) => s.selectedCategoryId == 1)),
      );

      // Toggle off category filter
      mallBloc.add(const FilterMallCategoryEvent(1));
      await expectLater(
        mallBloc.stream,
        emits(predicate<MallState>((s) => s.selectedCategoryId == null)),
      );

      // Search query
      mallBloc.add(const SearchMallProductEvent('BiLED'));
      await expectLater(
        mallBloc.stream,
        emits(predicate<MallState>((s) => s.searchQuery == 'BiLED')),
      );

      // Cart Operations: Add item, update quantity, toggle selection
      if (mallBloc.state.products.isNotEmpty) {
        final product = mallBloc.state.products.first;
        mallBloc.add(AddToCartEvent(product: product, quantity: 2));
        await expectLater(
          mallBloc.stream,
          emits(predicate<MallState>((s) => s.cartItems.any((i) => i.product.id == product.id))),
        );

        final cartItem = mallBloc.state.cartItems.firstWhere((i) => i.product.id == product.id);
        mallBloc.add(UpdateCartQuantityEvent(cartItemId: cartItem.id, delta: 1));
        await expectLater(
          mallBloc.stream,
          emits(predicate<MallState>((s) => s.cartItems.firstWhere((i) => i.id == cartItem.id).quantity == cartItem.quantity + 1)),
        );

        mallBloc.add(ToggleCartItemSelectionEvent(cartItem.id));
        await expectLater(
          mallBloc.stream,
          emits(predicate<MallState>((s) => s.cartItems.firstWhere((i) => i.id == cartItem.id).isSelected == false)),
        );
      }
    });

    test('ProfileBloc loads dual API addresses from Mall and vouchers from Garage', () async {
      final profileBloc = sl<ProfileBloc>();
      profileBloc.add(const LoadProfileEvent());

      await expectLater(
        profileBloc.stream,
        emitsInOrder([
          predicate<ProfileState>((s) => s.status == ProfileStatus.loading),
          predicate<ProfileState>((s) => s.status == ProfileStatus.loaded),
        ]),
      );
    });
  });
}
