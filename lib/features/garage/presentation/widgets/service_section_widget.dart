import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/booking_variant_item_entity.dart';
import '../../domain/entities/package_addon_entity.dart';
import '../../domain/entities/package_entity.dart';
import '../../domain/entities/service_entity.dart';
import '../../domain/entities/variant_entity.dart';
import '../blocs/booking_state.dart';
import '../../../../shared/widgets/controls/segmented_tabs.dart';
import 'child_variant_selector.dart';

/// Step 3: bundles, services and parts with inline sub-variant pickers.
class ServiceSectionWidget extends StatefulWidget {
  final BookingState state;
  final ValueChanged<ServiceEntity> onToggleService;
  final ValueChanged<PackageEntity> onTogglePackage;
  final void Function(VariantEntity variant, bool withInstallation) onToggleVariant;
  final void Function(VariantEntity parent, VariantEntity child) onSelectVariantChild;
  final void Function(int packageId, int parentVariantId, int childVariantId)
      onSelectPackageChild;
  final void Function(int packageId, int addonId) onToggleAddon;

  const ServiceSectionWidget({
    super.key,
    required this.state,
    required this.onToggleService,
    required this.onTogglePackage,
    required this.onToggleVariant,
    required this.onSelectVariantChild,
    required this.onSelectPackageChild,
    required this.onToggleAddon,
  });

  @override
  State<ServiceSectionWidget> createState() => _ServiceSectionWidgetState();
}

class _ServiceSectionWidgetState extends State<ServiceSectionWidget> {
  static const _tabs = ['Paket Bundling', 'Jasa Servis', 'Sparepart Saja'];
  static const _pageSize = 8;

  int _tab = 0;
  int _visible = _pageSize;
  String _query = '';

  bool _matches(List<String?> texts) {
    final words = _query.trim().toLowerCase().split(RegExp(r'\s+'));
    final haystack = texts.nonNulls.join(' ').toLowerCase();
    return words.every(haystack.contains);
  }

  /// What was already chosen when the tab opened. It comes first, so a choice never
  /// disappears behind "show more", while a card tapped now stays where it is.
  Set<Object> _pinned = const {};

  void _pinSelected() {
    final state = widget.state;
    _pinned = switch (_tab) {
      0 => state.availablePackages.where(_hasPackage).toSet(),
      1 => state.visibleServices.where(_hasService).toSet(),
      _ => state.availableVariants.where((v) => _itemOf(v) != null).toSet(),
    };
  }

  @override
  void initState() {
    super.initState();
    _pinSelected();
  }

  @override
  void didUpdateWidget(ServiceSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.isCatalogLoading && !widget.state.isCatalogLoading) _pinSelected();
  }

  List<T> _ordered<T extends Object>(List<T> items) => [
        ...items.where(_pinned.contains),
        ...items.where((i) => !_pinned.contains(i)),
      ];

  bool _hasPackage(PackageEntity p) => widget.state.selectedPackages.any((s) => s.id == p.id);
  bool _hasService(ServiceEntity s) => widget.state.selectedServices.any((x) => x.id == s.id);
  BookingVariantItemEntity? _itemOf(VariantEntity v) => widget.state.selectedVariants
      .where((i) => i.packageId == null && v.owns(i.variantId))
      .firstOrNull;

  List<Widget> _cards() {
    final state = widget.state;
    switch (_tab) {
      case 0:
        return [
          for (final p in _ordered(state.availablePackages))
            if (_matches([p.name, p.description])) _packageCard(p),
        ];
      case 1:
        return [
          for (final s in _ordered(state.visibleServices))
            if (_matches([s.name, s.shortDesc])) _serviceCard(s),
        ];
      default:
        return [
          for (final v in _ordered(state.availableVariants))
            if (_matches([v.name, v.productName, v.subtitle])) _variantCard(v),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final cards = state.isCatalogLoading ? const <Widget>[] : _cards();
    final error = state.visibleErrors(3)['items'];
    final names = state.selectedItemNames;

    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NineCardHeader(
            icon: TablerIcons.tool,
            stepNumber: '03',
            title: 'Katalog Servis & Modifikasi',
            subtitle: 'Pilih paket lengkap atau jasa instalasi mandiri',
            trailing: NineTinyPill(
              '${state.selectedItemCount} Terpilih',
              background: state.selectedItemCount > 0 ? AppColors.ink : AppColors.surfaceSubtle,
              foreground: state.selectedItemCount > 0
                  ? AppColors.primary
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          _buildTabs(),
          const SizedBox(height: 12),
          NineFormField(
            value: _query,
            hint: 'Cari di ${_tabs[_tab].toLowerCase()}',
            semanticLabel: 'Cari layanan',
            icon: TablerIcons.search,
            onChanged: (v) => setState(() {
              _query = v;
              _visible = _pageSize;
            }),
          ),
          const SizedBox(height: 12),
          if (state.isCatalogLoading)
            const _CatalogSkeleton()
          else if (cards.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Text(
                _query.trim().isEmpty
                    ? 'Belum ada pilihan untuk kendaraan ini.'
                    : 'Tidak ada hasil untuk "${_query.trim()}".',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyCompact,
              ),
            )
          else ...[
            for (final card in cards.take(_visible)) ...[card, const SizedBox(height: 12)],
            if (cards.length > _visible)
              NinePillButton(
                label: 'Tampilkan ${cards.length - _visible} lainnya',
                secondary: true,
                height: 44,
                trailing: TablerIcons.chevron_down,
                onPressed: () => setState(() => _visible += _pageSize),
              ),
          ],
          const SizedBox(height: 16),
          _buildSummary(names, error),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return SegmentedTabs(
      labels: _tabs,
      selected: _tab,
      onChanged: (i) => setState(() {
        _tab = i;
        _visible = _pageSize;
        _query = '';
      }),
    );
  }

  Widget _buildSummary(List<String> names, String? error) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: error != null ? AppColors.dangerBg : AppColors.surfaceMuted,
        borderRadius: AppRadius.squircleRadius,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Layanan Terpilih:',
                  style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                ),
                Text(
                  error ?? (names.isEmpty ? 'Belum ada' : names.join(', ')),
                  maxLines: error != null ? 3 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: error != null ? AppColors.dangerText : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            CurrencyFormatter.format(widget.state.subTotal),
            style: AppTextStyles.tabularMedium.copyWith(color: AppColors.limeText),
          ),
        ],
      ),
    );
  }

  Widget _packageCard(PackageEntity p) {
    final isEv = widget.state.isEv;
    final selected = _hasPackage(p);
    final price = p.effectivePrice(isEv);
    final original = p.originalPrice(isEv);
    final warranty = p.warrantyMonths(isEv);
    final slots = p.choiceSlots;
    final addons = p.addonsFor(isEv);
    final addonIds = widget.state.selectedAddonIds[p.id] ?? const <int>{};
    return _OptionCard(
      title: p.name,
      description: p.description,
      price: price,
      originalPrice: original,
      selected: selected,
      soldOut: !p.isAvailable,
      badges: [
        if (original > price) (text: 'Hemat ${_percentOff(price, original)}%', lime: true),
        if (warranty > 0) (text: 'Garansi $warranty Bln', lime: false),
      ],
      minutes: p.estimatedMinutes(isEv),
      onTap: () => widget.onTogglePackage(p),
      extra: selected
          ? [
              for (var i = 0; i < slots.length; i++)
                ChildVariantSelector(
                  title: 'Varian ${i + 1}: ${slots[i].variant.displayName}',
                  children: slots[i].variant.children,
                  selectedId: widget.state.selectedPackageChildren[p.id]?[slots[i].variantId],
                  onSelected: (c) =>
                      widget.onSelectPackageChild(p.id, slots[i].variantId, c.id),
                ),
              if (addons.isNotEmpty)
                _AddonList(
                  addons: addons,
                  selectedIds: addonIds,
                  onToggle: (a) => widget.onToggleAddon(p.id, a.id),
                ),
            ]
          : const [],
    );
  }

  Widget _serviceCard(ServiceEntity s) => _OptionCard(
        title: s.name,
        description: s.shortDesc,
        price: s.nowPrice > 0 ? s.nowPrice : s.price,
        originalPrice: s.price,
        selected: _hasService(s),
        minutes: s.estimatedMinutes,
        badges: [if (s.warrantyMonths > 0) (text: 'Garansi ${s.warrantyMonths} Bln', lime: false)],
        onTap: () => widget.onToggleService(s),
      );

  Widget _variantCard(VariantEntity v) {
    final item = _itemOf(v);
    final state = widget.state;
    final service = v.installServiceFor(vehicleType: state.vehicleType, isEv: state.isEv);
    // Products list one service per vehicle type; none for this vehicle means the
    // workshop does not install it.
    final canInstall =
        service != null || (v.requiredServices.isEmpty && v.installationPrice > 0);
    final minutes = service?.estimatedMinutes ?? v.estimatedMinutes;
    final promo = service?.serviceDiscPrice ?? v.installationPricePromo;
    final installPrice = promo > 0 ? promo : service?.servicePrice ?? v.installationPrice;

    return _OptionCard(
      title: v.displayName,
      description: v.subtitle ?? '',
      price: v.nowPrice,
      originalPrice: v.price,
      selected: item != null,
      soldOut: !v.isInStock,
      onTap: () => widget.onToggleVariant(v, item?.withInstallation ?? false),
      extra: item == null
          ? const []
          : [
              if (v.children.isNotEmpty)
                ChildVariantSelector(
                  title: 'Pilih Varian',
                  children: v.children,
                  selectedId: item.variantId,
                  onSelected: (c) => widget.onSelectVariantChild(v, c),
                ),
              if (canInstall)
                _CheckOption(
                  value: item.withInstallation,
                  label: 'Pasang di Bengkel (+ ${CurrencyFormatter.format(installPrice)})',
                  detail: minutes > 0 ? '~$minutes menit' : '',
                  onChanged: (on) => widget.onToggleVariant(v, on),
                ),
            ],
    );
  }

  static int _percentOff(num price, num original) =>
      ((original - price) / original * 100).round();
}

class _OptionCard extends StatelessWidget {
  final String title;
  final String description;
  final num price;
  final num originalPrice;
  final bool selected;
  final bool soldOut;
  final int? minutes;
  final List<({String text, bool lime})> badges;
  final List<Widget> extra;
  final VoidCallback onTap;

  const _OptionCard({
    required this.title,
    required this.description,
    required this.price,
    required this.originalPrice,
    required this.selected,
    required this.onTap,
    this.soldOut = false,
    this.minutes,
    this.badges = const [],
    this.extra = const [],
  });

  @override
  Widget build(BuildContext context) {
    // An unavailable item can still be deselected.
    final enabled = !soldOut || selected;
    return Semantics(
      button: true,
      selected: selected,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.squircleRadius,
            side: BorderSide(
              color: selected ? AppColors.primary : AppColors.borderSubtle,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (badges.isNotEmpty || soldOut) ...[
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  if (soldOut)
                                    const NineTinyPill(
                                      'Stok Habis',
                                      background: AppColors.dangerBg,
                                      foreground: AppColors.dangerText,
                                    ),
                                  for (final b in badges)
                                    NineTinyPill(
                                      b.text,
                                      background: b.lime ? AppColors.primary : AppColors.ink,
                                      foreground:
                                          b.lime ? AppColors.ink : AppColors.textInverse,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                            ],
                            Text(
                              title,
                              style: AppTextStyles.labelMedium
                                  .copyWith(fontWeight: FontWeight.w700),
                            ),
                            if (description.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                description,
                                maxLines: selected ? 4 : 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall
                                    .copyWith(color: AppColors.textSecondary),
                              ),
                            ],
                            if (minutes != null && minutes! > 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                '~$minutes menit',
                                style: AppTextStyles.caption
                                    .copyWith(color: AppColors.textSecondary),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.format(price),
                            style: AppTextStyles.labelMedium
                                .copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (originalPrice > price)
                            Text(
                              CurrencyFormatter.format(originalPrice),
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.textSecondary,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  for (final widget in extra) ...[
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    const SizedBox(height: 8),
                    widget,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddonList extends StatelessWidget {
  final List<PackageAddonEntity> addons;
  final Set<int> selectedIds;
  final ValueChanged<PackageAddonEntity> onToggle;

  const _AddonList({
    required this.addons,
    required this.selectedIds,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Add-on Tambahan',
          style: AppTextStyles.caption
              .copyWith(fontWeight: FontWeight.w700, color: AppColors.textSecondary),
        ),
        for (final a in addons)
          _CheckOption(
            value: selectedIds.contains(a.id),
            label: '${a.qty > 1 ? '${a.qty}x ' : ''}${a.name} '
                '(+ ${CurrencyFormatter.format(a.totalNowPrice)})',
            detail: [
              if (!a.isInStock) 'Stok habis' else if (a.description.isNotEmpty) a.description,
              if (a.estimatedMinutes > 0) '~${a.estimatedMinutes} menit',
            ].join(' · '),
            onChanged:
                a.isInStock || selectedIds.contains(a.id) ? (_) => onToggle(a) : null,
          ),
      ],
    );
  }
}

/// Checkbox row for an optional extra on a selected card.
class _CheckOption extends StatelessWidget {
  final bool value;
  final String label;
  final String detail;
  final ValueChanged<bool>? onChanged;

  const _CheckOption({
    required this.value,
    required this.label,
    required this.detail,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox.square(
          dimension: 44,
          child: Checkbox(
            value: value,
            activeColor: AppColors.ink,
            onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
          ),
        ),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onChanged == null ? null : () => onChanged!(!value),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.bodySmall
                      .copyWith(fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CatalogSkeleton extends StatelessWidget {
  const _CatalogSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat katalog bengkel',
      child: Column(
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              height: 92,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: AppRadius.squircleRadius,
              ),
            ),
        ],
      ),
    );
  }
}
