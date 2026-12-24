import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/whatsapp_launcher.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/mall_entities.dart';
import '../blocs/mall_bloc.dart';
import '../blocs/mall_catalog_cubit.dart';
import '../blocs/mall_event.dart';
import '../blocs/mall_state.dart';
import '../mall_category_args.dart';
import '../widgets/mall_home_sections.dart';
import '../widgets/mall_shared_widgets.dart';

/// SCR-10: Mall home. Header and theme follow the prototype, sections and their
/// order follow the web shop (`Frontend-Mall/app/pages/index.vue`).
class MallLandingScreen extends StatefulWidget {
  const MallLandingScreen({super.key});

  @override
  State<MallLandingScreen> createState() => _MallLandingScreenState();
}

class _MallLandingScreenState extends State<MallLandingScreen> {
  static const _searchDelay = Duration(milliseconds: 350);

  /// Pages loaded by scrolling before the customer has to ask for more.
  static const _autoPages = 3;

  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  late final MallBloc _mall = context.read<MallBloc>();

  /// Search and category results, replacing the sections while active.
  late final _results = MallCatalogCubit(_mall.getCatalogUseCase);

  /// "Semua Produk" at the end of the page.
  late final _catalog = MallCatalogCubit(_mall.getCatalogUseCase);
  Timer? _searchTimer;
  int? _categoryId;
  bool _showBackToTop = false;

  bool get _isFiltering => _categoryId != null || _searchController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _seedCatalog(_mall.state);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    unawaited(_results.close());
    unawaited(_catalog.close());
    super.dispose();
  }

  void _seedCatalog(MallState state) => _catalog.seed(
        MallCatalogQuery(warehouseId: state.selectedWarehouse?.id),
        state.catalog,
      );

  void _onScroll() {
    final position = _scrollController.position;
    final showTop = position.pixels > 1200;
    if (showTop != _showBackToTop) setState(() => _showBackToTop = showTop);
    if (position.userScrollDirection == ScrollDirection.forward) return;
    if (position.extentAfter > 600) return;
    final list = _isFiltering ? _results : _catalog;
    if (list.state.query.page < _autoPages) unawaited(list.loadMore());
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _searchTimer?.cancel();
    _searchTimer = Timer(_searchDelay, _loadResults);
  }

  void _selectCategory(int? id) {
    setState(() => _categoryId = id);
    _loadResults();
  }

  void _resetFilter() {
    _searchController.clear();
    _selectCategory(null);
  }

  void _loadResults() {
    _searchTimer?.cancel();
    if (!_isFiltering) return _results.clear();
    unawaited(
      _results.load(
        MallCatalogQuery(
          categoryIds: [?_categoryId],
          search: _searchController.text,
          warehouseId: _mall.state.selectedWarehouse?.id,
        ),
      ),
    );
  }

  void _openProduct(MallProductEntity product) => unawaited(
        context.push(RouteNames.mallProductDetailPath(product.id), extra: product),
      );

  void _openCatalog(MallCategoryArgs args, {int categoryId = 0}) =>
      unawaited(context.push(RouteNames.mallCategoryPath(categoryId), extra: args));

  void _onMallChanged(BuildContext context, MallState state) {
    final tracking = state.shipmentTracking;
    if (tracking != null) {
      showMallShipment(context, tracking);
    } else if (state.trackingError != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(state.trackingError!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<MallBloc, MallState>(
          listenWhen: (a, b) =>
              a.shipmentTracking != b.shipmentTracking || a.trackingError != b.trackingError,
          listener: _onMallChanged,
        ),
        BlocListener<MallBloc, MallState>(
          listenWhen: (a, b) =>
              a.catalog != b.catalog || a.selectedWarehouse != b.selectedWarehouse,
          listener: (_, state) {
            _seedCatalog(state);
            if (_isFiltering) _loadResults();
          },
        ),
      ],
      child: BlocBuilder<MallBloc, MallState>(
        builder: (context, state) => Scaffold(
          backgroundColor: AppColors.canvas,
          floatingActionButton: _showBackToTop
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 84),
                  child: NineSquareIconButton(
                    icon: TablerIcons.arrow_up,
                    tooltip: 'Kembali ke atas',
                    filled: true,
                    onPressed: () => unawaited(
                      _scrollController.animateTo(
                        0,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOut,
                      ),
                    ),
                  ),
                )
              : null,
          body: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              _mall.add(const InitMallEvent());
              await _mall.stream
                  .firstWhere((s) => s.status != MallStatus.loading)
                  .timeout(const Duration(seconds: 20), onTimeout: () => _mall.state);
            },
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(child: _buildHeader(context, state)),
                if (_isFiltering) ..._buildResults(state) else ..._buildSections(context, state),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.dockBottomBuffer),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, MallState state) {
    final categories = [
      for (final parent in state.categories)
        ...(parent.children.isEmpty ? [parent] : parent.children),
    ];
    return NinePatternHeader(
      title: 'Nine Mall Official Store',
      subtitle: '100% Suku Cadang Resmi & Garansi Nasional',
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      actions: [
        Semantics(
          button: true,
          label: 'Riwayat Pesanan Mall',
          child: NineSpringTap(
            onTap: () => unawaited(context.push(RouteNames.orderHistory)),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.textInverse.withValues(alpha: 0.1),
                borderRadius: AppRadius.squircleRadius,
                border: Border.all(color: AppColors.textInverse.withValues(alpha: 0.15)),
              ),
              child: const Icon(TablerIcons.history, color: AppColors.textInverse, size: 19),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.space2),
        MallHeaderCartButton(
          count: state.cartTotalQuantity,
          onDark: true,
          onTap: () => unawaited(context.push(RouteNames.mallCart)),
        ),
      ],
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSearchField(),
          if (categories.isNotEmpty) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  MallFilterPill(
                    label: 'Semua',
                    onDark: true,
                    selected: _categoryId == null,
                    onTap: () => _selectCategory(null),
                  ),
                  for (final category in categories) ...[
                    const SizedBox(width: 8),
                    MallFilterPill(
                      label: category.name,
                      onDark: true,
                      selected: _categoryId == category.id,
                      onTap: () => _selectCategory(category.id),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.only(left: 16, right: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.squircleRadius,
      ),
      child: Row(
        children: [
          const Icon(TablerIcons.search, size: 18, color: AppColors.ink),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              onSubmitted: (_) => _loadResults(),
              textInputAction: TextInputAction.search,
              style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                hintText: 'Cari BiLED, foglamp, klakson...',
                hintStyle: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (_searchController.text.isNotEmpty)
            IconButton(
              tooltip: 'Hapus pencarian',
              icon: const Icon(TablerIcons.x, size: 16, color: AppColors.ink),
              onPressed: () {
                _searchController.clear();
                setState(() {});
                _loadResults();
              },
            ),
        ],
      ),
    );
  }

  // ---- Search and category results -----------------------------------------

  List<Widget> _buildResults(MallState mall) {
    return [
      _box(
        top: 24,
        child: BlocBuilder<MallCatalogCubit, MallCatalogState>(
          bloc: _results,
          builder: (context, state) => Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HASIL KATALOG',
                      style: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      state.status == MallCatalogStatus.loaded
                          ? '${state.total} produk ditemukan'
                          : 'Mencari produk…',
                      style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: _resetFilter,
                iconAlignment: IconAlignment.end,
                icon: const Icon(TablerIcons.x, size: 13, color: AppColors.ink),
                label: Text(
                  'Reset',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      MallCatalogSliver(cubit: _results, onOpen: _openProduct),
    ];
  }

  // ---- Home sections -------------------------------------------------------

  Widget _box({required Widget child, double top = 24}) => SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, top, 16, 0),
          child: child,
        ),
      );

  List<Widget> _buildSections(BuildContext context, MallState state) {
    if (state.status == MallStatus.error && state.products.isEmpty) {
      return [
        _box(
          child: MallMessageCard(
            icon: TablerIcons.cloud_off,
            title: 'Katalog Belum Tersedia',
            message: state.errorMessage ?? 'Koneksi ke server Nine Mall sedang terganggu.',
            onAction: () => _mall.add(const InitMallEvent()),
          ),
        ),
      ];
    }
    final loading = state.isInitialLoading;
    return [
      _box(child: MallBannerCarousel(banners: state.carousels)),
      if (state.warehouses.isNotEmpty) _box(top: 12, child: const MallWarehouseBar()),
      _box(top: 12, child: const MallAwbTracker()),
      if (state.categories.isNotEmpty)
        _box(
          child: MallExploreSection(
            onOpen: _openProduct,
            onSeeAll: (category) => _openCatalog(
              MallCategoryArgs(title: category.name),
              categoryId: category.id,
            ),
          ),
        ),
      if (state.vouchers.isNotEmpty) _box(child: MallVoucherSection(vouchers: state.vouchers)),
      if (loading)
        _box(child: const MallProductGridSkeleton())
      else if (state.newArrivals.isNotEmpty)
        _box(
          child: MallProductSection(
            title: 'PRODUK TERBARU',
            products: state.newArrivals.take(4).toList(),
            onOpen: _openProduct,
            onSeeAll: () => _openCatalog(
              const MallCategoryArgs(title: 'Produk Terbaru', newestFirst: true),
            ),
          ),
        ),
      _box(child: MallGarageBanner(onTap: () => unawaited(context.push(RouteNames.garage)))),
      if (state.videos.isNotEmpty) _box(child: MallVideoSection(videos: state.videos)),
      if (state.flashSaleProducts.isNotEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 24),
            child: MallFlashSaleSection(
              products: state.flashSaleProducts,
              onOpen: _openProduct,
              onExpired: () => _mall.add(const InitMallEvent()),
            ),
          ),
        ),
      if (state.highlights.isNotEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 24),
            child: MallHighlightSection(highlights: state.highlights, onOpen: _openProduct),
          ),
        ),
      if (state.popularProducts.isNotEmpty)
        _box(
          child: MallProductSection(
            title: 'PRODUK TERLARIS',
            products: state.popularProducts,
            onOpen: _openProduct,
            onSeeAll: () => _openCatalog(
              const MallCategoryArgs(title: 'Produk Terlaris', popularFirst: true),
            ),
          ),
        ),
      _box(
        child: MallConsultBanner(
          onTap: () => unawaited(
            WhatsappLauncher.openCare(
              context,
              message: 'Halo Nine, saya ingin konsultasi produk di Nine Mall.',
            ),
          ),
        ),
      ),
      if (!loading) ...[
        _box(child: const MallSectionTitle('SEMUA PRODUK')),
        MallCatalogSliver(cubit: _catalog, onOpen: _openProduct),
      ],
      _box(child: MallAssuranceBanner(onTap: () => unawaited(context.push(RouteNames.garage)))),
    ];
  }
}

void showMallShipment(BuildContext context, MallShipmentTrackingEntity tracking) => unawaited(
      NineBottomSheet.show<void>(
        context: context,
        title: 'Status Pengiriman',
        child: NineKeyValueTable(
          rows: [
            NineKeyValueRowData(label: 'Nomor Resi', value: tracking.awbNumber),
            NineKeyValueRowData(label: 'Ekspedisi', value: tracking.courier),
            NineKeyValueRowData(
              label: 'Status',
              value: tracking.status,
              valueTone: NineTone.green,
            ),
            NineKeyValueRowData(label: 'Lokasi Terakhir', value: tracking.lastLocation),
          ],
        ),
      ),
    );

