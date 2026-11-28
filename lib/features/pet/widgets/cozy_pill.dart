import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';

/// Shared frosted-cream pill surface used across the top HUD.
class CozyPill extends StatelessWidget {
  const CozyPill({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
    this.width,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.pillBackground,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.pillBorder, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: AppColors.pillShadow,
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
