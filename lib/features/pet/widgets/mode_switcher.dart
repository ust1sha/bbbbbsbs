import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../models/calf_mode.dart';

/// Bottom segmented control switching between "Сидит" and "Бежит!".
class ModeSwitcher extends StatelessWidget {
  const ModeSwitcher({
    super.key,
    required this.mode,
    required this.onModeSelected,
  });

  final CalfMode mode;
  final ValueChanged<CalfMode> onModeSelected;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xE0FFFDF9),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: AppColors.cocoa.withValues(alpha: 0.14),
            width: 2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x164A352A),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ModeButton(
              key: const Key('mode_sit'),
              label: 'Сидит',
              isActive: mode == CalfMode.sit,
              onTap: () => onModeSelected(CalfMode.sit),
            ),
            const SizedBox(width: 6),
            _ModeButton(
              key: const Key('mode_run'),
              label: 'Бежит!',
              isActive: mode == CalfMode.run,
              onTap: () => onModeSelected(CalfMode.run),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    super.key,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: isActive ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 11),
          decoration: BoxDecoration(
            color: isActive ? AppColors.cocoa : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: isActive
                ? const [
                    BoxShadow(
                      color: Color(0x3D4A352A),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: isActive ? AppColors.bgCenter : AppColors.cocoaSoft,
            ),
          ),
        ),
      ),
    );
  }
}
