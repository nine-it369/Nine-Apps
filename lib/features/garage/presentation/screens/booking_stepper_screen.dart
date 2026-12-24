import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../blocs/booking_bloc.dart';
import '../blocs/booking_event.dart';
import '../blocs/booking_state.dart';
import '../booking_args.dart';
import '../../../../shared/widgets/layout/fade_slide_in.dart';
import '../widgets/booking_stepper_header.dart';
import '../widgets/contact_section_widget.dart';
import '../widgets/review_section_widget.dart';
import '../widgets/schedule_section_widget.dart';
import '../widgets/service_section_widget.dart';
import '../widgets/vehicle_section_widget.dart';

/// Five-step booking form (`screen-garage-stepper` in the prototype).
class BookingStepperScreen extends StatelessWidget {
  final BookingArgs args;

  const BookingStepperScreen({super.key, this.args = const BookingArgs()});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final bloc = sl<BookingBloc>();
        final ticket = args.ticket;
        if (ticket != null && ticket.isNotEmpty) {
          return bloc..add(LoadBookingForEditEvent(ticket));
        }
        final user = sl<AuthBloc>().state.user;
        // Google accounts carry a placeholder such as "g1234" instead of a number.
        final phone = user?.phone ?? '';
        return bloc
          ..add(InitBookingEvent(
            packageId: args.packageId,
            variantId: args.variantId,
            customerName: user?.name,
            customerPhone: RegExp(r'^[+0-9]').hasMatch(phone) ? phone : null,
            customerEmail: user?.email,
          ));
      },
      child: const _BookingStepperView(),
    );
  }
}

class _BookingStepperView extends StatefulWidget {
  const _BookingStepperView();

  @override
  State<_BookingStepperView> createState() => _BookingStepperViewState();
}

class _BookingStepperViewState extends State<_BookingStepperView> {
  static const _subtitles = [
    'Kontak & Keluhan',
    'Identifikasi Kendaraan',
    'Pilih Layanan & Varian',
    'Jadwal & Cabang',
    'Review & E-SPK',
  ];

  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _back(BookingState state) {
    if (state.currentStep > 1) {
      context.read<BookingBloc>().add(PrevStepEvent());
    } else if (context.canPop()) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<BookingBloc>();
    return MultiBlocListener(
      listeners: [
        BlocListener<BookingBloc, BookingState>(
          listenWhen: (a, b) => b.errorMessage != null && a.errorMessage != b.errorMessage,
          listener: (context, state) {
            unawaited(HapticFeedback.errorNotification());
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
          },
        ),
        BlocListener<BookingBloc, BookingState>(
          listenWhen: (a, b) =>
              a.submissionStatus != b.submissionStatus &&
              b.submissionStatus == BookingSubmissionStatus.success &&
              b.submittedBooking != null,
          listener: (context, state) {
            unawaited(HapticFeedback.successNotification());
            context.pushReplacement(RouteNames.bookingSuccess, extra: state.submittedBooking);
          },
        ),
        BlocListener<BookingBloc, BookingState>(
          listenWhen: (a, b) => a.currentStep != b.currentStep,
          listener: (_, _) {
            FocusManager.instance.primaryFocus?.unfocus();
            if (_scroll.hasClients) _scroll.jumpTo(0);
          },
        ),
      ],
      child: BlocBuilder<BookingBloc, BookingState>(
        builder: (context, state) {
          final step = state.currentStep;
          return PopScope(
            // The system back gesture walks back through the steps first.
            canPop: step == 1,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _back(state);
            },
            child: Scaffold(
              backgroundColor: AppColors.surface,
              body: SafeArea(
                child: Column(
                  children: [
                    NineSubScreenHeader(
                      title: state.isEditing
                          ? 'Ubah Booking Servis'
                          : 'Booking Servis & Instalasi',
                      subtitle: 'Langkah $step dari 5 • ${_subtitles[step - 1]}',
                      onBack: () => _back(state),
                      trailing: NineTinyPill(
                        '$step / 5',
                        style: AppTextStyles.mono
                            .copyWith(fontSize: 11, fontWeight: FontWeight.w700, height: 2),
                      ),
                    ),
                    BookingStepperHeader(
                      currentStep: step,
                      onStepTapped: (target) => bloc.add(GoToStepEvent(target)),
                    ),
                    Expanded(
                      child: state.isLoading
                          ? const Center(
                              child: CircularProgressIndicator(color: AppColors.primary),
                            )
                          : SingleChildScrollView(
                              controller: _scroll,
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 640),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      FadeSlideIn(
                                        key: ValueKey(step),
                                        child: _buildStep(state, bloc),
                                      ),
                                      const SizedBox(height: 16),
                                      _buildActions(state, bloc),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStep(BookingState state, BookingBloc bloc) {
    switch (state.currentStep) {
      case 1:
        return ContactSectionWidget(
          state: state,
          onSearchRegency: (q) => bloc.add(SearchRegencyEvent(q)),
          onSelectRegency: (r) => bloc.add(SelectRegencyEvent(r)),
          onUpdated: ({name, phone, email, address, referralSource, hasVisited, notes}) =>
              bloc.add(UpdateContactEvent(
            name: name,
            phone: phone,
            email: email,
            address: address,
            referralSource: referralSource,
            hasVisited: hasVisited,
            notes: notes,
          )),
        );
      case 2:
        return VehicleSectionWidget(
          vehicleType: state.vehicleType,
          isEv: state.isEv,
          vehicleModel: state.vehicleModel,
          vehiclePlat: state.vehiclePlat,
          vehicleColor: state.vehicleColor,
          errors: state.visibleErrors(2),
          onUpdated: ({vehicleType, isEv, model, plat, color}) => bloc.add(UpdateVehicleEvent(
            vehicleType: vehicleType,
            isEv: isEv,
            model: model,
            plat: plat,
            color: color,
          )),
        );
      case 3:
        return ServiceSectionWidget(
          state: state,
          onToggleService: (s) => bloc.add(ToggleServiceSelectionEvent(s)),
          onTogglePackage: (p) => bloc.add(TogglePackageSelectionEvent(p)),
          onToggleVariant: (v, withInstallation) => bloc.add(
            ToggleVariantSelectionEvent(variant: v, withInstallation: withInstallation),
          ),
          onSelectVariantChild: (parent, child) =>
              bloc.add(SelectVariantChildEvent(parent: parent, child: child)),
          onSelectPackageChild: (packageId, parentId, childId) => bloc.add(
            SelectPackageChildEvent(
              packageId: packageId,
              parentVariantId: parentId,
              childVariantId: childId,
            ),
          ),
          onToggleAddon: (packageId, addonId) => bloc.add(
            TogglePackageAddonEvent(packageId: packageId, addonId: addonId),
          ),
        );
      case 4:
        return ScheduleSectionWidget(
          workshops: state.workshops,
          selectedWorkshop: state.selectedWorkshop,
          selectedDate: state.selectedDate,
          timeSlots: state.timeSlots,
          selectedHour: state.selectedHour,
          estimatedMinutes: state.estimatedMinutes,
          requiredTechnicians: state.requiredTechnicians,
          isMultiDay: state.isMultiDay,
          endDate: state.endDate,
          isLoadingSlots: state.isLoadingSlots,
          errors: state.visibleErrors(4),
          onSelectWorkshop: (ws) => bloc.add(SelectWorkshopEvent(ws)),
          onSelectDate: (date) => bloc.add(SelectDateEvent(date)),
          onSelectTimeSlot: (hour) => bloc.add(SelectTimeSlotEvent(hour)),
        );
      default:
        return ReviewSectionWidget(
          state: state,
          onApplyVoucher: (v) => bloc.add(ApplyVoucherEvent(v)),
          onApplyVoucherCode: (code) => bloc.add(ApplyVoucherCodeEvent(code)),
          onRemoveVoucher: () => bloc.add(RemoveVoucherEvent()),
        );
    }
  }

  Widget _buildActions(BookingState state, BookingBloc bloc) {
    final submitting = state.submissionStatus == BookingSubmissionStatus.submitting;
    final busy = submitting || state.isLockingSlot;
    void next() => bloc.add(NextStepEvent());

    if (state.currentStep == 1) {
      return NinePillButton(
        label: 'Lanjut ke Identifikasi Kendaraan',
        trailing: TablerIcons.arrow_right,
        onPressed: next,
      );
    }
    if (state.currentStep == 5) {
      return Column(
        children: [
          NinePillButton(
            label: state.isEditing
                ? 'Simpan Perubahan E-SPK'
                : 'Terbitkan E-SPK Digital Sekarang',
            leading: TablerIcons.file_certificate,
            isLoading: submitting,
            onPressed: state.isValidatingVoucher ? null : () => bloc.add(SubmitBookingEvent()),
          ),
          const SizedBox(height: 8),
          NinePillButton(
            label: 'Kembali ke Pemilihan Jadwal',
            leading: TablerIcons.chevron_left,
            secondary: true,
            onPressed: busy ? null : () => _back(state),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: NinePillButton(
            label: 'Kembali',
            leading: TablerIcons.chevron_left,
            secondary: true,
            onPressed: busy ? null : () => _back(state),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: NinePillButton(
            label: const {2: 'Pilih Layanan', 3: 'Pilih Jadwal'}[state.currentStep] ??
                'Review E-SPK',
            trailing: TablerIcons.arrow_right,
            isLoading: busy,
            onPressed: next,
          ),
        ),
      ],
    );
  }
}
