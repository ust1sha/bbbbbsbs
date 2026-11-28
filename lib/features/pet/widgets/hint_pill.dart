import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../controllers/calf_controller.dart';
import 'cozy_pill.dart';

/// Floating unobtrusive hint pill at the top of the screen.
class HintPill extends StatelessWidget {
  const HintPill({super.key, required this.controller});

  final CalfController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return CozyPill(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Row(
              key: ValueKey('${controller.hintIcon}_${controller.hintText}'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  controller.hintIcon,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    controller.hintText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.cocoaHint,
                      letterSpacing: 0.2,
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
