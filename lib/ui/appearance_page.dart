import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:file_selector/file_selector.dart';

import '../studio/controller.dart';
import 'appearance.dart';
import 'design.dart';
import 'feature_account.dart';
import 'feature_center.dart' show FeatureCenter;
import 'feature_layout.dart';
import 'liquid_surface.dart';
import 'release_settings.dart';

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key, this.studio});
  final StudioController? studio;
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
                  model.accent(false),
                  model.accent(true),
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
                      '${model.rgb == null ? model.tint.label : '自定义'} · ${model.finish.label}',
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
                  selected: model.rgb == null && model.tint == tint,
                  onTap: () =>
                      model.change(model.brightness, tint, preset: true),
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
                            child: model.rgb == null && model.tint == tint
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
          _CustomAppearance(model),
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
          const SizedBox(height: 30),
          Text('全屏黑胶', style: type(22, weight: FontWeight.w700)),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: ModeSelector(
              VinylDiscAnchor.values.map((anchor) => anchor.label).toList(),
              model.discAnchor.index,
              (index) => model.setDiscAnchor(VinylDiscAnchor.values[index]),
            ),
          ),
          if (ReleaseScope.of(context) case final releases?) ...[
            const SizedBox(height: 30),
            ReleaseSettings(model: releases),
          ],
          if (studio case final controller?) ...[
            const SizedBox(height: 24),
            ListenableBuilder(
              listenable: controller.together,
              builder: (context, _) => StudioRow(
                title: '一起听',
                detail: '开启后，启动时恢复房间',
                leading: const Icon(CupertinoIcons.headphones),
                trailing: CupertinoSwitch(
                  value: controller.together.enabled,
                  onChanged: (value) async {
                    try {
                      await controller.together.setEnabled(value);
                    } catch (_) {
                      controller.notifyUser('未能保存一起听设置');
                    }
                  },
                ),
              ),
            ),
            StudioRow(
              title: '账号管理',
              leading: const Icon(CupertinoIcons.person_crop_circle),
              onTap: () async {
                try {
                  final user = await controller.viewer;
                  if (context.mounted) {
                    await Navigator.push(
                      context,
                      featureRoute(
                        context,
                        QrAccountPage(
                          call: controller.backend.runFeature,
                          signedIn: user != null,
                          onAccountChanged: controller.refreshAccount,
                        ),
                      ),
                    );
                  }
                } catch (_) {
                  controller.notifyUser('无法获取账号状态');
                }
              },
            ),
            StudioRow(
              key: const ValueKey('features'),
              title: '音乐服务（开发者模式）',
              leading: const Icon(CupertinoIcons.square_grid_2x2),
              onTap: () => Navigator.push(
                context,
                featureRoute(context, FeatureCenter(studio: controller)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CustomAppearance extends StatefulWidget {
  const _CustomAppearance(this.model);
  final Appearance model;
  @override
  State<_CustomAppearance> createState() => _CustomAppearanceState();
}

class _CustomAppearanceState extends State<_CustomAppearance> {
  late final color = TextEditingController(
    text: widget.model.rgb == null
        ? ''
        : '#${widget.model.rgb!.toRadixString(16).padLeft(6, '0').toUpperCase()}',
  );
  String? error;
  bool loading = false;
  @override
  void dispose() {
    color.dispose();
    super.dispose();
  }

  void apply() {
    final next = Appearance.parseRgb(color.text);
    setState(() => error = next == null ? '颜色格式：#3B82F6 或 59,130,246' : null);
    if (next != null) widget.model.setRgb(next);
  }

  Future<void> pick() async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'TTF / OTF',
            extensions: ['ttf', 'otf'],
            mimeTypes: ['font/ttf', 'font/otf', 'application/octet-stream'],
            uniformTypeIdentifiers: [
              'public.truetype-font',
              'public.opentype-font',
            ],
          ),
        ],
      );
      if (file == null || !mounted) return;
      if (await file.length() > 48 * 1024 * 1024) throw const FormatException();
      final bytes = await file.readAsBytes();
      if (mounted) await widget.model.importFont(bytes, file.name);
    } catch (_) {
      if (mounted) setState(() => error = '未能导入字体，请选择小于 48 MB 的 TTF 或 OTF 文件');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: GlassInput(
                key: const ValueKey('theme-rgb'),
                controller: color,
                placeholder: '#RRGGBB 或 R,G,B',
                decoration: fieldDecoration(context),
                onSubmitted: (_) => apply(),
              ),
            ),
            RoundTool(
              label: '应用颜色',
              icon: CupertinoIcons.checkmark,
              onTap: apply,
            ),
          ],
        ),
        const SizedBox(height: 18),
        StudioRow(
          title: '界面字体',
          detail: model.fontName ?? '系统默认',
          leading: const Icon(CupertinoIcons.textformat),
          onTap: loading ? null : pick,
          trailing: model.fontId == null
              ? null
              : RoundTool(
                  label: '恢复系统字体',
                  icon: CupertinoIcons.arrow_counterclockwise,
                  onTap: model.resetFont,
                ),
        ),
        StudioRow(
          title: '字号',
          detail: '${(model.fontScale * 100).round()}%',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RoundTool(
                label: '缩小字号',
                icon: CupertinoIcons.minus,
                size: 36,
                onTap: model.fontScale <= .8
                    ? null
                    : () => model.setScale(model.fontScale - .05),
              ),
              RoundTool(
                label: '放大字号',
                icon: CupertinoIcons.plus,
                size: 36,
                onTap: model.fontScale >= 1.5
                    ? null
                    : () => model.setScale(model.fontScale + .05),
              ),
            ],
          ),
        ),
        if (error != null)
          Text(error!, style: type(13, color: palette(context).error)),
      ],
    );
  }
}
