import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../features/mall/presentation/blocs/mall_bloc.dart';
import 'nine_dock.dart';
import 'open_sheets.dart';

/// Master 4-Tab Navigation Shell
/// Houses the Floating Bottom Dock corresponding to D:\Q4 Planning\design\index.html (lines 362-396)
class MainNavigationShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainNavigationShell({
    super.key,
    required this.navigationShell,
  });

  static List<NineDockTab> _tabs(int cartCount) => [
        const NineDockTab(
          label: 'Home',
          icon: TablerIcons.home,
          activeIcon: TablerIcons.home_filled,
        ),
        const NineDockTab(
          label: 'Aksesoris',
          icon: TablerIcons.bulb,
          activeIcon: TablerIcons.bulb_filled,
        ),
        NineDockTab(
          label: 'Mall',
          icon: TablerIcons.basket,
          activeIcon: TablerIcons.basket_filled,
          badgeCount: cartCount,
        ),
        const NineDockTab(
          label: 'Profile',
          icon: TablerIcons.user,
          activeIcon: TablerIcons.user_filled,
        ),
      ];

  void _onTabSelected(int index) {
    unawaited(HapticFeedback.lightImpact());
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = context.select<MallBloc, int>((b) => b.state.cartTotalQuantity);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      resizeToAvoidBottomInset: false,
      extendBody: true,
      // Pages leave room for the dock themselves (AppSpacing.dockBottomBuffer).
      body: MediaQuery(data: MediaQuery.of(context), child: navigationShell),
      // In this slot, so snack bars float above the dock instead of over it.
      bottomNavigationBar: ValueListenableBuilder(
        valueListenable: openSheets,
        builder: (context, sheets, dock) => IgnorePointer(
          ignoring: sheets > 0,
          child: AnimatedSlide(
            offset: Offset(0, sheets > 0 ? 1.4 : 0),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: dock,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Center(
              heightFactor: 1,
              child: NineDock(
                tabs: _tabs(cartCount),
                currentIndex: navigationShell.currentIndex,
                onSelect: _onTabSelected,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
