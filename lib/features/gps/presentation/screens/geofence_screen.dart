import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/controls/filter_pill.dart';
import '../../../../shared/widgets/layout/light_status_bar.dart';
import '../../../accessories/presentation/widgets/iot_modals.dart';
import '../../domain/entities/gps_entities.dart';
import '../blocs/gps_bloc.dart';

/// SCR-18: Interactive Geofence Polygon Editor (`/iot/gps/geofence`).
class GeofenceScreen extends StatefulWidget {
  const GeofenceScreen({super.key});

  @override
  State<GeofenceScreen> createState() => _GeofenceScreenState();
}

class _GeofenceScreenState extends State<GeofenceScreen> {
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameController.text = context.read<GpsBloc>().state.draftZoneName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String _categoryLabel(GeofenceCategory category) {
    switch (category) {
      case GeofenceCategory.all:
        return 'Semua';
      case GeofenceCategory.school:
        return 'Sekolah';
      case GeofenceCategory.building:
        return 'Gedung';
      case GeofenceCategory.mall:
        return 'Mall';
      case GeofenceCategory.residential:
        return 'Residensial';
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GpsBloc, GpsState>(
      listenWhen: (prev, curr) =>
          prev.draftZoneName != curr.draftZoneName ||
          prev.feedbackMessage != curr.feedbackMessage ||
          prev.errorMessage != curr.errorMessage,
      listener: (context, state) {
        if (_nameController.text != state.draftZoneName) {
          _nameController.text = state.draftZoneName;
        }
        final msg = state.feedbackMessage ?? state.errorMessage;
        if (msg != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg)),
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SingleChildScrollView(
            child: Column(
              children: [
                _buildInteractiveMap(context, state),
                NineCurvedSheetContainer(
                  child: _buildEditorSheet(context, state),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInteractiveMap(BuildContext context, GpsState state) {
    return LightStatusBar(
      child: SizedBox(
        height: 350,
        width: double.infinity,
        child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            onTapDown: (details) {
              final x = (details.localPosition.dx / constraints.maxWidth)
                  .clamp(0.05, 0.95);
              final y = (details.localPosition.dy / constraints.maxHeight)
                  .clamp(0.08, 0.92);
              context.read<GpsBloc>().add(
                    AddGeofencePointEvent(GeofencePointEntity(x: x, y: y)),
                  );
            },
            child: ColoredBox(
              color: NineColors.stageDark,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/gps_map_view.jpg',
                    fit: BoxFit.cover,
                  ),
                  CustomPaint(
                    painter: _GeofenceCanvasPainter(points: state.draftPolygon),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenGutter,
                        AppSpacing.space2,
                        AppSpacing.screenGutter,
                        AppSpacing.space8,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              NineBackButton.glass(
                                onPressed: () => unawaited(
                                  Navigator.of(context).maybePop(),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.space2),
                              Expanded(
                                child: Container(
                                  height: 44,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.space3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.obsidian
                                        .withValues(alpha: 0.88),
                                    borderRadius: AppRadius.squircleRadius,
                                    border: Border.all(
                                      color: AppColors.textInverse
                                          .withValues(alpha: 0.18),
                                    ),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Ketuk peta untuk menandai titik geofence (${state.draftPolygon.length})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: AppColors.textInverse,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              NineButton.smokedGlass(
                                iconOnly: true,
                                size: NineSize.sm,
                                icon: const Icon(TablerIcons.trash, size: 18),
                                onPressed: () => context
                                    .read<GpsBloc>()
                                    .add(const ClearGeofencePointsEvent()),
                              ),
                              NineButton.smokedGlass(
                                iconOnly: true,
                                size: NineSize.sm,
                                icon: const Icon(
                                  TablerIcons.arrow_back_up,
                                  size: 18,
                                ),
                                onPressed: () => context
                                    .read<GpsBloc>()
                                    .add(const UndoGeofencePointEvent()),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      ),
    );
  }

  Widget _buildEditorSheet(BuildContext context, GpsState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NineSectionHeader(title: 'TEMPLATE CEPAT AREA'),
        const SizedBox(height: AppSpacing.space2),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: GeofenceCategory.values.map((cat) {
              final selected = state.selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.space2),
                child: FilterPill(
                  label: _categoryLabel(cat),
                  selected: selected,
                  onTap: () => context
                      .read<GpsBloc>()
                      .add(SelectGeofenceCategoryEvent(cat)),
                ),
              );
            }).toList(),
          ),
        ),
        if (state.filteredLandmarks.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.space3),
          SizedBox(
            height: 68,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: state.filteredLandmarks.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppSpacing.space2),
              itemBuilder: (context, idx) {
                final lm = state.filteredLandmarks[idx];
                return SizedBox(
                  width: 210,
                  child: NineCard(
                    interactive: true,
                    padding: NineCardPadding.sm,
                    onTap: () => context
                        .read<GpsBloc>()
                        .add(ApplyGeofenceLandmarkEvent(lm)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          lm.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelMedium,
                        ),
                        Text(
                          lm.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.space3),
        Row(
          children: [
            Expanded(
              child: NineButton(
                text: 'Persegi',
                size: NineSize.sm,
                variant: NineButtonVariant.secondary,
                onPressed: () => context.read<GpsBloc>().add(
                      const ApplyGeofencePresetShapeEvent(isLShape: false),
                    ),
              ),
            ),
            const SizedBox(width: AppSpacing.space2),
            Expanded(
              child: NineButton(
                text: 'Bentuk L',
                size: NineSize.sm,
                variant: NineButtonVariant.secondary,
                onPressed: () => context.read<GpsBloc>().add(
                      const ApplyGeofencePresetShapeEvent(isLShape: true),
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.space3),
        NineInput(
          controller: _nameController,
          label: 'Nama Area Geofence',
          placeholder: 'Cth: Rumah, Gedung Kantor, Sekolah',
        ),
        const SizedBox(height: AppSpacing.space4),
        Row(
          children: [
            Flexible(
              child: NineButton(
                text: 'Daftar Area (${state.zones.length})',
                size: NineSize.sm,
                variant: NineButtonVariant.secondary,
                leadingIcon: const Icon(TablerIcons.list, size: 16),
                onPressed: () => unawaited(
                  showGeofenceRulesModal(
                    context: context,
                    zones: state.zones,
                    onToggleRule: (id, {notifyEnter, notifyExit}) =>
                        context.read<GpsBloc>().add(
                              ToggleGeofenceRuleEvent(
                                zoneId: id,
                                notifyOnEnter: notifyEnter,
                                notifyOnExit: notifyExit,
                              ),
                            ),
                    onDeleteZone: (id) =>
                        context.read<GpsBloc>().add(DeleteGeofenceZoneEvent(id)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.space2),
            Expanded(
              child: NineButton.obsidian(
                text: 'Simpan Area',
                size: NineSize.sm,
                leadingIcon: const Icon(TablerIcons.check, size: 16),
                onPressed: () => context.read<GpsBloc>().add(
                      SaveGeofenceAreaEvent(name: _nameController.text),
                    ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _GeofenceCanvasPainter extends CustomPainter {
  final List<GeofencePointEntity> points;

  const _GeofenceCanvasPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final offset = Offset(points[i].x * size.width, points[i].y * size.height);
      if (i == 0) {
        path.moveTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
      }
    }
    if (points.length >= 3) {
      path.close();
      canvas.drawPath(
        path,
        Paint()..color = AppColors.primary.withValues(alpha: 0.24),
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    final vertexFill = Paint()..color = AppColors.obsidian;
    final vertexStroke = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (final pt in points) {
      final center = Offset(pt.x * size.width, pt.y * size.height);
      canvas
        ..drawCircle(center, 7, vertexFill)
        ..drawCircle(center, 7, vertexStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _GeofenceCanvasPainter oldDelegate) =>
      oldDelegate.points != points;
}
