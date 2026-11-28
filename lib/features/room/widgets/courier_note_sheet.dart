import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';

const List<String> kQuickNoteStatuses = [
  'Скучаю 🩷',
  'Обнимаю 🫂',
  'Думаю о тебе ✨',
  'Покорми телёнка! 🥛',
  'Скоро буду дома 🏡',
];

/// Opens a cozy bottom sheet allowing the user to send a quick status or custom note.
Future<void> showCourierNoteSheet(
  BuildContext context, {
  required ValueChanged<String> onSendNote,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.bgCenter,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _CourierNoteSheetBody(onSendNote: onSendNote),
  );
}

class _CourierNoteSheetBody extends StatefulWidget {
  const _CourierNoteSheetBody({required this.onSendNote});

  final ValueChanged<String> onSendNote;

  @override
  State<_CourierNoteSheetBody> createState() => _CourierNoteSheetBodyState();
}

class _CourierNoteSheetBodyState extends State<_CourierNoteSheetBody> {
  final TextEditingController _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _send(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return;
    widget.onSendNote(clean);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cocoa.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Теленок-курьер 💌',
              textAlign: TextAlign.center,
              style: cozyTextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              'Быстрый статус или короткая записка для партнёра',
              textAlign: TextAlign.center,
              style: cozyTextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.cocoaSoft,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final status in kQuickNoteStatuses)
                  ActionChip(
                    label: Text(
                      status,
                      style: cozyTextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    backgroundColor: AppColors.bgCream,
                    side: BorderSide(
                      color: AppColors.cocoa.withValues(alpha: 0.14),
                    ),
                    shape: const StadiumBorder(),
                    onPressed: () => _send(status),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('input_courier_note'),
              controller: _textController,
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: _send,
              decoration: InputDecoration(
                hintText: 'Или напиши свою записку...',
                counterText: '',
                filled: true,
                fillColor: AppColors.bgCream,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(
                    color: AppColors.cocoa.withValues(alpha: 0.14),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(
                    color: AppColors.cocoa.withValues(alpha: 0.14),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(
                    color: AppColors.cocoa,
                    width: 1.8,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              key: const Key('btn_send_note'),
              onPressed: () => _send(_textController.text),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.cocoa,
                foregroundColor: AppColors.bgCenter,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: Text(
                'Отправить телёнком',
                style: cozyTextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AppColors.bgCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
