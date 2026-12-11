import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/mall_entities.dart';
import '../blocs/mall_bloc.dart';
import '../blocs/mall_event.dart';
import '../blocs/mall_state.dart';
import '../widgets/mall_shared_widgets.dart';

/// SCR-10B: Dedicated Mall Category Screen (`/mall/category/:id`).
class MallCategoryScreen extends StatefulWidget {
  final int categoryId;
  final String? categoryTitle;

  const MallCategoryScreen({
    super.key,
    required this.categoryId,
    this.categoryTitle,
  });

  @override
  State<MallCategoryScreen> createState() => _MallCategoryScreenState();
}

class _MallCategoryScreenState extends State<MallCategoryScreen> {
  MallSortOption _sortOption = MallSortOption.all;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MallBloc, MallState>(
      builder: (context, mallState) {
        final resolvedTitle = _resolveCategoryTitle(mallState);
        final products = mallState.sortedProductsForCategory(
          categoryId: widget.categoryId > 0 ? widget.categoryId : null,
          sort: _sortOption,
        );

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SafeArea(
            child: Column(
              children: [
                _buildTopBar(context, resolvedTitle, mallState.cartTotalQuantity),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenGutter,
                      AppSpacing.space2,
                      AppSpacing.screenGutter,
                      AppSpacing.space8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (mallState.warehouses.isNotEmpty) ...[
                          _buildWarehouseBar(context, mallState),
                          const SizedBox(height: AppSpacing.space3),
                        ],
                        _buildSortPills(),
                        const SizedBox(height: AppSpacing.space3),
                        if (products.isEmpty)
                          NineEmptyState(
                            title: 'Belum Ada Produk di Kategori Ini',
                            description: _sortOption == MallSortOption.inStock
                                ? 'Stok sedang kosong di gudang terpilih. Coba pilih gudang lain.'
                                : 'Produk untuk kategori ini akan segera tersedia.',
                            icon: const NineIconBox(
                              icon: Icon(TablerIcons.package_off),
                              size: NineSize.xl,
                            ),
                            action: _sortOption != MallSortOption.all
                                ? NineButton(
                                    text: 'Tampilkan Semua',
                                    size: NineSize.sm,
                                    onPressed: () => setState(
                                      () => _sortOption = MallSortOption.all,
                                    ),
                                  )
                                : null,
                          )
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: products.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: AppSpacing.space3,
                              crossAxisSpacing: AppSpacing.space3,
                              childAspectRatio: 0.68,
                            ),
                            itemBuilder: (context, idx) {
                              final item = products[idx];
                              return MallProductGridCard(
                                product: item,
                                activeWarehouseId:
                                    mallState.selectedWarehouse?.id,
                                warehouseName: mallState.selectedWarehouse?.name,
                                onTap: () => unawaited(
                                  context.push(
                                    RouteNames.mallProductDetailPath(item.id),
                                    extra: item,
                                  ),
                                ),
                              );
                            },
                          ),
                        const SizedBox(height: AppSpacing.sectionGap),
                        _buildGuaranteeBanner(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _resolveCategoryTitle(MallState mallState) {
    if (widget.categoryTitle != null && widget.categoryTitle!.isNotEmpty) {
      return widget.categoryTitle!;
    }
    if (widget.categoryId <= 0) return 'Seluruh Produk Nine';
    for (final cat in mallState.categories) {
      if (cat.id == widget.categoryId) return cat.name;
    }
    return 'Kategori Produk';
  }

  Widget _buildTopBar(BuildContext context, String title, int cartCount) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.space2,
        AppSpacing.screenGutter,
        AppSpacing.space1,
      ),
      child: Row(
        children: [
          NineBackButton(
            onPressed: () => unawaited(Navigator.of(context).maybePop()),
          ),
          const SizedBox(width: AppSpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium,
                ),
                Text(
                  '100% Suku Cadang Resmi Nine AutoSeries',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.space2),
          MallHeaderCartButton(
            count: cartCount,
            onTap: () => unawaited(context.push(RouteNames.mallCart)),
          ),
        ],
      ),
    );
  }

  Widget _buildWarehouseBar(BuildContext context, MallState mallState) {
    final active = mallState.selectedWarehouse ?? mallState.warehouses.first;
    return NineWarehouseBar(
      warehouseName: active.name,
      distanceText: active.distanceText ?? active.city,
      stockCount: mallState.activeWarehouseReadyProductCount,
      onTap: () => unawaited(
        showMallWarehousePickerSheet(
          context: context,
          warehouses: mallState.warehouses,
          selectedWarehouse: active,
          onSelected: (wh) =>
              context.read<MallBloc>().add(SelectMallWarehouseEvent(wh)),
        ),
      ),
    );
  }

  Widget _buildSortPills() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: MallSortOption.values.map((option) {
          final isSelected = _sortOption == option;
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.space2),
            child: NineSpringTap(
              onTap: () {
                setState(() => _sortOption = option);
                context.read<MallBloc>().add(ChangeMallSortEvent(option));
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space3,
                  vertical: AppSpacing.space2,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.obsidian
                      : AppColors.surfaceSubtle,
                  borderRadius: AppRadius.pillRadius,
                ),
                child: Text(
                  mallSortOptionLabel(option),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isSelected
                        ? AppColors.textInverse
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGuaranteeBanner() {
    return NineCard(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                TablerIcons.shield_check,
                size: 16,
                color: AppColors.successText,
              ),
              const SizedBox(width: AppSpacing.space2),
              Flexible(
                child: Text(
                  'Garansi Tukar Baru 1-2 Tahun',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space1),
          Text(
            'Gratis konsultasi teknis & bisa instalasi langsung di cabang bengkel resmi.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}
