import 'package:material_ui/material_ui.dart';

import 'design.dart';
import 'frosted.dart';

Route<void> featureRoute(BuildContext context, Widget view) =>
    PageRouteBuilder<void>(
      transitionDuration: motionTime(context, 210),
      reverseTransitionDuration: motionTime(context, 145),
      pageBuilder: (context, animation, secondary) => view,
      transitionsBuilder: (context, animation, secondary, child) =>
          FadeTransition(opacity: animation, child: child),
    );

class FeatureFrame extends StatelessWidget {
  const FeatureFrame({
    super.key,
    required this.name,
    required this.child,
    this.trailing,
  });
  final String name;
  final Widget child;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    RoundTool(
                      label: '返回',
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: type(22, weight: FontWeight.w700),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
              ),
              const Divider(height: 1, color: line),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<bool> confirmFeature(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      animationStyle: quiet(context) ? AnimationStyle.noAnimation : null,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: FrostedSurface(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('确认$name？', style: type(20, weight: FontWeight.w700)),
                const SizedBox(height: 10),
                const Text('将使用当前会话向网易云提交。'),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('取消'),
                      ),
                      FilledButton(
                        key: const ValueKey('feature-confirm'),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('确认提交'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ) ??
    false;
