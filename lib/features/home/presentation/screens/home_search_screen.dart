import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/entities/global_search_entity.dart';
import '../blocs/global_search_bloc.dart';
import '../blocs/global_search_event.dart';
import '../blocs/global_search_state.dart';
import '../widgets/home_coming_soon_state.dart';

/// SCR-02B: Global Search Screen (`screen-home-search`).
/// Supports scope filtering (Semua, Produk Mall, Bengkel, Perangkat IoT),
/// popular queries, quick explore shortcuts, and live O(n) search results.
class HomeSearchScreen extends StatefulWidget {
  const HomeSearchScreen({super.key});

  @override
  State<HomeSearchScreen> createState() => _HomeSearchScreenState();
}

class _HomeSearchScreenState extends State<HomeSearchScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyPopularQuery(String query) {
    unawaited(HapticFeedback.lightImpact());
    _searchController.text = query;
    _searchController.selection = TextSelection.collapsed(offset: query.length);
    context.read<GlobalSearchBloc>().add(UpdateSearchQueryEvent(query));
  }

  void _closeScreen() {
    unawaited(HapticFeedback.lightImpact());
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      unawaited(Navigator.of(context).maybePop());
    }
  }

  void _openDestination(SearchDestination destination) => _openRoute(switch (destination) {
        SearchDestination.mallCatalog => RouteNames.mall,
        SearchDestination.garageBooking => RouteNames.garage,
        SearchDestination.ticketLookup => RouteNames.ticketLookup,
        SearchDestination.accessories => RouteNames.accessories,
        SearchDestination.smartLampStudio => RouteNames.smartLampStudio,
      });

  void _openRoute(String route) {
    unawaited(HapticFeedback.lightImpact());
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    if (route == RouteNames.mall ||
        route == RouteNames.accessories ||
        route == RouteNames.profile ||
        route == RouteNames.home) {
      router.go(route);
    } else {
      unawaited(router.push(route));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: BlocBuilder<GlobalSearchBloc, GlobalSearchState>(
          builder: (context, state) {
            return Column(
              children: [
                _SearchHeader(
                  controller: _searchController,
                  selectedScope: state.selectedScope,
                  onBack: _closeScreen,
                  onQueryChanged: (value) => context
                      .read<GlobalSearchBloc>()
                      .add(UpdateSearchQueryEvent(value)),
                  onClear: () => context
                      .read<GlobalSearchBloc>()
                      .add(const ClearSearchQueryEvent()),
                  onScopeSelected: (scope) {
                    unawaited(HapticFeedback.lightImpact());
                    context.read<GlobalSearchBloc>().add(SelectSearchScopeEvent(scope));
                  },
                ),
                Expanded(
                  child: _SearchBody(
                    state: state,
                    onTapPopular: _applyPopularQuery,
                    onNavigate: _openRoute,
                    onOpenResult: _openDestination,
                    onRetry: () => context
                        .read<GlobalSearchBloc>()
                        .add(const LoadGlobalSearchEvent()),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SearchHeader extends StatelessWidget {
  final TextEditingController controller;
  final SearchScope selectedScope;
  final VoidCallback onBack;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClear;
  final ValueChanged<SearchScope> onScopeSelected;

  const _SearchHeader({
    required this.controller,
    required this.selectedScope,
    required this.onBack,
    required this.onQueryChanged,
    required this.onClear,
    required this.onScopeSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.space3,
        AppSpacing.screenGutter,
        AppSpacing.space3,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              NineBackButton(onPressed: onBack),
              const SizedBox(width: AppSpacing.space2),
              Expanded(
                child: NineSearchField(
                  controller: controller,
                  placeholder: 'Cari produk, bengkel, GPS, LED...',
                  roundedPill: false,
                  onChanged: onQueryChanged,
                  onClear: onClear,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space3),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _ScopeChip(
                  label: 'Semua',
                  isSelected: selectedScope == SearchScope.all,
                  onTap: () => onScopeSelected(SearchScope.all),
                ),
                const SizedBox(width: AppSpacing.space2),
                _ScopeChip(
                  label: 'Produk Mall',
                  isSelected: selectedScope == SearchScope.product,
                  onTap: () => onScopeSelected(SearchScope.product),
                ),
                const SizedBox(width: AppSpacing.space2),
                _ScopeChip(
                  label: 'Bengkel',
                  isSelected: selectedScope == SearchScope.garage,
                  onTap: () => onScopeSelected(SearchScope.garage),
                ),
                const SizedBox(width: AppSpacing.space2),
                _ScopeChip(
                  label: 'Perangkat IoT',
                  isSelected: selectedScope == SearchScope.iot,
                  onTap: () => onScopeSelected(SearchScope.iot),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScopeChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ScopeChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return NineSpringTap(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surfaceSubtle,
          borderRadius: AppRadius.pillRadius,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? AppColors.obsidian : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SearchBody extends StatelessWidget {
  final ValueChanged<SearchDestination> onOpenResult;
  final GlobalSearchState state;
  final ValueChanged<String> onTapPopular;
  final ValueChanged<String> onNavigate;
  final VoidCallback onRetry;

  const _SearchBody({
    required this.state,
    required this.onTapPopular,
    required this.onNavigate,
    required this.onOpenResult,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (state.status == SearchLoadStatus.loading) {
      return const NineScreenLoading(message: 'Memuat katalog pencarian...');
    }
    if (state.status == SearchLoadStatus.unavailable) {
      return HomeComingSoonState(
        message: state.errorMessage ?? 'Pencarian global segera hadir.',
      );
    }
    if (state.status == SearchLoadStatus.error) {
      return Center(
        child: NineErrorState(
          title: 'Pencarian Gagal Dimuat',
          message: state.errorMessage ?? 'Silakan coba lagi.',
          onRetry: onRetry,
        ),
      );
    }

    if (state.isDiscoveryMode) {
      return _DiscoveryView(
        popularQueries: state.popularQueries,
        onTapPopular: onTapPopular,
        onNavigate: onNavigate,
      );
    }

    return _SearchResultsView(
      results: state.filteredItems,
      query: state.query,
      onNavigate: onOpenResult,
    );
  }
}

class _DiscoveryView extends StatelessWidget {
  final List<String> popularQueries;
  final ValueChanged<String> onTapPopular;
  final ValueChanged<String> onNavigate;

  const _DiscoveryView({
    required this.popularQueries,
    required this.onTapPopular,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NineSectionHeader(title: 'Pencarian Populer'),
          const SizedBox(height: AppSpacing.space3),
          Wrap(
            spacing: AppSpacing.space2,
            runSpacing: AppSpacing.space2,
            children: popularQueries.map((query) {
              return NineSpringTap(
                onTap: () => onTapPopular(query),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.pillRadius,
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        TablerIcons.trending_up,
                        size: 14,
                        color: AppColors.primaryDark,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        query,
                        style: AppTextStyles.labelMedium.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.space6),
          const NineSectionHeader(title: 'Jelajahi Cepat'),
          const SizedBox(height: AppSpacing.space3),
          NineActivityTile(
            icon: TablerIcons.shopping_bag,
            title: 'Katalog Resmi Nine Mall',
            subtitle: 'BiLED Projector, Foglamp, Klakson & Aksesoris OEM',
            statusTag: const FittedBox(
              fit: BoxFit.scaleDown,
              child: NineStatusPill(
                label: 'Official',
                surface: NineStatusSurface.soft,
                borderless: true,
              ),
            ),
            onTap: () => onNavigate(RouteNames.mall),
          ),
          const SizedBox(height: AppSpacing.space2),
          NineActivityTile(
            icon: TablerIcons.calendar_check,
            title: 'Booking Servis Nine Garage',
            subtitle: 'Pasang BiLED, Spooring, Kelistrikan & Garansi Resmi',
            statusTag: const FittedBox(
              fit: BoxFit.scaleDown,
              child: NineStatusPill(
                label: '3 Cabang',
                tone: NineTone.info,
                surface: NineStatusSurface.soft,
                borderless: true,
              ),
            ),
            onTap: () => onNavigate(RouteNames.garage),
          ),
          const SizedBox(height: AppSpacing.space2),
          NineActivityTile(
            icon: TablerIcons.devices,
            title: 'Pusat Perangkat & Telemetri IoT',
            subtitle: 'GPS Tracker 4G, Dashcam 4K & Smart Lamp BLE',
            statusTag: const FittedBox(
              fit: BoxFit.scaleDown,
              child: NineStatusPill(
                label: 'Terhubung',
                tone: NineTone.success,
                surface: NineStatusSurface.soft,
                borderless: true,
              ),
            ),
            onTap: () => onNavigate(RouteNames.accessories),
          ),
        ],
      ),
    );
  }
}

class _SearchResultsView extends StatelessWidget {
  final List<SearchResultItemEntity> results;
  final String query;
  final ValueChanged<SearchDestination> onNavigate;

  const _SearchResultsView({
    required this.results,
    required this.query,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space6),
          child: NineEmptyState(
            icon: const Icon(TablerIcons.search_off),
            title: 'Hasil Tidak Ditemukan',
            description: query.trim().isEmpty
                ? 'Belum ada item untuk kategori ini.'
                : 'Tidak ada hasil yang cocok untuk "$query". Coba kata kunci lain.',
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      itemCount: results.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.space2),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space1),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'HASIL PENCARIAN',
                  style: AppTextStyles.labelSmall.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '${results.length} ditemukan',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          );
        }

        final item = results[index - 1];
        final price = item.price;
        return NineActivityTile(
          icon: _scopeIcon(item.scope),
          title: item.title,
          description: price != null ? CurrencyFormatter.format(price) : null,
          subtitle: item.subtitle,
          statusTag: FittedBox(
            fit: BoxFit.scaleDown,
            child: NineStatusPill(
              label: item.badgeLabel,
              tone: _scopeTone(item.scope),
              surface: NineStatusSurface.soft,
              borderless: true,
            ),
          ),
          onTap: () => onNavigate(item.destination),
        );
      },
    );
  }

  IconData _scopeIcon(SearchScope scope) => switch (scope) {
        SearchScope.product => TablerIcons.shopping_bag,
        SearchScope.garage => TablerIcons.tool,
        SearchScope.iot => TablerIcons.cpu,
        SearchScope.all => TablerIcons.search,
      };

  NineTone _scopeTone(SearchScope scope) => switch (scope) {
        SearchScope.product => NineTone.green,
        SearchScope.garage => NineTone.info,
        SearchScope.iot => NineTone.success,
        SearchScope.all => NineTone.neutral,
      };
}
