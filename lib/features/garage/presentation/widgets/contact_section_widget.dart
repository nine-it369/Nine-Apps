import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/regency_entity.dart';
import '../blocs/booking_state.dart';

typedef ContactChanged = void Function({
  String? name,
  String? phone,
  String? email,
  String? address,
  String? referralSource,
  bool? hasVisited,
  String? notes,
});

/// Step 1: contact, address and complaint.
class ContactSectionWidget extends StatefulWidget {
  final BookingState state;
  final ContactChanged onUpdated;
  final ValueChanged<String> onSearchRegency;
  final ValueChanged<RegencyEntity> onSelectRegency;

  const ContactSectionWidget({
    super.key,
    required this.state,
    required this.onUpdated,
    required this.onSearchRegency,
    required this.onSelectRegency,
  });

  /// Values follow the garage website so both channels report the same sources.
  static const referralSources = {
    'Instagram': 'Instagram (@nine.autoservice)',
    'TikTok': 'TikTok (@nine.indonesia)',
    'YouTube': 'YouTube Channel',
    'Facebook': 'Facebook',
    'Teman/Keluarga': 'Rekomendasi Teman / Keluarga',
    'Google Search': 'Pencarian Google / Google Maps',
    'Event/Otomotif': 'Event Otomotif / Pameran',
    'Billboard/Spanduk': 'Billboard / Spanduk',
    'Dealer/Mobil': 'Dealer Mobil',
    'Lainnya': 'Lainnya',
  };

  @override
  State<ContactSectionWidget> createState() => _ContactSectionWidgetState();
}

class _ContactSectionWidgetState extends State<ContactSectionWidget> {
  bool _referralOpen = false;
  bool _cityOpen = false;
  String _cityQuery = '';
  Timer? _searchDelay;
  final _cityKey = GlobalKey();

  @override
  void dispose() {
    _searchDelay?.cancel();
    super.dispose();
  }

  void _searchCity(String query) {
    setState(() => _cityQuery = query);
    _searchDelay?.cancel();
    _searchDelay = Timer(
      const Duration(milliseconds: 300),
      () => widget.onSearchRegency(query),
    );
  }

  void _toggleCity() {
    setState(() => _cityOpen = !_cityOpen);
    if (!_cityOpen) return;
    // Once the keyboard is up, the field moves to the top so the results stay in view.
    _searchDelay?.cancel();
    _searchDelay = Timer(const Duration(milliseconds: 350), () {
      final field = _cityKey.currentContext;
      if (field == null || !field.mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          field,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final errors = state.visibleErrors(1);
    const gap = SizedBox(height: 16);

    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const NineCardHeader(
            icon: TablerIcons.user_check,
            stepNumber: '01',
            title: 'Data Kontak Pemesan',
            subtitle: 'Digunakan untuk konfirmasi SPK dan notifikasi WhatsApp',
          ),
          gap,
          const _InfoBanner(
            'Email atau Nomor WhatsApp harus diisi salah satu untuk konfirmasi reservasi SPK.',
          ),
          gap,
          NineFieldGroup(
            label: 'Nama Lengkap',
            required: true,
            error: errors['name'],
            child: NineFormField(
              value: state.customerName,
              hint: 'Masukkan nama lengkap',
              semanticLabel: 'Nama Lengkap',
              icon: TablerIcons.user,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              hasError: errors.containsKey('name'),
              onChanged: (v) => widget.onUpdated(name: v),
            ),
          ),
          gap,
          NineFieldGroup(
            label: 'Nomor WhatsApp / HP Aktif',
            required: true,
            helper: 'Format nomor Indonesia (08... / 628...), minimal 10 digit.',
            error: errors['phone'],
            child: NineFormField(
              value: state.customerPhone,
              hint: 'Contoh: 81234567890',
              semanticLabel: 'Nomor WhatsApp',
              prefix: const NineTinyPill('+62'),
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              hasError: errors.containsKey('phone'),
              onChanged: (v) => widget.onUpdated(phone: v),
            ),
          ),
          gap,
          NineFieldGroup(
            label: 'Alamat Email',
            error: errors['email'],
            child: NineFormField(
              value: state.customerEmail,
              hint: 'nama@email.com',
              semanticLabel: 'Alamat Email',
              icon: TablerIcons.mail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              hasError: errors.containsKey('email'),
              onChanged: (v) => widget.onUpdated(email: v),
            ),
          ),
          gap,
          NineFieldGroup(
            label: 'Darimana Mengetahui Nine Garage?',
            required: true,
            error: errors['referral'],
            child: _buildReferral(state, errors.containsKey('referral')),
          ),
          gap,
          _VisitedCheckbox(
            value: state.hasVisited,
            onChanged: (v) => widget.onUpdated(hasVisited: v),
          ),
          gap,
          NineFieldGroup(
            label: 'Kota Domisili',
            required: true,
            error: errors['city'],
            child: _buildCity(state, errors.containsKey('city')),
          ),
          gap,
          NineFieldGroup(
            label: 'Alamat Lengkap',
            required: true,
            error: errors['address'],
            child: NineFormField(
              value: state.custAddress,
              hint: 'Alamat jalan, nomor rumah, RT/RW, kelurahan...',
              semanticLabel: 'Alamat Lengkap',
              icon: TablerIcons.map_pin,
              maxLines: 2,
              hasError: errors.containsKey('address'),
              onChanged: (v) => widget.onUpdated(address: v),
            ),
          ),
          gap,
          NineFieldGroup(
            label: 'Keluhan / Catatan Kendala Servis',
            required: !state.isEditing,
            trailing: state.isEditing ? null : const NineTinyPill.green('Wajib Diisi'),
            error: errors['notes'],
            child: NineFormField(
              value: state.notes,
              hint: 'Contoh: Lampu utama bawaan halogen sangat redup saat hujan malam hari...',
              semanticLabel: 'Keluhan servis',
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              hasError: errors.containsKey('notes'),
              onChanged: (v) => widget.onUpdated(notes: v),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReferral(BookingState state, bool hasError) {
    const sources = ContactSectionWidget.referralSources;
    final current = state.referralSource;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NineSelectField(
          value: current.isEmpty ? null : sources[current] ?? current,
          hint: 'Pilih sumber informasi',
          isOpen: _referralOpen,
          hasError: hasError,
          onTap: () => setState(() => _referralOpen = !_referralOpen),
        ),
        if (_referralOpen)
          NineOptionPanel(
            options: [
              for (final entry in sources.entries)
                (
                  label: entry.value,
                  selected: entry.key == current,
                  onTap: () {
                    setState(() => _referralOpen = false);
                    widget.onUpdated(referralSource: entry.key);
                  },
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildCity(BookingState state, bool hasError) {
    // A loaded booking has only the city id, not its name.
    final selected = state.cityName.isNotEmpty
        ? state.cityName
        : state.cityId > 0
            ? 'Kota tersimpan'
            : null;
    return Column(
      key: _cityKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NineSelectField(
          value: selected,
          hint: 'Pilih kota / kabupaten',
          isOpen: _cityOpen,
          hasError: hasError,
          onTap: _toggleCity,
        ),
        if (_cityOpen)
          NineOptionPanel(
            header: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: NineFormField(
                value: _cityQuery,
                hint: 'Cari kota, misalnya Surabaya',
                semanticLabel: 'Cari kota',
                icon: TablerIcons.search,
                autofocus: true,
                onChanged: _searchCity,
              ),
            ),
            emptyText: _cityQuery.trim().length < 2
                ? 'Ketik minimal 2 huruf untuk mencari kota.'
                : 'Kota tidak ditemukan.',
            options: [
              for (final regency in state.regencyResults)
                (
                  label: regency.name,
                  selected: regency.id == state.cityId,
                  onTap: () {
                    setState(() {
                      _cityOpen = false;
                      _cityQuery = '';
                    });
                    widget.onSelectRegency(regency);
                  },
                ),
            ],
          ),
      ],
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final String text;

  const _InfoBanner(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.squircleRadius,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          const Icon(TablerIcons.info_circle, size: 17, color: AppColors.ink),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitedCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _VisitedCheckbox({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: AppRadius.squircleRadius,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.squircleRadius,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: value ? AppColors.ink : AppColors.surface,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: value ? AppColors.ink : AppColors.textMuted),
                ),
                child: value
                    ? const Icon(TablerIcons.check, size: 13, color: AppColors.textInverse)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Saya sudah pernah melakukan servis / instalasi di Nine Garage sebelumnya',
                  style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
