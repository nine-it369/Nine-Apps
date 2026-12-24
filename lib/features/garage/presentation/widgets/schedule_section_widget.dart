import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/booking_availability_entity.dart';
import '../../domain/entities/workshop_entity.dart';
import '../../domain/utils/slot_calculator.dart';

/// Step 4: branch, arrival date and 30-minute slot.
class ScheduleSectionWidget extends StatelessWidget {
  final List<WorkshopEntity> workshops;
  final WorkshopEntity? selectedWorkshop;
  final DateTime? selectedDate;
  final List<BookingAvailabilityEntity> timeSlots;
  final String? selectedHour;
  final int estimatedMinutes;
  final int requiredTechnicians;
  final bool isMultiDay;
  final String? endDate;
  final bool isLoadingSlots;
  final Map<String, String> errors;
  final ValueChanged<WorkshopEntity> onSelectWorkshop;
  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<String> onSelectTimeSlot;

  const ScheduleSectionWidget({
    super.key,
    required this.workshops,
    required this.selectedWorkshop,
    required this.selectedDate,
    required this.timeSlots,
    required this.selectedHour,
    required this.estimatedMinutes,
    required this.onSelectWorkshop,
    required this.onSelectDate,
    required this.onSelectTimeSlot,
    this.requiredTechnicians = 1,
    this.isMultiDay = false,
    this.endDate,
    this.isLoadingSlots = false,
    this.errors = const {},
  });

  bool _fits(BookingAvailabilityEntity slot) => SlotCalculator.validateConsecutiveSlots(
        startHour: slot.hour,
        availability: timeSlots,
        totalMinutes: estimatedMinutes,
        techniciansNeeded: requiredTechnicians,
      ).isValid;

  @override
  Widget build(BuildContext context) {
    final available = timeSlots.where(_fits).length;
    final today = DateUtils.dateOnly(DateTime.now());
    final month = selectedDate ?? today;

    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const NineCardHeader(
            icon: TablerIcons.building_store,
            stepNumber: '04',
            title: 'Pilih Cabang Bengkel Resmi',
            subtitle: 'Dilengkapi pit modifikasi & teknisi bersertifikasi',
          ),
          const SizedBox(height: 12),
          for (final ws in workshops) ...[
            _BranchCard(
              workshop: ws,
              selected: ws.id == selectedWorkshop?.id,
              onTap: () => onSelectWorkshop(ws),
            ),
            const SizedBox(height: 8),
          ],
          if (errors['workshop'] != null) _ErrorLine(errors['workshop']!),
          const _SectionDivider(),
          _SectionTitle(
            'Pilih Tanggal Kedatangan',
            trailing: Text(
              DateTimeUtils.monthYear(month),
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.limeText,
              ),
            ),
          ),
          SizedBox(
            height: 54,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 14,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final date = DateTime(today.year, today.month, today.day + 1 + i);
                return _DateChip(
                  date: date,
                  selected: DateUtils.isSameDay(date, selectedDate),
                  onTap: () => onSelectDate(date),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          const _SectionDivider(),
          _SectionTitle(
            'Pilih Jam Kedatangan (Slot 30 Menit)',
            trailing: isLoadingSlots
                ? null
                : NineTinyPill(
                    '$available Jam Tersedia',
                    background: available > 0 ? AppColors.successBg : AppColors.dangerBg,
                    foreground: available > 0 ? AppColors.limeText : AppColors.dangerText,
                  ),
          ),
          if (isLoadingSlots)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
                ),
              ),
            )
          else if (timeSlots.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Bengkel tidak menerima booking pada tanggal ini. Silakan pilih tanggal lain.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyCompact,
              ),
            )
          else
            LayoutBuilder(
              builder: (context, box) {
                const gap = 8.0;
                final columns = box.maxWidth > 520 ? 6 : 3;
                final width = (box.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final slot in timeSlots)
                      SizedBox(
                        width: width,
                        child: _SlotButton(
                          slot: slot,
                          enabled: _fits(slot),
                          selected: slot.hour == selectedHour,
                          onTap: () => onSelectTimeSlot(slot.hour),
                        ),
                      ),
                  ],
                );
              },
            ),
          if (errors['hour'] != null) _ErrorLine(errors['hour']!),
          const SizedBox(height: 16),
          _EstimateBox(
            minutes: estimatedMinutes,
            startHour: selectedHour,
            isMultiDay: isMultiDay,
            endDate: endDate,
          ),
        ],
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(top: 4, bottom: 12),
        child: Divider(height: 1, color: AppColors.borderSubtle),
      );
}

class _ErrorLine extends StatelessWidget {
  final String text;

  const _ErrorLine(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          text,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.dangerText,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const _SectionTitle(this.title, {this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.tabularSmall.copyWith(letterSpacing: 0.5),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      );
}

class _BranchCard extends StatelessWidget {
  final WorkshopEntity workshop;
  final bool selected;
  final VoidCallback onTap;

  const _BranchCard({required this.workshop, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.squircleRadius,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.squircleRadius,
            border: Border.all(
              color: selected ? AppColors.ink : AppColors.borderSubtle,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      workshop.name,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (workshop.code.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    NineTinyPill(
                      workshop.code,
                      background: selected ? AppColors.ink : AppColors.surfaceSubtle,
                      foreground: selected ? AppColors.primary : AppColors.textSecondary,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                workshop.address,
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  final DateTime date;
  final bool selected;
  final VoidCallback onTap;

  const _DateChip({required this.date, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: DateTimeUtils.dayAndDate(date),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.squircleRadius,
        child: Container(
          width: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.ink : AppColors.surface,
            borderRadius: AppRadius.squircleRadius,
            border: Border.all(
              color: selected ? AppColors.ink : AppColors.borderSubtle,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateTimeUtils.dayAbbreviation(date),
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  date.day.toString().padLeft(2, '0'),
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.textInverse : AppColors.ink,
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

class _SlotButton extends StatelessWidget {
  final BookingAvailabilityEntity slot;
  final bool enabled;
  final bool selected;
  final VoidCallback onTap;

  const _SlotButton({
    required this.slot,
    required this.enabled,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final capacity = slot.remainingCapacity;
    final (status, color) = selected
        ? ('Dipilih', AppColors.primary)
        : !enabled
            ? (capacity > 0 ? 'Teknisi Kurang' : 'Penuh', AppColors.dangerText)
            : ('$capacity Slot Tersisa', capacity <= 1 ? AppColors.warningText : AppColors.limeText);
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      child: Opacity(
        opacity: enabled || selected ? 1 : 0.45,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: AppRadius.squircleRadius,
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.ink : AppColors.surface,
              borderRadius: AppRadius.squircleRadius,
              border: Border.all(
                color: selected ? AppColors.ink : AppColors.borderSubtle,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${slot.hour} WIB',
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: enabled || selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? AppColors.textInverse : AppColors.ink,
                    ),
                  ),
                  Text(
                    status,
                    style: AppTextStyles.caption
                        .copyWith(fontWeight: FontWeight.w700, color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EstimateBox extends StatelessWidget {
  static const _closingMinutes = 18 * 60;

  final int minutes;
  final String? startHour;
  final bool isMultiDay;
  final String? endDate;

  const _EstimateBox({
    required this.minutes,
    required this.startHour,
    required this.isMultiDay,
    required this.endDate,
  });

  static String _hours(int minutes) {
    final hours = minutes / 60;
    return hours == hours.roundToDouble()
        ? '${hours.round()} Jam'
        : '${hours.toStringAsFixed(1).replaceAll('.', ',')} Jam';
  }

  String get _description {
    final parts = startHour?.split(':');
    if (parts == null || parts.length < 2) {
      return 'Pilih jam kedatangan untuk melihat perkiraan waktu selesai.';
    }
    if (isMultiDay && endDate != null) {
      return 'Kedatangan pukul $startHour WIB. Pengerjaan diperkirakan selesai pada '
          '${DateTimeUtils.apiDateLabel(endDate!)}, sehingga unit perlu menginap di bengkel.';
    }
    final end = (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0) + minutes;
    if (end > _closingMinutes) {
      return 'Kedatangan pukul $startHour WIB. Pengerjaan bisa melewati jam operasional; '
          'bengkel akan mengonfirmasi waktu pengambilan unit.';
    }
    final endLabel = '${(end ~/ 60).toString().padLeft(2, '0')}:'
        '${(end % 60).toString().padLeft(2, '0')}';
    return 'Kedatangan pukul $startHour WIB diperkirakan selesai pukul $endLabel WIB. '
        'Unit siap diambil di hari yang sama tanpa rawat inap.';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.squircleRadius,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(TablerIcons.clock_check, size: 17, color: AppColors.ink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Estimasi Pengerjaan: ~$minutes Menit (${_hours(minutes)})',
                  style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  _description,
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.textSecondary, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
