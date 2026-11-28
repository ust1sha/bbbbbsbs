import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../models/couple_note.dart';

/// Speech-bubble / courier letter displayed above the calf when a note is active.
class CourierNoteBubble extends StatelessWidget {
  const CourierNoteBubble({
    super.key,
    required this.note,
    required this.isFromMe,
    required this.onDismiss,
  });

  final CoupleNote note;
  final bool isFromMe;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: ConstrainedBox(
        key: ValueKey(note.id),
        constraints: const BoxConstraints(maxWidth: 290),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
              decoration: BoxDecoration(
                color: const Color(0xF5FFFDF9),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: AppColors.cocoa.withValues(alpha: 0.16),
                  width: 1.8,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x184A352A),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Text('💌', style: TextStyle(fontSize: 18)),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isFromMe
                              ? 'Твоя записка (${_formatTime(note.sentAt)})'
                              : '${note.senderName} пишет • ${_formatTime(note.sentAt)}',
                          style: cozyTextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.cocoaSoft,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          note.text,
                          style: cozyTextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.cocoa,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    key: const Key('btn_dismiss_note'),
                    onTap: onDismiss,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: AppColors.cocoaSoft.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            CustomPaint(
              size: const Size(18, 9),
              painter: _BubbleTailPainter(),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

class _BubbleTailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.5, size.height)
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path, Paint()..color = const Color(0xF5FFFDF9));
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width * 0.5, size.height)
        ..lineTo(size.width, 0),
      Paint()
        ..color = AppColors.cocoa.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
