import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../../shared/widgets/layout/section_title.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/entities/global_search_entity.dart';
import '../blocs/global_search_bloc.dart';
import '../blocs/global_search_event.dart';
import '../blocs/global_search_state.dart';
import '../widgets/home_coming_soon_state.dart';
import '../../../../shared/widgets/controls/filter_pill.dart';
import '../../../../shared/widgets/layout/centered_message.dart';
import '../../../../shared/widgets/layout/message_card.dart';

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
                child: NineSearchInput(
                  controller: controller,
                  hint: 'Cari produk, bengkel, GPS, LED...',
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
              spacing: AppSpacing.space2,
              children: [
                for (final (scope, label) in const [
                  (SearchScope.all, 'Semua'),
                  (SearchScope.product, 'Produk Mall'),
                  (SearchScope.garage, 'Bengkel'),
                  (SearchScope.iot, 'Perangkat IoT'),
                ])
                  FilterPill(
                    label: label,
                    selected: selectedScope == scope,
                    onTap: () => onScopeSelected(scope),
                  ),
              ],
            ),
          ),
        ],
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
        child: NineMessageCard.error(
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
          const SectionTitle('Pencarian Populer'),
          Wrap(
            spacing: AppSpacing.space2,
            children: [
              for (final query in popularQueries)
                FilterPill(label: query, selected: false, onTap: () => onTapPopular(query)),
            ],
          ),
          const SizedBox(height: AppSpacing.space6),
          const SectionTitle('Jelajahi Cepat'),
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
      return CenteredMessage(
        child: NineMessageCard(
          icon: TablerIcons.search_off,
          title: 'Hasil Tidak Ditemukan',
          message: query.trim().isEmpty
              ? 'Belum ada item untuk kategori ini.'
              : 'Tidak ada hasil yang cocok untuk "$query". Coba kata kunci lain.',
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
                  'Hasil Pencarian',
                  style: AppTextStyles.labelSmall.copyWith(
                    fontWeight: FontWeight.w700,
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
