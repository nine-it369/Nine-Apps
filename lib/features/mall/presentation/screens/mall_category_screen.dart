import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/mall_entities.dart';
import '../blocs/mall_bloc.dart';
import '../blocs/mall_catalog_cubit.dart';
import '../blocs/mall_state.dart';
import '../mall_category_args.dart';
import '../widgets/mall_home_sections.dart';
import '../widgets/mall_shared_widgets.dart';
import '../../../../shared/widgets/controls/filter_pill.dart';

/// SCR-10B: catalog of one category, or of everything when [categoryId] is 0.
class MallCategoryScreen extends StatefulWidget {
  final int categoryId;
  final MallCategoryArgs? args;

  const MallCategoryScreen({super.key, required this.categoryId, this.args});

  @override
  State<MallCategoryScreen> createState() => _MallCategoryScreenState();
}

class _MallCategoryScreenState extends State<MallCategoryScreen> {
  static const _autoPages = 3;

  final _scrollController = ScrollController();
  late final MallBloc _mall = context.read<MallBloc>();
  late final _products = MallCatalogCubit(_mall.getCatalogUseCase);
  MallSortOption _sort = MallSortOption.all;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    unawaited(_products.close());
    super.dispose();
  }

  MallCategoryEntity? get _category {
    for (final parent in _mall.state.categories) {
      if (parent.id == widget.categoryId) return parent;
      for (final child in parent.children) {
        if (child.id == widget.categoryId) return child;
      }
    }
    return null;
  }

  void _load() {
    final ids = widget.categoryId <= 0
        ? const <int>[]
        : _category?.queryIds ?? [widget.categoryId];
    unawaited(
      _products.load(
        MallCatalogQuery(
          categoryIds: ids,
          sort: _sort,
          newestFirst: widget.args?.newestFirst ?? false,
          popularFirst: widget.args?.popularFirst ?? false,
          warehouseId: _mall.state.selectedWarehouse?.id,
        ),
      ),
    );
  }

  void _onScroll() {
    final position = _scrollController.position;
    if (position.userScrollDirection == ScrollDirection.forward) return;
    if (position.extentAfter < 600 && _products.state.query.page < _autoPages) {
      unawaited(_products.loadMore());
    }
  }

  void _select(MallSortOption option) {
    if (option == _sort) return;
    setState(() => _sort = option);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final mall = context.watch<MallBloc>().state;
    final title = widget.args?.title ??
        _category?.name ??
        (widget.categoryId <= 0 ? 'Seluruh Produk Nine' : 'Kategori Produk');
    return BlocListener<MallBloc, MallState>(
      // Categories arriving late turn a parent id into its sub categories.
      listenWhen: (a, b) =>
          a.selectedWarehouse?.id != b.selectedWarehouse?.id || a.categories != b.categories,
      listener: (_, _) => _load(),
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: SafeArea(
          child: Column(
            children: [
              NineSubScreenHeader(
                title: title,
                subtitle: '100% Suku Cadang Resmi Nine AutoSeries',
                onBack: () => unawaited(Navigator.of(context).maybePop()),
                trailing: MallHeaderCartButton(
                  count: mall.cartTotalQuantity,
                  onTap: () => unawaited(context.push(RouteNames.mallCart)),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _products.reload,
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          child: BlocBuilder<MallCatalogCubit, MallCatalogState>(
                            bloc: _products,
                            builder: (_, state) => MallWarehouseBar(
                              summary: state.status == MallCatalogStatus.loaded
                                  ? '${state.total} Produk'
                                  : '',
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              for (final option in MallSortOption.values) ...[
                                if (option != MallSortOption.values.first)
                                  const SizedBox(width: 8),
                                FilterPill(
                                  label: mallSortOptionLabel(option),
                                  selected: _sort == option,
                                  onTap: () => _select(option),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      MallCatalogSliver(
                        cubit: _products,
                        emptyTitle: 'Tidak ada produk tersedia di gudang ini',
                        emptyMessage: 'Pilih gudang lain di atas untuk melihat ketersediaan stok.',
                        onOpen: (product) => unawaited(
                          context.push(
                            RouteNames.mallProductDetailPath(product.id),
                            extra: product,
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(16, 16, 16, 32),
                          child: MallGuaranteeCard(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
