import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'studio/backend.dart';
import 'studio/controller.dart';
import 'ui/design.dart';
import 'ui/feature_center.dart';
import 'ui/cloud_pages.dart';
import 'ui/glass_nav.dart';
import 'ui/record_widgets.dart';
import 'ui/sheets.dart';
import 'ui/social_profile.dart';
import 'ui/water_scene.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AoniaApp());
}

class AoniaApp extends StatelessWidget {
  const AoniaApp({super.key, this.connect = openStudio});
  final Future<StudioBackend> Function() connect;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Aonia',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: paper,
      fontFamilyFallback: const [
        'Microsoft YaHei',
        'PingFang SC',
        'Noto Sans CJK SC',
        'sans-serif',
      ],
      colorScheme: ColorScheme.fromSeed(seedColor: pine)
          .copyWith(primary: pine, surface: paper, onSurface: ink),
      tooltipTheme: const TooltipThemeData(
        waitDuration: Duration(milliseconds: 450),
      ),
    ),
    home: _ListeningRoom(connect: connect),
  );
}

class _ListeningRoom extends StatefulWidget {
  const _ListeningRoom({required this.connect});
  final Future<StudioBackend> Function() connect;
  @override
  State<_ListeningRoom> createState() => _ListeningRoomState();
}

class _ListeningRoomState extends State<_ListeningRoom> {
  StudioController? _studio;
  final _waterScene = WaterSceneLink();
  bool _failed = false;
  int _page = 0, _notice = 0;
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    if (_failed) setState(() => _failed = false);
    try {
      final backend = await widget.connect();
      if (!mounted) {
        await backend.close();
        return;
      }
      final studio = StudioController(backend);
      _studio = studio;
      studio.addListener(_changed);
      await studio.initialize();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _changed() {
    if (!mounted) return;
    final studio = _studio!;
    if (studio.noticeNumber != _notice) {
      _notice = studio.noticeNumber;
      final message = studio.notice;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(message),
              behavior: SnackBarBehavior.floating,
              margin: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                studio.current == null ? 83 : 150,
              ),
              duration: const Duration(seconds: 2),
            ),
          );
      });
    }
    setState(() {});
  }

  void _select(int page) {
    if (_page != page) setState(() => _page = page);
  }

  @override
  void dispose() {
    _studio?.removeListener(_changed);
    _studio?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final studio = _studio;
    final loading = studio == null || !studio.ready;
    final error = _failed || studio?.loadError != null;
    final showStudio = !loading && !error;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: paper,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1192),
              child: LayoutBuilder(
                builder: (context, box) {
                  final side = box.maxWidth < 600 ? 20.0 : 36.0;
                  return Stack(
                    children: [
                      WaterScene(
                        link: _waterScene,
                        child: Material(
                          color: paper,
                          child: Column(
                            children: [
                              Padding(
                                padding: EdgeInsets.fromLTRB(side, 8, side, 0),
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minHeight: 56,
                                  ),
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(color: line),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Expanded(
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: _Wordmark(),
                                          ),
                                        ),
                                      ),
                                      RoundTool(
                                        key: const ValueKey('features'),
                                        label: '音乐服务',
                                        icon: Icons.grid_view_rounded,
                                        onTap: showStudio
                                            ? () => Navigator.of(context).push(
                                                featureRoute(
                                                  context,
                                                  FeatureCenter(studio: studio),
                                                ),
                                              )
                                            : null,
                                      ),
                                      RoundTool(
                                        key: const ValueKey('search'),
                                        label: '搜索',
                                        icon: Icons.search_rounded,
                                        onTap: showStudio
                                            ? () => openMusicSheet(
                                                context,
                                                SearchSheet(studio: studio),
                                              )
                                            : null,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                child: error
                                    ? Center(
                                        child: EmptyShelf(
                                          icon: Icons.library_music_outlined,
                                          text: studio?.loadError ?? '曲库暂不可用',
                                          action: '重试',
                                          onTap: studio == null
                                              ? _start
                                              : studio.initialize,
                                        ),
                                      )
                                    : !showStudio
                                    ? const Center(
                                        child: CircularProgressIndicator(),
                                      )
                                    : AnimatedSwitcher(
                                        duration: motionTime(context, 210),
                                        reverseDuration: motionTime(
                                          context,
                                          130,
                                        ),
                                        switchInCurve: cleanEase,
                                        layoutBuilder: (current, previous) =>
                                            Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                for (final old in previous)
                                                  ExcludeSemantics(
                                                    child: IgnorePointer(
                                                      child: old,
                                                    ),
                                                  ),
                                                ?current,
                                              ],
                                            ),
                                        transitionBuilder: (child, animation) =>
                                            FadeTransition(
                                              opacity: animation,
                                              child: child,
                                            ),
                                        child: switch (_page) {
                                          3 => ProfilePage(
                                            key: const ValueKey('my-profile'),
                                            studio: studio,
                                            embedded: true,
                                          ),
                                          2 => CloudLikesPage(
                                            key: const ValueKey('cloud-likes'),
                                            studio: studio,
                                          ),
                                          1 => CloudChartsPage(
                                            key: const ValueKey('cloud-charts'),
                                            studio: studio,
                                          ),
                                          _ => CloudDiscoveryPage(
                                            key: const ValueKey('cloud-discovery'),
                                            studio: studio,
                                          ),
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (showStudio)
                        Positioned(
                          left: side,
                          right: side,
                          bottom: 10,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 505,
                                ),
                                child: softSwap(
                                  context,
                                  lift: true,
                                  child: studio.current == null
                                      ? const SizedBox.shrink(
                                          key: ValueKey('silent'),
                                        )
                                      : Padding(
                                          key: const ValueKey('mini'),
                                          padding: const EdgeInsets.only(
                                            bottom: 8,
                                          ),
                                          child: MiniPlayer(
                                            studio: studio,
                                            onOpen: () => openMusicSheet(
                                              context,
                                              PlayerSheet(studio: studio),
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                              SizedBox(
                                width: math.min(box.maxWidth - side * 2, 356),
                                child: GlassNav(
                                  index: _page,
                                  onSelect: _select,
                                  scene: _waterScene,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Aonia',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ink,
            borderRadius: BorderRadius.circular(7),
          ),
          child: const Icon(Icons.graphic_eq_rounded, color: acid, size: 21),
        ),
        const SizedBox(width: 8),
        Text('Aonia', style: type(25, weight: FontWeight.w800)),
      ],
    ),
  );
}
