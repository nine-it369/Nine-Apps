import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/voucher_entity.dart';
import '../blocs/booking_state.dart';

/// Step 5: order summary, voucher and price breakdown.
///
/// The prototype also shows a signature pad. It stays hidden until the backend can
/// store the signature (docs/review-fase-3.md F3-04).
class ReviewSectionWidget extends StatefulWidget {
  final BookingState state;
  final ValueChanged<VoucherEntity> onApplyVoucher;
  final ValueChanged<String> onApplyVoucherCode;
  final VoidCallback onRemoveVoucher;

  const ReviewSectionWidget({
    super.key,
    required this.state,
    required this.onApplyVoucher,
    required this.onApplyVoucherCode,
    required this.onRemoveVoucher,
  });

  @override
  State<ReviewSectionWidget> createState() => _ReviewSectionWidgetState();
}

class _ReviewSectionWidgetState extends State<ReviewSectionWidget> {
  late String _code = widget.state.appliedVoucher?.code ?? '';

  @override
  void didUpdateWidget(covariant ReviewSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final voucher = widget.state.appliedVoucher;
    if (voucher != oldWidget.state.appliedVoucher) _code = voucher?.code ?? '';
  }

  static String _clock(int seconds) => '${(seconds ~/ 60).toString().padLeft(2, '0')}:'
      '${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final contact = [
      s.customerName,
      if (s.customerPhone.trim().isNotEmpty) '(${s.customerPhone})',
    ].join(' ');
    final color = s.vehicleColor.trim();
    final children = s.selectedPackageChildNames;
    final date = s.selectedDate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BentoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NineCardHeader(
                icon: TablerIcons.file_text,
                title: 'Ringkasan Pemesanan',
                trailing: Semantics(
                  label: 'Slot ditahan selama ${_clock(s.reviewSecondsRemaining)}',
                  excludeSemantics: true,
                  child: NineTinyPill(
                    _clock(s.reviewSecondsRemaining),
                    style: AppTextStyles.mono.copyWith(fontSize: 11, fontWeight: FontWeight.w700),
                    background: s.reviewSecondsRemaining <= 30
                        ? AppColors.dangerBg
                        : AppColors.surfaceSubtle,
                    foreground:
                        s.reviewSecondsRemaining <= 30 ? AppColors.dangerText : AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _Row('Pemesan', contact, note: s.customerEmail.trim(), noteIsMuted: true),
              _Row(
                'Domisili',
                [if (s.cityName.isNotEmpty) s.cityName, s.custAddress.trim()].join(' • '),
              ),
              _Row('Cabang', s.selectedWorkshop?.name ?? '-'),
              _Row(
                'Kendaraan',
                '${s.vehicleModel} (${s.vehiclePlat})',
                note: '${s.isEv ? 'EV / Hybrid' : 'Non-EV'}${color.isEmpty ? '' : ' • Warna $color'}',
              ),
              _Row(
                'Jadwal Servis',
                [
                  if (date != null) DateTimeUtils.dayAndDate(date),
                  if (s.selectedHour != null) '${s.selectedHour} WIB',
                ].join(' • '),
              ),
              _Row(
                'Layanan & Varian',
                s.selectedItemNames.isEmpty ? '-' : s.selectedItemNames.join('\n'),
                note: children.join(' | '),
              ),
              if (s.notes.trim().isNotEmpty) _Row('Keluhan', s.notes.trim(), light: true),
              const SizedBox(height: 4),
              const Divider(height: 1, color: AppColors.borderSubtle),
              const SizedBox(height: 12),
              _buildVoucher(s),
              const SizedBox(height: 16),
              const Divider(height: 1, color: AppColors.borderSubtle),
              const SizedBox(height: 12),
              _Price('Subtotal Paket Jasa & Part:', CurrencyFormatter.format(s.subTotal)),
              if (s.appliedVoucher != null)
                _Price(
                  'Diskon Voucher (${s.appliedVoucher!.code}):',
                  '-${CurrencyFormatter.format(s.voucherDiscount)}',
                  green: true,
                ),
              const _Price(
                'Biaya Pendaftaran & Safety Check:',
                'GRATIS (Rp 0)',
                greenValue: true,
              ),
              const Divider(height: 14, color: AppColors.borderSubtle),
              Row(
                children: [
                  Expanded(
                    child: Text('Total Estimasi E-SPK:', style: AppTextStyles.tabularMedium),
                  ),
                  Text(
                    CurrencyFormatter.format(s.totalAmount),
                    style: AppTextStyles.tabularLarge.copyWith(color: AppColors.limeText),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Dengan menerbitkan E-SPK, Anda menyetujui syarat & ketentuan garansi instalasi '
            'resmi Nine Garage serta pengerjaan suku cadang sesuai spesifikasi.',
            style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary, height: 1.5),
          ),
        ),
      ],
    );
  }

  Widget _buildVoucher(BookingState s) {
    final applied = s.appliedVoucher;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'GUNAKAN VOUCHER BENGKEL:',
          style: AppTextStyles.tabularSmall.copyWith(letterSpacing: 0.5),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: NineFormField(
                value: _code,
                hint: 'Kode voucher',
                semanticLabel: 'Kode voucher',
                icon: TablerIcons.ticket,
                iconColor: AppColors.gold,
                style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                textCapitalization: TextCapitalization.characters,
                onChanged: (v) => setState(() => _code = v),
                onSubmitted: (_) => _submitCode(),
              ),
            ),
            const SizedBox(width: 8),
            _VoucherButton(
              label: applied != null ? 'Hapus' : 'Terapkan',
              isLoading: s.isValidatingVoucher,
              onTap: applied != null
                  ? widget.onRemoveVoucher
                  : _code.trim().isEmpty
                      ? null
                      : _submitCode,
            ),
          ],
        ),
        if (applied != null) ...[
          const SizedBox(height: 8),
          Text(
            '✓ Voucher ${applied.code} aktif: Diskon '
            '${CurrencyFormatter.format(s.voucherDiscount)} berhasil dipotong!',
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.limeText,
            ),
          ),
        ] else if (s.availableVouchers.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final voucher in s.availableVouchers)
                ActionChip(
                  label: Text(voucher.code),
                  labelStyle: AppTextStyles.tabularXs.copyWith(color: AppColors.goldText),
                  backgroundColor: AppColors.goldBg,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  onPressed:
                      s.isValidatingVoucher ? null : () => widget.onApplyVoucher(voucher),
                ),
            ],
          ),
        ],
      ],
    );
  }

  void _submitCode() {
    if (_code.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    widget.onApplyVoucherCode(_code);
  }
}

class _VoucherButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback? onTap;

  const _VoucherButton({required this.label, required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: Material(
        color: AppColors.ink,
        borderRadius: AppRadius.squircleRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isLoading ? null : onTap,
          child: Container(
            height: 44,
            constraints: const BoxConstraints(minWidth: 84),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: isLoading
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.textInverse,
                    ),
                  )
                : Text(
                    label,
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textInverse,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final String note;
  final bool noteIsMuted;
  final bool light;

  const _Row(
    this.label,
    this.value, {
    this.note = '',
    this.noteIsMuted = false,
    this.light = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 96, child: Text('$label:', style: AppTextStyles.bodyCompact)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  maxLines: light ? 2 : 4,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: light
                      ? AppTextStyles.bodySmall.copyWith(color: AppColors.ink)
                      : AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                ),
                if (note.isNotEmpty)
                  Text(
                    note,
                    textAlign: TextAlign.right,
                    style: AppTextStyles.caption.copyWith(
                      color: noteIsMuted ? AppColors.textSecondary : AppColors.limeText,
                      fontWeight: noteIsMuted ? null : FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Price extends StatelessWidget {
  final String label;
  final String value;
  final bool green;
  final bool greenValue;

  const _Price(this.label, this.value, {this.green = false, this.greenValue = false});

  @override
  Widget build(BuildContext context) {
    final bold = AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: green ? bold.copyWith(color: AppColors.limeText) : AppTextStyles.bodyCompact,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: green || greenValue ? bold.copyWith(color: AppColors.limeText) : bold,
          ),
        ],
      ),
    );
  }
}
