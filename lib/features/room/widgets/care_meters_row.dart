import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../pet/controllers/calf_controller.dart';
import '../../pet/widgets/cozy_pill.dart';
import '../controllers/room_controller.dart';

/// Displays "Сытость" and "Тыгыдык" meters side by side in the top HUD.
class CareMetersRow extends StatelessWidget {
  const CareMetersRow({
    super.key,
    required this.calfController,
    this.roomController,
  });

  final CalfController calfController;
  final RoomController? roomController;

  @override
  Widget build(BuildContext context) {
    if (roomController == null) {
      return Center(
        child: SizedBox(
          width: 256,
          child: ListenableBuilder(
            listenable: calfController,
            builder: (context, _) {
              return _CareMeterPill(
                label: 'Тыгыдык',
                percent: calfController.energyPercent,
                gradientColors: calfController.isHighEnergy
                    ? const [
                        AppColors.energyHighStart,
                        AppColors.energyHighEnd,
                      ]
                    : const [AppColors.energyStart, AppColors.energyEnd],
                pulse: calfController.isHighEnergy,
              );
            },
          ),
        ),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Row(
        children: [
          Expanded(
            child: ListenableBuilder(
              listenable: roomController!,
              builder: (context, _) {
                final satiety = roomController!.currentSatiety.round().clamp(
                  0,
                  100,
                );
                return _CareMeterPill(
                  key: const Key('meter_satiety'),
                  label: 'Сытость',
                  percent: satiety,
                  gradientColors: const [
                    Color(0xFFF6D28B),
                    Color(0xFFF3A678),
                  ],
                  pulse: false,
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ListenableBuilder(
              listenable: calfController,
              builder: (context, _) {
                return _CareMeterPill(
                  key: const Key('meter_tygidyk'),
                  label: 'Тыгыдык',
                  percent: calfController.energyPercent,
                  gradientColors: calfController.isHighEnergy
                      ? const [
                          AppColors.energyHighStart,
                          AppColors.energyHighEnd,
                        ]
                      : const [AppColors.energyStart, AppColors.energyEnd],
                  pulse: calfController.isHighEnergy,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CareMeterPill extends StatefulWidget {
  const _CareMeterPill({
    super.key,
    required this.label,
    required this.percent,
    required this.gradientColors,
    required this.pulse,
  });

  final String label;
  final int percent;
  final List<Color> gradientColors;
  final bool pulse;

  @override
  State<_CareMeterPill> createState() => _CareMeterPillState();
}

class _CareMeterPillState extends State<_CareMeterPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _popController;
  late final Animation<double> _popScale;

  @override
  void initState() {
    super.initState();
    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 580),
    );
    _popScale = Tween<double>(begin: 1.0, end: 1.045).animate(
      CurvedAnimation(parent: _popController, curve: Curves.easeInOut),
    );
    if (widget.pulse) {
      _popController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _CareMeterPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulse != oldWidget.pulse) {
      if (widget.pulse) {
        _popController.repeat(reverse: true);
      } else {
        _popController.animateTo(
          0,
          duration: const Duration(milliseconds: 160),
        );
      }
    }
  }

  @override
  void dispose() {
    _popController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _popScale,
      child: CozyPill(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        child: Row(
          children: [
            Text(
              widget.label,
              style: cozyTextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: AppColors.cocoa,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Container(
                height: 10,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: AppColors.meterTrack,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: (widget.percent / 100).clamp(0.0, 1.0),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(colors: widget.gradientColors),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 34,
              child: Text(
                '${widget.percent}%',
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.right,
                style: cozyTextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.cocoaSoft,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
