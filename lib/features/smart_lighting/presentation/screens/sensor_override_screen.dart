import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/buttons/nine_primary_button.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../blocs/smart_lighting_bloc.dart';
import '../blocs/smart_lighting_event.dart';
import '../blocs/smart_lighting_state.dart';

/// SCR-22: Sensor Override Rem & Sein (SOP Keamanan Standar Jalan Raya)
class SensorOverrideScreen extends StatelessWidget {
  const SensorOverrideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            NineSubScreenHeader(
              title: 'Sensor Rem & Sein',
              subtitle: 'Standar keselamatan jalan raya',
              onBack: () => context.pop(),
            ),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() => BlocBuilder<SmartLightingBloc, SmartLightingState>(
        builder: (context, state) {
          final lamp = state.lampState;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: BentoCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(TablerIcons.traffic_lights, size: 32, color: AppColors.ink),
                  const SizedBox(height: 12),
                  Text('SOP Keamanan Standar Jalan Raya', style: AppTextStyles.h3),
                  const SizedBox(height: 8),
                  Text(
                    'Saat rem ditekan atau sein aktif, modul hardware otomatis mengambil alih warna RGB ke merah/kuning standar demi keselamatan lalu lintas.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyCompact,
                  ),
                  const SizedBox(height: 20),
                  const Divider(height: 1, color: AppColors.borderSubtle),
                  const SizedBox(height: 12),

                  // Brake Override (Locked Red)
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Override Rem (Wajib Merah)', style: AppTextStyles.labelLarge),
                            const SizedBox(height: 2),
                            Text(
                              'Saat pedal rem diinjak, LED halo otomatis merah terang',
                              style: AppTextStyles.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: lamp.brakeOverrideLocked,
                        onChanged: null, // Locked by road safety compliance
                        activeTrackColor: AppColors.danger,
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AppColors.borderSubtle),
                  const SizedBox(height: 12),

                  // Turn Signal Override (Amber Running)
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Override Lampu Sein (Kuning Running)', style: AppTextStyles.labelLarge),
                            const SizedBox(height: 2),
                            Text(
                              'Saat tuas sein aktif, mode sequential amber menyala',
                              style: AppTextStyles.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: lamp.turnOverrideEnabled,
                        onChanged: (val) => context.read<SmartLightingBloc>().add(ToggleTurnSafetyOverrideEvent(val)),
                        activeTrackColor: AppColors.primary,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  NinePrimaryButton(
                    label: 'Simpan Konfigurasi Sensor',
                    icon: Icons.verified_user_rounded,
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Konfigurasi Sensor Override Terverifikasi!')),
                      );
                      context.pop();
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );
}
