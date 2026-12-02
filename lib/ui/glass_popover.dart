import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';

import 'design.dart';
import 'liquid_surface.dart';

Rect anchorRect(BuildContext context) {
  final box = context.findRenderObject()! as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}

Future<T?> glassPopover<T>(
  BuildContext context,
  Rect anchor, {
  required String title,
  required WidgetBuilder builder,
  double width = 286,
  bool showTitle = true,
  bool scrollContent = true,
}) {
  final navigator = Navigator.of(context),
      overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
  final rect = overlay.globalToLocal(anchor.topLeft) & anchor.size;
  return navigator.push(
    RawDialogRoute<T>(
      barrierLabel: '关闭$title',
      barrierColor: const Color(0x2408101a),
      transitionDuration: motionTime(context, 220),
      transitionBuilder: (_, animation, secondary, child) => child,
      pageBuilder: (context, animation, secondary) => LayoutBuilder(
        builder: (context, constraints) {
          final safe = MediaQuery.paddingOf(context),
              keyboard = MediaQuery.viewInsetsOf(context).bottom;
          final panelWidth = math.min(
            width,
            constraints.maxWidth - safe.horizontal - 20,
          );
          final left = (rect.center.dx - panelWidth / 2).clamp(
            safe.left + 10,
            constraints.maxWidth - panelWidth - safe.right - 10,
          );
          final topLimit = safe.top + 10;
          final bottomLimit = math.max(
            topLimit,
            constraints.maxHeight - safe.bottom - keyboard - 10,
          );
          final above = rect.top - topLimit > bottomLimit - rect.bottom;
          final edge = (above ? rect.top - 6 : rect.bottom + 6).clamp(
            topLimit,
            bottomLimit,
          );
          final align = Alignment(
            ((rect.center.dx - left) / panelWidth * 2 - 1).clamp(-1, 1),
            above ? 1 : -1,
          );
          final curve = animation.drive(CurveTween(curve: cleanEase));
          return Stack(
            children: [
              Positioned(
                left: left,
                width: panelWidth,
                top: above ? null : edge,
                bottom: above ? constraints.maxHeight - edge : null,
                child: FadeTransition(
                  opacity: curve,
                  child: ScaleTransition(
                    alignment: align,
                    scale: Tween(begin: .76, end: 1.0).animate(curve),
                    child: LiquidSurface(
                      radius: 26,
                      density: .95,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: math.min(
                            450,
                            math.max(
                              0,
                              above ? edge - topLimit : bottomLimit - edge,
                            ),
                          ),
                        ),
                        child: !scrollContent
                            ? Padding(
                                padding: const EdgeInsets.all(12),
                                child: builder(context),
                              )
                            : SingleChildScrollView(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (showTitle)
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          10,
                                          5,
                                          6,
                                          8,
                                        ),
                                        child: Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: type(
                                            14,
                                            weight: FontWeight.w700,
                                            color: palette(context).muted,
                                          ),
                                        ),
                                      ),
                                    builder(context),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class MenuLine extends StatelessWidget {
  const MenuLine(
    this.label,
    this.icon,
    this.tap, {
    super.key,
    this.selected = false,
    this.destructive = false,
    this.trailing,
  });
  final String label;
  final String? trailing;
  final IconData icon;
  final VoidCallback? tap;
  final bool selected, destructive;
  @override
  Widget build(BuildContext context) {
    final colors = palette(context),
        color = destructive
            ? colors.error
            : selected
            ? colors.accent
            : colors.ink;
    return SpringTap(
      label: trailing == null ? label : '$label，$trailing',
      onTap: tap,
      hint: false,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: type(15, color: color),
              ),
            ),
            if (trailing != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(trailing!, style: type(12, color: colors.muted)),
              ),
            if (selected)
              Icon(CupertinoIcons.check_mark, size: 16, color: color),
          ],
        ),
      ),
    );
  }
}
