import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/accessory_hub_entity.dart';
import '../blocs/accessories_bloc.dart';
import '../blocs/accessories_event.dart';

/// "Tambah Komponen Dipantau": tracks one more wear part by GPS distance.
Future<void> showAddComponentSheet(BuildContext context) {
  final bloc = context.read<AccessoriesBloc>();
  return NineBottomSheet.show<void>(
    context: context,
    title: 'Tambah Komponen Dipantau',
    description: 'Pantau batas usia pakai suku cadang dari jarak tempuh GPS',
    child: _AddComponentForm(
      onSubmit: (part) => bloc.add(AddMaintenancePartEvent(part)),
    ),
  );
}

class _AddComponentForm extends StatefulWidget {
  final ValueChanged<MaintenancePartEntity> onSubmit;

  const _AddComponentForm({required this.onSubmit});

  @override
  State<_AddComponentForm> createState() => _AddComponentFormState();
}

class _AddComponentFormState extends State<_AddComponentForm> {
  static const _presets = [
    ('Kampas Rem Depan', 30000),
    ('Busi Iridium', 20000),
    ('Filter Udara', 15000),
    ('Minyak Rem DOT4', 40000),
  ];

  String _name = '';
  String _limit = '';
  bool _submitted = false;

  void _submit() {
    final limitKm = int.tryParse(_limit) ?? 0;
    if (_name.trim().isEmpty || limitKm <= 0) {
      setState(() => _submitted = true);
      return;
    }
    widget.onSubmit(
      MaintenancePartEntity(name: _name.trim(), wearRatio: 0, remainingKm: limitKm),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final nameError = _submitted && _name.trim().isEmpty;
    final limitError = _submitted && (int.tryParse(_limit) ?? 0) <= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        NineFieldGroup(
          label: 'Nama Suku Cadang / Komponen',
          error: nameError ? 'Isi nama komponen.' : null,
          child: NineFormField(
            value: _name,
            hint: 'Contoh: Kampas Rem Depan / Busi Iridium',
            textCapitalization: TextCapitalization.words,
            hasError: nameError,
            onChanged: (value) => setState(() => _name = value),
          ),
        ),
        const SizedBox(height: 16),
        NineFieldGroup(
          label: 'Batas Jarak Penggantian (km)',
          error: limitError ? 'Isi jarak dalam km.' : null,
          child: NineFormField(
            value: _limit,
            hint: 'Contoh: 30000',
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            hasError: limitError,
            onChanged: (value) => setState(() => _limit = value),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'PRESET CEPAT',
          style: AppTextStyles.microHeader.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (name, km) in _presets)
              ActionChip(
                label: Text('$name (${km ~/ 1000}rb)', style: AppTextStyles.labelSmall),
                backgroundColor: AppColors.surfaceSubtle,
                shape: const StadiumBorder(),
                side: BorderSide.none,
                onPressed: () => setState(() {
                  _name = name;
                  _limit = '$km';
                }),
              ),
          ],
        ),
        const SizedBox(height: 20),
        NinePillButton(
          label: 'Simpan & Pantau via GPS',
          leading: TablerIcons.check,
          onPressed: _submit,
        ),
      ],
    );
  }
}
