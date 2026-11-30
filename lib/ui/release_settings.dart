import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../updates/releases.dart';
import 'design.dart';
import 'liquid_surface.dart';

class ReleaseScope extends InheritedWidget {
  const ReleaseScope({super.key, required this.model, required super.child});
  final ReleaseUpdates model;
  static ReleaseUpdates? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReleaseScope>()?.model;
  @override
  bool updateShouldNotify(ReleaseScope oldWidget) => oldWidget.model != model;
}

Future<void> _openRelease() =>
    const MethodChannel('aonia/window').invokeMethod<void>('openReleases');

Future<void> showReleaseNotice(BuildContext context, ReleaseUpdates model) =>
    Navigator.of(context).push<void>(
      RawDialogRoute<void>(
        barrierLabel: '关闭更新提醒',
        barrierColor: const Color(0x520c121b),
        transitionDuration: motionTime(context, 220),
        transitionBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(
              begin: .96,
              end: 1.0,
            ).animate(animation.drive(CurveTween(curve: cleanEase))),
            child: child,
          ),
        ),
        pageBuilder: (dialog, _, _) => SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 390),
                child: LiquidSurface(
                  radius: 30,
                  density: .96,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(23),
                    child: _ReleaseNotice(model),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

class _ReleaseNotice extends StatefulWidget {
  const _ReleaseNotice(this.model);
  final ReleaseUpdates model;
  @override
  State<_ReleaseNotice> createState() => _ReleaseNoticeState();
}

class _ReleaseNoticeState extends State<_ReleaseNotice> {
  String? error;
  bool busy = false;
  Future<void> act(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = '操作未完成，请稍后在设置中重试';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              'Aonia ${widget.model.latest}',
              style: type(25, weight: FontWeight.w700),
            ),
          ),
          RoundTool(
            label: '关闭',
            icon: CupertinoIcons.xmark,
            size: 36,
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Text(
        '新版本已发布，当前版本 ${widget.model.installed}。',
        style: type(16, color: palette(context).muted),
      ),
      const SizedBox(height: 18),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ActionPill(
            '查看新版',
            primary: true,
            icon: CupertinoIcons.arrow_up_right,
            onTap: busy ? null : () => act(_openRelease),
          ),
          ActionPill(
            '30 天不再提示',
            key: const ValueKey('release-snooze'),
            onTap: busy ? null : () => act(() => widget.model.mute(true)),
          ),
        ],
      ),
      if (error != null)
        Text(error!, style: type(14, color: palette(context).error)),
    ],
  );
}

class ReleaseSettings extends StatefulWidget {
  const ReleaseSettings({super.key, required this.model});
  final ReleaseUpdates model;
  @override
  State<ReleaseSettings> createState() => _ReleaseSettingsState();
}

class _ReleaseSettingsState extends State<ReleaseSettings> {
  final token = TextEditingController();
  bool editing = false, saving = false;
  String? error;
  @override
  void dispose() {
    token.dispose();
    super.dispose();
  }

  Future<void> act(Future<void> Function() operation) async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await operation();
    } catch (_) {
      if (mounted) setState(() => error = '操作未完成，请检查设备或重试');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.model,
    builder: (context, _) {
      final model = widget.model,
          colors = palette(context),
          disabled = saving || model.status == UpdateStatus.checking;
      final description = switch (model.status) {
        UpdateStatus.idle => '稳定版',
        UpdateStatus.checking => '正在连接 GitHub…',
        UpdateStatus.current => '已是最新稳定版',
        UpdateStatus.available => '有新版本 ${model.latest}',
        UpdateStatus.access => '这个发布仓库需要 GitHub 读取权限',
        UpdateStatus.limited => 'GitHub 请求过多，请稍后重试或使用仓库授权',
        UpdateStatus.unavailable => '暂时无法检查更新，请稍后重试',
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('软件更新', style: type(22, weight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                CupertinoIcons.arrow_down_circle,
                size: 24,
                color: colors.accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Aonia ${model.installed}',
                  style: type(18, weight: FontWeight.w600),
                ),
              ),
              RoundTool(
                key: const ValueKey('check-release'),
                label: '检查更新',
                icon: CupertinoIcons.refresh,
                fill: colors.fill,
                onTap: disabled ? null : () => model.check(manual: true),
              ),
            ],
          ),
          Semantics(
            liveRegion: true,
            child: softSwap(
              context,
              alignment: Alignment.centerLeft,
              child: Text(
                description,
                key: ValueKey(description),
                style: type(15, color: colors.muted),
              ),
            ),
          ),
          if (model.status == UpdateStatus.available)
            ActionPill(
              '查看新版',
              icon: CupertinoIcons.arrow_up_right,
              onTap: () => act(_openRelease),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ActionPill(
                model.muted ? '恢复启动提醒' : '30 天不再提示',
                key: const ValueKey('settings-snooze'),
                icon: CupertinoIcons.bell,
                onTap: disabled
                    ? null
                    : () => act(() => model.mute(!model.muted)),
              ),
              ActionPill(
                model.authorized ? '管理仓库授权' : '仓库授权',
                key: const ValueKey('release-access'),
                icon: CupertinoIcons.lock,
                onTap: () => setState(() {
                  editing = !editing;
                  token.clear();
                  error = null;
                }),
              ),
            ],
          ),
          reveal(
            context,
            !editing
                ? null
                : Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '仅需 coferkim/Aonia 的 Contents 只读权限。令牌加密保存在此设备，仅发送给 GitHub。',
                          style: type(14, color: colors.muted),
                        ),
                        const SizedBox(height: 8),
                        GlassInput(
                          controller: token,
                          obscureText: true,
                          enableSuggestions: false,
                          autocorrect: false,
                          placeholder: 'GitHub 细粒度令牌',
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            ActionPill(
                              '保存并检查',
                              onTap: disabled
                                  ? null
                                  : () => act(() async {
                                      final value = token.text.trim();
                                      if (value.isEmpty ||
                                          value.length > 255 ||
                                          RegExp(r'\s').hasMatch(value)) {
                                        setState(() => error = '请输入有效的令牌');
                                        return;
                                      }
                                      token.clear();
                                      await model.setAccess(value);
                                      if (mounted) {
                                        setState(() => editing = false);
                                      }
                                    }),
                            ),
                            if (model.authorized)
                              ActionPill(
                                '移除授权',
                                onTap: disabled
                                    ? null
                                    : () => act(() async {
                                        await model.setAccess(null);
                                        token.clear();
                                        if (mounted) {
                                          setState(() => editing = false);
                                        }
                                      }),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
          if (error != null) Text(error!, style: type(14, color: colors.error)),
        ],
      );
    },
  );
}
