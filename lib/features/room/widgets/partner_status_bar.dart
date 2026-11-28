import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../controllers/room_controller.dart';
import '../services/firebase_bootstrap.dart';

/// Top bar displaying partner online presence, room code, and couple streak.
class PartnerStatusBar extends StatelessWidget {
  const PartnerStatusBar({
    super.key,
    required this.roomController,
  });

  final RoomController roomController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: roomController,
      builder: (context, _) {
        final session = roomController.session;
        if (session == null) return const SizedBox.shrink();

        final joined = roomController.isPartnerJoined;
        final partnerName = roomController.partnerName ?? 'Партнёр';
        final bothOnline = roomController.areBothOnline;
        final streak = roomController.effectiveStreak;
        final caredCount = roomController.caredTodayCount;

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: GestureDetector(
                key: const Key('pill_partner_status'),
                onTap: () => _showRoomSheet(context, session.roomCode),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.pillBackground,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: bothOnline
                          ? const Color(0x66F27B6D)
                          : AppColors.pillBorder,
                      width: 1.5,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.pillShadow,
                        blurRadius: 14,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: !joined
                              ? AppColors.energyHighStart
                              : (bothOnline
                                  ? const Color(0xFF66BA78)
                                  : AppColors.cocoaSoft.withValues(alpha: 0.38)),
                          boxShadow: bothOnline
                              ? const [
                                  BoxShadow(
                                    color: Color(0x6666BA78),
                                    blurRadius: 6,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          !joined
                              ? 'Код ${session.roomCode}'
                              : (bothOnline
                                  ? '$partnerName • рядом 🩷'
                                  : '$partnerName • не в сети'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: cozyTextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.cocoa,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        joined ? Icons.tune_rounded : Icons.copy_rounded,
                        size: 14,
                        color: AppColors.cocoaSoft,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Streak pill
            Container(
              key: const Key('pill_streak'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.pillBackground,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.pillBorder, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.pillShadow,
                    blurRadius: 14,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🔥', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 4),
                  Text(
                    '$streak дн.',
                    style: cozyTextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.cocoa,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 6),
                  _DailyCareDots(caredCount: caredCount),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _showRoomSheet(BuildContext context, String code) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.bgCenter,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cocoa.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Комната для двоих',
                  style: cozyTextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  FirebaseBootstrap.isFirebaseReady
                      ? 'Передай этот 6-значный код партнёру'
                      : 'Локальный режим (добавьте google-services.json для синка)',
                  textAlign: TextAlign.center,
                  style: cozyTextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.cocoaSoft,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.bgCream,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.cocoa.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        code,
                        style: cozyTextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 5,
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        tooltip: 'Скопировать код',
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: code));
                          Navigator.pop(sheetCtx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Код $code скопирован!'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.copy_rounded,
                          color: AppColors.cocoa,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                TextButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    roomController.leaveRoom();
                  },
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: Color(0xFFB33E30),
                  ),
                  label: Text(
                    'Выйти из комнаты',
                    style: cozyTextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFB33E30),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DailyCareDots extends StatelessWidget {
  const _DailyCareDots({required this.caredCount});

  final int caredCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _dot(caredCount >= 1),
        const SizedBox(width: 3),
        _dot(caredCount >= 2),
      ],
    );
  }

  Widget _dot(bool active) {
    return Container(
      width: 6.5,
      height: 6.5,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active
            ? const Color(0xFFF08A7B)
            : AppColors.cocoa.withValues(alpha: 0.18),
      ),
    );
  }
}
