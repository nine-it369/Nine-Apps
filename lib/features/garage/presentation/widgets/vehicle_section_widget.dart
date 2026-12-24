import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';

/// Step 2: vehicle identity and the EV switch.
class VehicleSectionWidget extends StatelessWidget {
  final String vehicleType;
  final bool isEv;
  final String vehicleModel;
  final String vehiclePlat;
  final String vehicleColor;
  final Map<String, String> errors;
  final void Function({
    String? vehicleType,
    bool? isEv,
    String? model,
    String? plat,
    String? color,
  }) onUpdated;

  const VehicleSectionWidget({
    super.key,
    required this.vehicleType,
    required this.isEv,
    required this.vehicleModel,
    required this.vehiclePlat,
    required this.vehicleColor,
    required this.onUpdated,
    this.errors = const {},
  });

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    final isCar = vehicleType != 'motorcycle';
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const NineCardHeader(
            icon: TablerIcons.car,
            title: 'Identifikasi Kendaraan',
            subtitle: 'Pastikan data plat nomor dan model sesuai STNK',
          ),
          gap,
          NineFieldGroup(
            label: 'Jenis Kendaraan',
            child: Row(
              children: [
                Expanded(
                  child: _TypeButton(
                    label: 'Mobil',
                    icon: TablerIcons.car,
                    selected: isCar,
                    onTap: () => onUpdated(vehicleType: 'car'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TypeButton(
                    label: 'Sepeda Motor',
                    icon: TablerIcons.motorbike,
                    selected: !isCar,
                    onTap: () => onUpdated(vehicleType: 'motorcycle'),
                  ),
                ),
              ],
            ),
          ),
          gap,
          NineFieldGroup(
            label: 'Merek & Model Kendaraan',
            required: true,
            error: errors['model'],
            child: NineFormField(
              value: vehicleModel,
              hint: isCar ? 'Contoh: Honda HR-V RS Turbo 2022' : 'Contoh: Yamaha NMAX 2023',
              semanticLabel: 'Merek dan model kendaraan',
              icon: TablerIcons.steering_wheel,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              hasError: errors.containsKey('model'),
              onChanged: (v) => onUpdated(model: v),
            ),
          ),
          gap,
          NineFieldGroup(
            label: 'Nomor Polisi / Plat Kendaraan',
            required: true,
            helper: 'Otomatis diformat huruf kapital standar Korlantas Polri.',
            error: errors['plat'],
            child: NineFormField(
              value: vehiclePlat,
              hint: 'Contoh: B 1999 NNE',
              semanticLabel: 'Nomor polisi',
              icon: TablerIcons.id_badge,
              style: AppTextStyles.mono.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: AppColors.ink,
              ),
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.next,
              inputFormatters: const [_UpperCaseFormatter()],
              hasError: errors.containsKey('plat'),
              onChanged: (v) => onUpdated(plat: v),
            ),
          ),
          gap,
          NineFieldGroup(
            label: 'Warna Kendaraan',
            required: true,
            error: errors['color'],
            child: NineFormField(
              value: vehicleColor,
              hint: 'Contoh: Hitam Metalik, Putih Mutiara',
              semanticLabel: 'Warna kendaraan',
              icon: TablerIcons.palette,
              textCapitalization: TextCapitalization.words,
              hasError: errors.containsKey('color'),
              onChanged: (v) => onUpdated(color: v),
            ),
          ),
          gap,
          _EvCard(isEv: isEv, onChanged: (v) => onUpdated(isEv: v)),
        ],
      ),
    );
  }
}

class _TypeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TypeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.squircleRadius,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.limeWash : AppColors.surfaceMuted,
            borderRadius: AppRadius.squircleRadius,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.borderSubtle,
              width: selected ? 2 : 1,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? AppColors.limeText : AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.ink : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EvCard extends StatelessWidget {
  final bool isEv;
  final ValueChanged<bool> onChanged;

  const _EvCard({required this.isEv, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.squircleRadius,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(TablerIcons.bolt, size: 19, color: AppColors.ink),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kendaraan Listrik / Hybrid (EV)',
                      style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Aktifkan jika berdaya baterai traksi',
                      style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Switch(
                value: isEv,
                onChanged: onChanged,
                activeTrackColor: AppColors.primary,
                activeThumbColor: AppColors.surface,
                inactiveTrackColor: AppColors.border,
                inactiveThumbColor: AppColors.surface,
                trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
              ),
            ],
          ),
          if (isEv) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: AppRadius.mdRadius,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(TablerIcons.shield_check, size: 15, color: AppColors.ink),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Protokol Keamanan EV High-Voltage Aktif',
                          style: AppTextStyles.tabularXs.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Teknisi bersertifikasi Nine Garage akan menggunakan safety gear isolasi '
                    '1000V, sarung tangan khusus, dan prosedur de-energi baterai traksi demi '
                    'mencegah lonjakan arus.',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  const _UpperCaseFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}
