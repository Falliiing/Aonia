import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import 'studio/backend.dart';
import 'studio/controller.dart';
import 'ui/cloud_pages.dart';
import 'ui/design.dart';
import 'ui/feature_center.dart';
import 'ui/feature_layout.dart';
import 'ui/frosted.dart';
import 'ui/glass_nav.dart';
import 'ui/pages.dart';
import 'ui/record_widgets.dart';
import 'ui/sheets.dart';
import 'ui/social_messages.dart';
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
  Widget build(BuildContext context) => CupertinoApp(
    title: 'Aonia',
    debugShowCheckedModeBanner: false,
    localizationsDelegates: GlobalCupertinoLocalizations.delegates,
    supportedLocales: const [Locale('zh'), Locale('en')],
    theme: CupertinoThemeData(
      primaryColor: const CupertinoDynamicColor.withBrightness(
        color: Color(0xffbf2951),
        darkColor: Color(0xffff819e),
      ),
      textTheme: CupertinoTextThemeData(
        textStyle: type(16, color: CupertinoColors.label),
      ),
    ),
    builder: (context, child) => DefaultTextStyle(
      style: type(16, color: palette(context).ink),
      child: child!,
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
  final _scene = WaterSceneLink();
  StudioController? _studio;
  bool _failed = false;
  int _page = 0, _sleeve = 0, _notice = 0;
  Timer? _timer;
  String? _message;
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
      final studio = _studio = StudioController(backend);
      studio.addListener(_changed);
      await studio.initialize();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _changed() {
    if (!mounted) return;
    final studio = _studio!;
    if (_notice != studio.noticeNumber) {
      _notice = studio.noticeNumber;
      _message = studio.notice;
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _message = null);
      });
    }
    setState(() {});
  }

  void _push(Widget page) =>
      Navigator.of(context).push(featureRoute(context, page));
  void _library() => _push(LibraryPage(studio: _studio!));
  Future<void> _import() async {
    final studio = _studio!;
    final before = studio.tracks.length;
    await studio.importAudio();
    if (mounted &&
        ModalRoute.isCurrentOf(context) == true &&
        studio.tracks.length > before) {
      _library();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _studio?.removeListener(_changed);
    _studio?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final studio = _studio, colors = palette(context);
    final ready =
        studio != null && studio.ready && studio.loadError == null && !_failed;
    final overlay = colors.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(
        statusBarColor: clear,
        systemNavigationBarColor: colors.paper,
      ),
      child: GlassPage(
        color: colors.paper,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1256),
              child: LayoutBuilder(
                builder: (context, box) {
                  final side = pageInset(box.maxWidth);
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: WaterScene(
                          link: _scene,
                          child: ColoredBox(
                            color: colors.paper,
                            child: Column(
                              children: [
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    side,
                                    12,
                                    side,
                                    6,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Icon(
                                              CupertinoIcons.music_note_2,
                                              color: colors.accent,
                                              size: 27,
                                            ),
                                            const SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                'Aonia',
                                                style: type(
                                                  24,
                                                  weight: FontWeight.w800,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: colors.surface,
                                          borderRadius: BorderRadius.circular(
                                            50,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            RoundTool(
                                              key: const ValueKey('features'),
                                              label: '音乐服务',
                                              icon: CupertinoIcons
                                                  .square_grid_2x2,
                                              onTap: ready
                                                  ? () => _push(
                                                      FeatureCenter(
                                                        studio: studio,
                                                      ),
                                                    )
                                                  : null,
                                            ),
                                            RoundTool(
                                              key: const ValueKey('search'),
                                              label: '搜索',
                                              icon: CupertinoIcons.search,
                                              onTap: ready
                                                  ? () => setState(
                                                      () => _page = 1,
                                                    )
                                                  : null,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      RoundTool(
                                        key: const ValueKey('import'),
                                        label: '导入音乐',
                                        icon: CupertinoIcons.plus,
                                        fill: colors.ink,
                                        color: colors.surface,
                                        onTap: ready && !studio.importing
                                            ? _import
                                            : null,
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: softSwap(
                                    context,
                                    expand: true,
                                    child: !ready
                                        ? Center(
                                            key: ValueKey(
                                              _failed ||
                                                  studio?.loadError != null,
                                            ),
                                            child:
                                                _failed ||
                                                    studio?.loadError != null
                                                ? EmptyShelf(
                                                    icon: CupertinoIcons
                                                        .music_albums,
                                                    text:
                                                        studio?.loadError ??
                                                        '曲库暂不可用',
                                                    action: '重试',
                                                    onTap:
                                                        studio?.initialize ??
                                                        _start,
                                                  )
                                                : const GlassActivity(),
                                          )
                                        : switch (_page) {
                                            0 => ListeningPage(
                                              studio: studio,
                                              index: _sleeve,
                                              onBrowse: (index) => setState(
                                                () => _sleeve = index,
                                              ),
                                              onLibrary: _library,
                                              onDiscovery: () => _push(
                                                FeatureFrame(
                                                  name: '推荐歌单',
                                                  child: CloudDiscoveryPage(
                                                    studio: studio,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            1 => SearchPage(studio: studio),
                                            2 => MessagesPage(studio: studio),
                                            _ => ProfilePage(
                                              studio: studio,
                                              embedded: true,
                                            ),
                                          },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 4,
                        left: 16,
                        right: 16,
                        child: reveal(
                          context,
                          !ready
                              ? null
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    reveal(
                                      context,
                                      _message == null
                                          ? null
                                          : Padding(
                                              key: ValueKey(_message),
                                              padding: const EdgeInsets.only(
                                                bottom: 8,
                                              ),
                                              child: IgnorePointer(
                                                child: Semantics(
                                                  liveRegion: true,
                                                  child: FrostedSurface(
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 18,
                                                            vertical: 8,
                                                          ),
                                                      child: Text(
                                                        _message!,
                                                        style: type(14),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                    ),
                                    reveal(
                                      context,
                                      studio.current == null
                                          ? null
                                          : Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 8,
                                              ),
                                              child: SizedBox(
                                                width: math.min(
                                                  box.maxWidth - 32,
                                                  428,
                                                ),
                                                child: MiniPlayer(
                                                  studio: studio,
                                                  onOpen: () => openPlayer(
                                                    context,
                                                    studio,
                                                  ),
                                                ),
                                              ),
                                            ),
                                    ),
                                    SizedBox(
                                      width: math.min(box.maxWidth - 40, 372),
                                      child: GlassNav(
                                        index: _page,
                                        onSelect: (page) {
                                          if (_page != page) {
                                            setState(() => _page = page);
                                          }
                                        },
                                        scene: _scene,
                                      ),
                                    ),
                                  ],
                                ),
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
