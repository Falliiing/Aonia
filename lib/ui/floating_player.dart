import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../studio/controller.dart';
import '../studio/lyrics.dart';
import '../studio/track.dart';
import 'appearance.dart';
import 'cloud_art.dart';
import 'design.dart';
import 'liquid_surface.dart';
import 'player_presence.dart';
import 'sheets.dart';
import 'water_scene.dart';

const floatingChannel = MethodChannel('aonia/floating-player');

class FloatingBridge {
  FloatingBridge._(this.studio, this.appearance, this.navigator, this.scene);
  final StudioController studio;
  final Appearance? appearance;
  final NavigatorState navigator;
  final WaterSceneLink? scene;
  static FloatingBridge? _live;
  List<LyricLine> lines = [];
  String? id, lastLine;
  String? artPath;
  final firstFrame = Completer<void>();
  static Future<bool> open(
    BuildContext context,
    StudioController studio,
  ) async {
    _live?.dispose();
    final link = _live = FloatingBridge._(
      studio,
      AppearanceScope.of(context),
      Navigator.of(context),
      SceneScope.maybeOf(context),
    );
    floatingChannel.setMethodCallHandler(link.call);
    studio.addListener(link.changed);
    studio.timeline.addListener(link.tick);
    link.appearance?.addListener(link.changed);
    try {
      link.changed();
      if (await floatingChannel.invokeMethod<bool>('open') != true) {
        throw StateError('window');
      }
      await link.firstFrame.future.timeout(const Duration(seconds: 12));
      return true;
    } catch (_) {
      studio.notifyUser('无法打开桌面悬浮窗');
      link.dispose();
      return false;
    }
  }

  static void release(StudioController studio) {
    if (_live?.studio == studio) _live?.dispose();
  }

  Future<dynamic> call(MethodCall call) async {
    if (call.method == 'ready') {
      if (!firstFrame.isCompleted) firstFrame.complete();
      return;
    }
    if (call.method == 'closed') {
      dispose();
      return;
    }
    if (call.method == 'dock' && navigator.mounted) {
      final context = navigator.overlay?.context;
      if (context != null && context.mounted && studio.current != null) {
        unawaited(openPlayer(context, studio, scene: scene));
      }
    }
    final track = studio.current;
    if (call.method != 'control' || track == null) return;
    switch (call.arguments) {
      case 'toggle':
        await studio.toggle(track, studio.queue);
      case 'previous':
        await studio.skip(-1);
      case 'next':
        await studio.skip(1);
    }
  }

  void changed() {
    final track = studio.current;
    if (track == null) {
      publish();
      return;
    }
    if (id != track.id) {
      id = track.id;
      lines = [];
      artPath = null;
      studio.lyricsFor(track).then((value) {
        if (_live == this && id == track.id) {
          lines = parseLyrics(value);
          publish();
        }
      }).ignore();
      studio.backend.artwork(track).then((value) {
        if (_live == this && id == track.id && value?.scheme == 'file') {
          artPath = value!.toFilePath();
          publish();
        }
      }).ignore();
    }
    publish();
  }

  String get line {
    final index = activeLyric(lines, studio.timeline.value.position);
    return index < 0 ? lines.firstOrNull?.text ?? '' : lines[index].text;
  }

  void tick() {
    if (line != lastLine) publish();
  }

  void publish() {
    lastLine = line;
    final track = studio.current;
    floatingChannel.invokeMethod('publish', {
      'title': track?.title ?? '',
      'art': track?.art,
      'path': artPath,
      'line': lastLine,
      'playing': studio.playing,
      'next': studio.queue.length > 1 || studio.privateFm,
      'previous': studio.queue.length > 1,
      'tint': appearance?.tint.name,
      'brightness': appearance?.brightness?.name,
      'finish': appearance?.finish.name,
    }).ignore();
  }

  void dispose() {
    if (_live != this) return;
    studio.removeListener(changed);
    studio.timeline.removeListener(tick);
    appearance?.removeListener(changed);
    floatingChannel.setMethodCallHandler(null);
    _live = null;
  }
}

class FloatingPlayerApp extends StatefulWidget {
  const FloatingPlayerApp({super.key});
  @override
  State<FloatingPlayerApp> createState() => _FloatingPlayerAppState();
}

class _FloatingPlayerAppState extends State<FloatingPlayerApp> {
  final look = Appearance(), scene = WaterSceneLink();
  Map data = {};
  @override
  void initState() {
    super.initState();
    floatingChannel.setMethodCallHandler((call) async {
      if (call.method == 'state') accept(call.arguments);
    });
    floatingChannel.invokeMapMethod('read').then((value) {
      if (data.isEmpty) accept(value);
    }).ignore();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => floatingChannel.invokeMethod('ready').ignore(),
    );
  }

  void accept(dynamic value) {
    if (!mounted || value is! Map) return;
    look.brightness = Brightness.values
        .where((mode) => mode.name == value['brightness'])
        .firstOrNull;
    look.tint =
        StudioTint.values
            .where((tint) => tint.name == value['tint'])
            .firstOrNull ??
        StudioTint.rose;
    look.finish =
        GlassFinish.values
            .where((finish) => finish.name == value['finish'])
            .firstOrNull ??
        GlassFinish.balanced;
    setState(() => data = value);
  }

  @override
  void dispose() {
    floatingChannel.setMethodCallHandler(null);
    scene.dispose();
    look.dispose();
    super.dispose();
  }

  Widget art(BuildContext context, int pixels) {
    final placeholder = ColoredBox(
      color: palette(context).accentWash,
      child: Center(
        child: Icon(CupertinoIcons.music_note, color: palette(context).accent),
      ),
    );
    final remote = CloudArt(
      cloudThumbnail(data['art'], pixels),
      pixels: pixels,
      placeholder: placeholder,
    );
    return data['path'] is String
        ? Image.file(
            File(data['path']),
            fit: BoxFit.cover,
            cacheWidth: pixels,
            errorBuilder: (_, error, stack) => remote,
          )
        : remote;
  }

  @override
  Widget build(BuildContext context) => AppearanceScope(
    appearance: look,
    child: CupertinoApp(
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(brightness: look.brightness),
      home: Builder(
        builder: (context) {
          final colors = palette(context);
          return DefaultTextStyle(
            style: type(16, color: colors.ink),
            child: Stack(
              fit: StackFit.expand,
              children: [
                WaterScene(link: scene, child: art(context, 256)),
                LiquidSurface(
                  scene: scene,
                  radius: 12,
                  panel: true,
                  density: .84,
                  diffusion: 34,
                  child: PlayerPresence(
                    enabled: true,
                    builder: (context, idle) => LayoutBuilder(
                      builder: (context, box) {
                        final size = math.min(
                          124.0,
                          math.min(box.maxWidth * .26, box.maxHeight * .4),
                        );
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            AnimatedPadding(
                              duration: motionTime(context, 230),
                              curve: cleanEase,
                              padding: EdgeInsets.fromLTRB(
                                22,
                                idle ? 8 : 27,
                                22,
                                idle ? 8 : 51,
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(17),
                                    child: SizedBox.square(
                                      dimension: size,
                                      child: art(context, 240),
                                    ),
                                  ),
                                  const SizedBox(width: 17),
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            data['title'] ?? '',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: type(
                                              21,
                                              weight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 7),
                                        Flexible(
                                          child: softSwap(
                                            context,
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              data['line'] ?? '',
                                              key: ValueKey(data['line']),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: type(
                                                14,
                                                color: colors.muted,
                                                height: 1.4,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IgnorePointer(
                              ignoring: idle,
                              child: ExcludeSemantics(
                                excluding: idle,
                                child: ExcludeFocus(
                                  excluding: idle,
                                  child: AnimatedOpacity(
                                    duration: motionTime(context, 180),
                                    opacity: idle ? 0 : 1,
                                    child: Stack(
                                      children: [
                                        Align(
                                          alignment: Alignment.topCenter,
                                          child: PlayerGrip(
                                            resize: false,
                                            onStart: (_) => floatingChannel
                                                .invokeMethod('drag'),
                                          ),
                                        ),
                                        Positioned(
                                          right: 6,
                                          top: 4,
                                          child: Row(
                                            children: [
                                              RoundTool(
                                                size: 34,
                                                iconSize: 16,
                                                label: '返回主窗口',
                                                icon: CupertinoIcons
                                                    .rectangle_on_rectangle,
                                                onTap: () => floatingChannel
                                                    .invokeMethod('dock'),
                                              ),
                                              RoundTool(
                                                size: 34,
                                                iconSize: 15,
                                                label: '关闭悬浮窗',
                                                icon: CupertinoIcons.xmark,
                                                onTap: () => floatingChannel
                                                    .invokeMethod('close'),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Positioned(
                                          left: 3,
                                          bottom: 1,
                                          child: PlayerGrip(
                                            resize: true,
                                            onStart: (_) => floatingChannel
                                                .invokeMethod('resize'),
                                          ),
                                        ),
                                        Positioned(
                                          left: 50,
                                          right: 50,
                                          bottom: 7,
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              RoundTool(
                                                label: '上一首',
                                                icon: CupertinoIcons
                                                    .backward_end_fill,
                                                onTap: data['previous'] == true
                                                    ? () => floatingChannel
                                                          .invokeMethod(
                                                            'control',
                                                            'previous',
                                                          )
                                                    : null,
                                              ),
                                              RoundTool(
                                                label: data['playing'] == true
                                                    ? '暂停'
                                                    : '继续播放',
                                                icon: data['playing'] == true
                                                    ? CupertinoIcons.pause_fill
                                                    : CupertinoIcons.play_fill,
                                                fill: colors.ink,
                                                color: colors.paper,
                                                onTap: () => floatingChannel
                                                    .invokeMethod(
                                                      'control',
                                                      'toggle',
                                                    ),
                                              ),
                                              RoundTool(
                                                label: '下一首',
                                                icon: CupertinoIcons
                                                    .forward_end_fill,
                                                onTap: data['next'] == true
                                                    ? () => floatingChannel
                                                          .invokeMethod(
                                                            'control',
                                                            'next',
                                                          )
                                                    : null,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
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
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
