import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/customer_account_entities.dart';
import '../blocs/address_form_cubit.dart';
import '../blocs/profile_bloc.dart';
import '../widgets/account_sub_screen.dart';

/// New shipping address, with the regions and rules of the Nine Mall website.
/// Pops with `true` once the address is saved.
class AddAddressScreen extends StatefulWidget {
  const AddAddressScreen({super.key});

  @override
  State<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends State<AddAddressScreen> {
  static const _regionLabels = {
    RegionLevel.province: 'Provinsi',
    RegionLevel.regency: 'Kota / Kabupaten',
    RegionLevel.subdistrict: 'Kecamatan',
    RegionLevel.ward: 'Kelurahan / Desa',
  };

  /// Shown label and the value the website stores.
  static const _labels = [('Rumah', 'Home'), ('Kantor', 'Office'), ('Lainnya', 'Other')];

  late String _name;
  late String _phone;
  late bool _isPrimary;
  String _street = '';
  String _postalCode = '';
  String _label = 'Home';
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileBloc>().state;
    _name = profile.user.name;
    _phone = profile.user.phone;
    _isPrimary = profile.addresses.isEmpty;
  }

  bool get _nameOk => _name.trim().isNotEmpty;
  bool get _phoneOk => RegExp(r'^\+?\d{8,20}$').hasMatch(_phone.trim());
  bool get _streetOk => _street.trim().isNotEmpty;
  bool get _postalOk => RegExp(r'^\d{5}$').hasMatch(_postalCode.trim());

  void _submit(AddressFormState form) {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);
    if (!_nameOk || !_phoneOk || !_streetOk || !_postalOk || !form.hasFullRegion) {
      showAccountMessage(context, 'Lengkapi data yang masih kosong.');
      return;
    }
    final region = form.selected;
    unawaited(
      context.read<AddressFormCubit>().save(
            AddressDraftEntity(
              provinceId: region[RegionLevel.province]!.id,
              regencyId: region[RegionLevel.regency]!.id,
              subdistrictId: region[RegionLevel.subdistrict]!.id,
              wardId: region[RegionLevel.ward]!.id,
              label: _label,
              recipientName: _name.trim(),
              recipientPhone: _phone.trim(),
              fullAddress: _street.trim(),
              postalCode: _postalCode.trim(),
              isPrimary: _isPrimary,
            ),
          ),
    );
  }

  Future<void> _pick(RegionLevel level, AddressFormState form) async {
    final cubit = context.read<AddressFormCubit>();
    if (form.failed == level) {
      await cubit.retry();
      return;
    }
    final options = form.options[level];
    if (options == null || options.isEmpty) return;
    final picked = await NineBottomSheet.show<RegionEntity>(
      context: context,
      title: 'Pilih ${_regionLabels[level]}',
      child: _RegionList(options: options, selected: form.selected[level]),
    );
    if (picked != null) await cubit.select(level, picked);
  }

  Widget _regionField(RegionLevel level, AddressFormState form) {
    final label = _regionLabels[level]!;
    final previous = level.index == 0 ? null : RegionLevel.values[level.index - 1];
    final waiting = previous != null && !form.selected.containsKey(previous);
    final missing = _submitted && !form.selected.containsKey(level);
    return NineFieldGroup(
      label: label,
      required: true,
      error: missing ? 'Pilih ${label.toLowerCase()}.' : null,
      child: Opacity(
        opacity: waiting ? 0.5 : 1,
        child: NineSelectField(
          value: form.selected[level]?.name,
          hint: form.loading == level
              ? 'Memuat...'
              : form.failed == level
                  ? 'Gagal dimuat, ketuk untuk mencoba lagi'
                  : waiting
                      ? 'Pilih ${_regionLabels[previous]!.toLowerCase()} dahulu'
                      : 'Pilih ${label.toLowerCase()}',
          hasError: missing || form.failed == level,
          onTap: () => unawaited(_pick(level, form)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return BlocConsumer<AddressFormCubit, AddressFormState>(
      listener: (context, form) {
        final error = form.errorMessage;
        if (form.isSaved) {
          Navigator.of(context).pop(true);
        } else if (error != null) {
          showAccountMessage(context, error);
        }
      },
      builder: (context, form) => AccountSubScreen(
        title: 'Tambah Alamat Baru',
        subtitle: 'Alamat pengiriman belanja Nine Mall',
        children: [
          BentoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const NineCardHeader(icon: TablerIcons.user, title: 'Penerima'),
                gap,
                NineFieldGroup(
                  label: 'Nama Penerima',
                  required: true,
                  error: _submitted && !_nameOk ? 'Isi nama penerima.' : null,
                  child: NineFormField(
                    value: _name,
                    hint: 'Nama lengkap penerima',
                    textCapitalization: TextCapitalization.words,
                    inputFormatters: [LengthLimitingTextInputFormatter(100)],
                    hasError: _submitted && !_nameOk,
                    onChanged: (value) => setState(() => _name = value),
                  ),
                ),
                gap,
                NineFieldGroup(
                  label: 'Nomor Handphone',
                  required: true,
                  error: _submitted && !_phoneOk ? 'Isi nomor yang benar, 8-20 angka.' : null,
                  child: NineFormField(
                    value: _phone,
                    hint: '08xxxxxxxxxx',
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d+]')),
                      LengthLimitingTextInputFormatter(20),
                    ],
                    hasError: _submitted && !_phoneOk,
                    onChanged: (value) => setState(() => _phone = value),
                  ),
                ),
              ],
            ),
          ),
          gap,
          BentoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const NineCardHeader(icon: TablerIcons.map_pin, title: 'Lokasi'),
                for (final level in RegionLevel.values) ...[
                  gap,
                  _regionField(level, form),
                ],
                gap,
                NineFieldGroup(
                  label: 'Kode Pos',
                  required: true,
                  error: _submitted && !_postalOk ? 'Isi 5 angka kode pos.' : null,
                  child: NineFormField(
                    value: _postalCode,
                    hint: '5 angka',
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(5),
                    ],
                    hasError: _submitted && !_postalOk,
                    onChanged: (value) => setState(() => _postalCode = value),
                  ),
                ),
                gap,
                NineFieldGroup(
                  label: 'Alamat Lengkap',
                  required: true,
                  error: _submitted && !_streetOk ? 'Isi alamat lengkap.' : null,
                  child: NineFormField(
                    value: _street,
                    hint: 'Nama jalan, nomor rumah, RT/RW, patokan',
                    maxLines: 3,
                    inputFormatters: [LengthLimitingTextInputFormatter(500)],
                    hasError: _submitted && !_streetOk,
                    onChanged: (value) => setState(() => _street = value),
                  ),
                ),
              ],
            ),
          ),
          gap,
          BentoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NineFieldGroup(
                  label: 'Simpan Sebagai',
                  child: Row(
                    children: [
                      for (final (index, (text, value)) in _labels.indexed) ...[
                        if (index > 0) const SizedBox(width: 8),
                        Expanded(
                          child: NinePillButton(
                            label: text,
                            height: 44,
                            secondary: _label != value,
                            onPressed: () => setState(() => _label = value),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: AppColors.primary,
                  title: Text('Jadikan alamat utama', style: AppTextStyles.labelMedium),
                  value: _isPrimary,
                  onChanged: (value) => setState(() => _isPrimary = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          NinePillButton(
            label: 'Simpan Alamat',
            leading: TablerIcons.device_floppy,
            isLoading: form.isSaving,
            onPressed: () => _submit(form),
          ),
        ],
      ),
    );
  }
}

/// Searchable list of regions.
class _RegionList extends StatefulWidget {
  final List<RegionEntity> options;
  final RegionEntity? selected;

  const _RegionList({required this.options, required this.selected});

  @override
  State<_RegionList> createState() => _RegionListState();
}

class _RegionListState extends State<_RegionList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final rows = widget.options.where((o) => o.name.toLowerCase().contains(query)).toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        NineFormField(
          value: _query,
          hint: 'Cari...',
          icon: TablerIcons.search,
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 320,
          child: rows.isEmpty
              ? Center(
                  child: Text(
                    'Tidak ada yang cocok.',
                    style: AppTextStyles.bodyCompact.copyWith(color: AppColors.textSecondary),
                  ),
                )
              : ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final option = rows[index];
                    return ListTile(
                      dense: true,
                      title: Text(option.name, style: AppTextStyles.labelMedium),
                      trailing: option == widget.selected
                          ? const Icon(TablerIcons.check, size: 16, color: AppColors.limeText)
                          : null,
                      onTap: () => Navigator.of(context).pop(option),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
