import 'package:material_ui/material_ui.dart';

import '../controllers/calf_controller.dart';
import '../painters/calf_painter.dart';

/// Full-viewport interactive touch/mouse canvas rendering the layered 2D calf.
class CalfCanvas extends StatelessWidget {
  const CalfCanvas({super.key, required this.controller});

  final CalfController controller;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        controller.updateViewport(constraints.biggest);

        return ListenableBuilder(
          listenable: controller,
          builder: (context, child) {
            return MouseRegion(
              cursor: controller.isDragging
                  ? SystemMouseCursors.grabbing
                  : SystemMouseCursors.grab,
              child: child,
            );
          },
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) =>
                controller.handlePointerDown(event.pointer, event.localPosition),
            onPointerMove: (event) =>
                controller.handlePointerMove(event.pointer, event.localPosition),
            onPointerUp: (event) => controller.handlePointerUp(event.pointer),
            onPointerCancel: (event) =>
                controller.handlePointerCancel(event.pointer),
            child: RepaintBoundary(
              child: CustomPaint(
                painter: CalfPainter(controller: controller),
                size: Size.infinite,
              ),
            ),
          ),
        );
      },
    );
  }
}
