import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import '../../../app/theme.dart';
import '../../room/controllers/room_controller.dart';
import '../../room/widgets/care_meters_row.dart';
import '../../room/widgets/courier_note_bubble.dart';
import '../../room/widgets/courier_note_sheet.dart';
import '../../room/widgets/partner_status_bar.dart';
import '../controllers/calf_controller.dart';
import '../controllers/haptic_helper.dart';
import '../controllers/shake_detector.dart';
import '../models/calf_mode.dart';
import '../widgets/calf_canvas.dart';
import '../widgets/hint_pill.dart';
import '../widgets/mode_switcher.dart';

/// Main interactive screen featuring the fluffy white calf, care & streak HUD,
/// touch petting/dragging, phone shake physics, and couple courier notes.
class PetHomeScreen extends StatefulWidget {
  const PetHomeScreen({
    super.key,
    this.controller,
    this.shakeDetector,
    this.roomController,
  });

  final CalfController? controller;
  final ShakeDetector? shakeDetector;
  final RoomController? roomController;

  @override
  State<PetHomeScreen> createState() => _PetHomeScreenState();
}

class _PetHomeScreenState extends State<PetHomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final CalfController _controller;
  late final bool _ownsController;

  late final ShakeDetector _shakeDetector;
  late final bool _ownsShakeDetector;

  late final Ticker _ticker;
  Duration? _lastElapsed;
  bool _wasActiveTygidyk = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        CalfController(
          onPetted: () {
            HapticHelper.light();
            widget.roomController?.syncWidgetFromApp(
              mode: _controller.mode,
              tygidyk: _controller.energy,
              isHappy: true,
              force: true,
            );
          },
          onBounceImpact: HapticHelper.light,
          onModeChanged: () {
            HapticHelper.selection();
            widget.roomController?.syncWidgetFromApp(
              mode: _controller.mode,
              tygidyk: _controller.energy,
              isHappy: _controller.calf.happyTimer > 0,
              force: true,
            );
          },
          onShakePeak: HapticHelper.medium,
        );

    _ownsShakeDetector = widget.shakeDetector == null;
    _shakeDetector = widget.shakeDetector ??
        ShakeDetector(onShake: _controller.applyShakeAcceleration);
    _shakeDetector.start();

    _bindRoomHooks();

    _ticker = createTicker(_onTick)..start();
  }

  void _bindRoomHooks() {
    final rc = widget.roomController;
    if (rc == null) return;

    _controller.setPartnerNearby(rc.areBothOnline);
    rc.onBothOnlineChanged = _controller.setPartnerNearby;
    rc.onPartnerFedCalf = () => _controller.triggerFeedReaction(fromPartner: true);
    rc.onPartnerNoteArrived =
        (note) => _controller.triggerNoteArrivedReaction(note.senderName);
    rc.onRemoteTygidykUpdated = _controller.applyRemoteTygidyk;
  }

  void _unbindRoomHooks() {
    final rc = widget.roomController;
    if (rc == null) return;
    rc.onBothOnlineChanged = null;
    rc.onPartnerFedCalf = null;
    rc.onPartnerNoteArrived = null;
    rc.onRemoteTygidykUpdated = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final rc = widget.roomController;
    if (rc == null) return;
    if (state == AppLifecycleState.resumed) {
      rc.setAppForeground(true);
      rc.syncWidgetFromApp(
        mode: _controller.mode,
        tygidyk: _controller.energy,
        isHappy: _controller.calf.happyTimer > 0,
        force: true,
      );
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      rc.syncWidgetFromApp(
        mode: _controller.mode,
        tygidyk: _controller.energy,
        isHappy: _controller.calf.happyTimer > 0,
        force: true,
      );
      rc.setAppForeground(false);
    }
  }

  void _onTick(Duration elapsed) {
    final prev = _lastElapsed;
    _lastElapsed = elapsed;
    if (prev == null) return;

    final dt = (elapsed - prev).inMicroseconds / 1000000.0;
    if (dt > 0) {
      _controller.step(dt);

      final rc = widget.roomController;
      if (rc != null) {
        final active = _controller.isDragging ||
            _controller.isPhoneShaking ||
            _controller.mode == CalfMode.run;
        if (active) {
          rc.reportTygidyk(_controller.energy);
          rc.syncWidgetFromApp(
            mode: _controller.mode,
            tygidyk: _controller.energy,
            isHappy: _controller.calf.happyTimer > 0,
          );
        } else if (_wasActiveTygidyk) {
          rc.reportTygidyk(_controller.energy, force: true);
          rc.syncWidgetFromApp(
            mode: _controller.mode,
            tygidyk: _controller.energy,
            isHappy: _controller.calf.happyTimer > 0,
            force: true,
          );
        }
        _wasActiveTygidyk = active;
      }
    }
  }

  void _handleFeedPressed() {
    HapticHelper.light();
    _controller.triggerFeedReaction();
    widget.roomController?.feedCalf();
  }

  void _handleNotePressed() {
    final rc = widget.roomController;
    if (rc == null) return;
    HapticHelper.selection();
    showCourierNoteSheet(
      context,
      onSendNote: (text) {
        rc.sendNote(text);
        _controller.triggerPet();
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _unbindRoomHooks();
    _ticker.dispose();
    if (_ownsShakeDetector) {
      _shakeDetector.dispose();
    }
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rc = widget.roomController;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.0, -0.04),
            radius: 1.05,
            colors: [
              AppColors.bgCenter,
              AppColors.bgCream,
              AppColors.bgOuter,
            ],
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Full-viewport interactive calf physics canvas
            CalfCanvas(controller: _controller),

            // Top HUD: Partner & Streak bar + Care meters + Hint + Courier Bubble
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: 10, left: 14, right: 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (rc != null) ...[
                        PartnerStatusBar(roomController: rc),
                        const SizedBox(height: 8),
                      ],
                      IgnorePointer(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CareMetersRow(
                              calfController: _controller,
                              roomController: rc,
                            ),
                            const SizedBox(height: 8),
                            HintPill(controller: _controller),
                          ],
                        ),
                      ),
                      if (rc != null) ...[
                        const SizedBox(height: 10),
                        ListenableBuilder(
                          listenable: rc,
                          builder: (context, _) {
                            final note = rc.activeNote;
                            if (note == null) return const SizedBox.shrink();
                            final myId = rc.session?.userId ?? '';
                            return CourierNoteBubble(
                              note: note,
                              isFromMe: note.senderId == myId,
                              onDismiss: rc.dismissNote,
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Bottom HUD: Care & Courier actions + Mode Switcher ("Сидит" / "Бежит!")
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(
                    bottom: 20,
                    left: 16,
                    right: 16,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (rc != null) ...[
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _CozyActionButton(
                                key: const Key('btn_feed'),
                                emoji: '🥛',
                                label: 'Покормить',
                                onTap: _handleFeedPressed,
                              ),
                              const SizedBox(width: 10),
                              _CozyActionButton(
                                key: const Key('btn_note'),
                                emoji: '💌',
                                label: 'Записка',
                                onTap: _handleNotePressed,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Center(
                        child: ListenableBuilder(
                          listenable: _controller,
                          builder: (context, _) {
                            return ModeSwitcher(
                              mode: _controller.mode,
                              onModeSelected: _controller.setMode,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CozyActionButton extends StatelessWidget {
  const _CozyActionButton({
    super.key,
    required this.emoji,
    required this.label,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xEBFFFDF9),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.cocoa.withValues(alpha: 0.14),
              width: 1.8,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x144A352A),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 7),
              Text(
                label,
                style: cozyTextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.cocoa,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
