import 'package:cupertino_ui/cupertino_ui.dart';

import 'appearance.dart';
import 'design.dart';
import 'feature_layout.dart';
import 'liquid_surface.dart';
import 'release_settings.dart';

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});
  @override
  Widget build(BuildContext context) {
    final model = AppearanceScope.of(context)!;
    const modes = [null, Brightness.light, Brightness.dark];
    return FeatureFrame(
      name: '设置',
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Container(
            height: 110,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(27),
              gradient: LinearGradient(
                colors: [
                  model.tint.light,
                  model.tint.dark,
                  palette(context).fill,
                ],
              ),
            ),
            child: LiquidSurface(
              radius: 26,
              density: .55,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.waveform,
                      color: palette(context).accent,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${model.tint.label} · ${model.finish.label}',
                      style: type(16, weight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 26),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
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
          const SizedBox(height: 26),
          Text('玻璃浓度', style: type(22, weight: FontWeight.w700)),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: ModeSelector(
              GlassFinish.values.map((finish) => finish.label).toList(),
              model.finish.index,
              (index) => model.change(
                model.brightness,
                model.tint,
                material: GlassFinish.values[index],
              ),
            ),
          ),
          if (ReleaseScope.of(context) case final releases?) ...[
            const SizedBox(height: 30),
            ReleaseSettings(model: releases),
          ],
        ],
      ),
    );
  }
}
