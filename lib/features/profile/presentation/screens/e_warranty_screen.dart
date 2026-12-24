import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/whatsapp_launcher.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/account_extras_entity.dart';
import '../widgets/account_sub_screen.dart';

/// SCR-24: Paspor Servis & E-Warranty.
class EWarrantyScreen extends StatelessWidget {
  final WarrantyPassportEntity? warranty;

  const EWarrantyScreen({super.key, required this.warranty});

  @override
  Widget build(BuildContext context) {
    const title = 'Paspor Servis & E-Warranty';
    const subtitle = 'Verifikasi garansi resmi nasional';
    final passport = warranty;
    if (passport == null) {
      return const AccountSubScreen(
        title: title,
        subtitle: subtitle,
        comingSoon: 'Kartu garansi digital sedang disiapkan. '
            'Simpan nota pemasangan sebagai bukti garansi Anda.',
      );
    }
    final muted = AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary);
    return AccountSubScreen(
      title: title,
      subtitle: subtitle,
      children: [
        BentoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nomor paspor',
                          style: AppTextStyles.microHeader
                              .copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          passport.number,
                          style: AppTextStyles.monoLarge.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  NineTinyPill.green('AKTIF ${passport.months} BLN'),
                ],
              ),
              const Divider(height: 25, color: AppColors.borderSubtle),
              Center(child: _QrTile(passportNumber: passport.number)),
              const SizedBox(height: 16),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.mdRadius,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  children: [
                    _FactRow('Unit Terdaftar', passport.unit),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    _FactRow(
                      'Masa Berlaku',
                      's/d ${passport.validUntil}',
                      color: AppColors.successText,
                    ),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    _FactRow('Cakupan Garansi', passport.coverage),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Riwayat klaim & cek',
                style: AppTextStyles.microHeader.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.mdRadius,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  children: [
                    for (final (index, entry) in passport.history.indexed)
                      Padding(
                        padding: EdgeInsets.only(top: index == 0 ? 0 : 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              TablerIcons.check,
                              size: 13,
                              color: AppColors.successText,
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(entry, style: muted)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              NinePillButton(
                label: 'Minta E-Warranty Card PDF',
                leading: TablerIcons.download,
                onPressed: () => unawaited(
                  WhatsappLauncher.openCare(
                    context,
                    message: 'Halo Nine, saya ingin menerima PDF E-Warranty '
                        'dengan nomor paspor ${passport.number}.',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FactRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _FactRow(this.label, this.value, {this.color = AppColors.ink});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Text(
            label,
            style: AppTextStyles.bodyCompact.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTextStyles.labelMedium
                  .copyWith(fontWeight: FontWeight.w700, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Scannable E-Warranty passport QR code with 60 second refresh cadence.
class _QrTile extends StatefulWidget {
  final String passportNumber;

  const _QrTile({required this.passportNumber});

  @override
  State<_QrTile> createState() => _QrTileState();
}

class _QrTileState extends State<_QrTile> {
  late final Timer _timer;
  int _secondsLeft = 60;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _secondsLeft = _secondsLeft > 1 ? _secondsLeft - 1 : 60);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 196,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.obsidian,
        borderRadius: AppRadius.squircleRadius,
        border: Border.all(color: AppColors.textInverse.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          Text(
            'Pindai Service Advisor',
            textAlign: TextAlign.center,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textInverse.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: 132,
            height: 132,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.mdRadius,
            ),
            child: QrImageView(
              data: widget.passportNumber,
              eyeStyle: const QrEyeStyle(color: AppColors.obsidian),
              dataModuleStyle: const QrDataModuleStyle(color: AppColors.obsidian),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Berlaku $_secondsLeft dtk',
            style: AppTextStyles.tabularSmall.copyWith(color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}
