import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../blocs/home_bloc.dart';
import '../blocs/home_event.dart';
import '../blocs/home_state.dart';
import '../widgets/home_cockpit_hero.dart';
import '../widgets/home_coming_soon_state.dart';
import '../widgets/home_sheet_sections.dart';
import '../../../../shared/widgets/layout/tab_page_status_bar.dart';
import '../../../../shared/widgets/layout/centered_message.dart';
import '../../../../shared/widgets/layout/message_card.dart';

/// SCR-02: Master Home Screen — V1 Cockpit Telemetry Dual-Material
/// Aligned with D:\Q4 Planning\design\src\modules\home\home.template.html
/// (`home-option-v1`) and docs/Agents.md.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: BlocConsumer<HomeBloc, HomeState>(
        listenWhen: (previous, current) =>
            current.summary != null &&
            current.errorMessage != null &&
            current.errorMessage != previous.errorMessage,
        listener: (context, state) => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.errorMessage!))),
        builder: (context, state) {
          if (state.status == HomeLoadStatus.unavailable) {
            return SafeArea(
              child: HomeComingSoonState(
                message: state.errorMessage ?? 'Kokpit kendaraan segera hadir.',
              ),
            );
          }

          if (state.status == HomeLoadStatus.error && state.summary == null) {
            return SafeArea(
              child: CenteredMessage(
                child: NineMessageCard.error(
                  title: 'Kokpit Belum Tersedia',
                  message: state.errorMessage ?? 'Gagal memuat ringkasan kendaraan.',
                  onRetry: () => context.read<HomeBloc>().add(const LoadHomeCockpitEvent()),
                ),
              ),
            );
          }

          final summary = state.summary;
          if (summary == null) {
            return const NineScreenLoading(message: 'Memuat kokpit kendaraan...');
          }

          return TabPageStatusBar(
            headerExtent: 330,
            child: SingleChildScrollView(
              child: HomeCockpitHero(
                state: state,
                summary: summary,
                bottomSheetChild: HomeSheetSections(summary: summary),
              ),
            ),
          );
        },
      ),
    );
  }
}
