import 'package:cupertino_ui/cupertino_ui.dart';

import 'appearance.dart';
import 'design.dart';
import 'feature_layout.dart';

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});
  @override
  Widget build(BuildContext context) {
    final model = AppearanceScope.of(context)!;
    const modes = [null, Brightness.light, Brightness.dark];
    return FeatureFrame(
      name: '外观设置',
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('显示模式', style: type(22, weight: FontWeight.w700)),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: ModeSelector(
              const ['系统', '浅色', '深色'],
              modes.indexOf(model.brightness),
              (index) => model.change(modes[index], model.tint),
            ),
          ),
          const SizedBox(height: 30),
          Text('主题色', style: type(22, weight: FontWeight.w700)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 14,
            runSpacing: 10,
            children: [
              for (final tint in StudioTint.values)
                SpringTap(
                  key: ValueKey('tint-${tint.name}'),
                  label: tint.label,
                  selected: model.tint == tint,
                  onTap: () => model.change(model.brightness, tint),
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: palette(context).dark
                                ? tint.dark
                                : tint.light,
                            shape: BoxShape.circle,
                          ),
                          child: softSwap(
                            context,
                            child: model.tint == tint
                                ? Icon(
                                    CupertinoIcons.checkmark,
                                    color: palette(context).paper,
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(tint.label, style: type(13)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
