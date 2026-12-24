import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/blocs/auth_bloc.dart';
import 'features/home/presentation/blocs/home_bloc.dart';
import 'features/home/presentation/blocs/home_event.dart';
import 'features/mall/presentation/blocs/mall_bloc.dart';
import 'features/profile/presentation/blocs/profile_bloc.dart';
import 'features/smart_lighting/presentation/blocs/smart_lighting_bloc.dart';

class NineApp extends StatelessWidget {
  const NineApp({super.key});

  /// Edge to edge on Android and iOS: see-through bars with dark icons.
  static final _systemBars = SystemUiOverlayStyle.dark.copyWith(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  @override
  Widget build(BuildContext context) {
    ensureDependenciesRegistered();
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: sl<AuthBloc>()),
        BlocProvider.value(value: sl<ProfileBloc>()),
        BlocProvider.value(value: sl<MallBloc>()),
        BlocProvider.value(value: sl<SmartLightingBloc>()),
        BlocProvider<HomeBloc>(
          create: (_) => sl<HomeBloc>()..add(const LoadHomeCockpitEvent()),
        ),
      ],
      child: MaterialApp.router(
        title: 'Nine AutoSeries',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: AppRouter.router,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: _systemBars,
          // Follows the text size of the phone, up to where the layouts still hold.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.4,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
