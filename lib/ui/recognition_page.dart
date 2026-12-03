import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../api/netease.dart';
import '../features/service.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'feature_layout.dart';
import 'record_widgets.dart';

class RecognitionPage extends StatefulWidget {
  const RecognitionPage(this.studio, {super.key});
  final StudioController studio;
  @override
  State<RecognitionPage> createState() => _RecognitionPageState();
}

class _RecognitionPageState extends State<RecognitionPage> {
  static const channel = MethodChannel('aonia/recognition');
  static const captureSeconds = 15;
  int generation = 0;
  String? stage, message;
  List<StudioTrack> songs = [];

  void cancel() {
    generation++;
    if (stage == '正在聆听…') {
      unawaited(channel.invokeMethod<void>('cancel').catchError((Object _) {}));
    }
    stage = null;
  }

  @override
  void dispose() {
    cancel();
    super.dispose();
  }

  Future<void> start() async {
    final token = ++generation;
    setState(() {
      songs = [];
      stage = '正在聆听…';
      message = null;
    });
    try {
      final fingerprint = await channel
          .invokeMethod<String>('capture')
          .timeout(const Duration(minutes: 2));
      if (!mounted || token != generation) return;
      if (fingerprint == null ||
          !RegExp(r'^[A-Za-z0-9+/]{4,16384}={0,2}$').hasMatch(fingerprint)) {
        throw const FeatureFailure('未能生成指纹，请重试');
      }
      setState(() => stage = '正在匹配歌曲…');
      final reply = FeatureReply(
        await widget.studio.backend
            .runFeature(NeteaseEndpoint.audioMatch, {
              'duration': captureSeconds,
              'audioFP': fingerprint,
            })
            .timeout(const Duration(seconds: 18)),
      );
      reply.requireSuccess();
      final data = reply.data, rows = data is Map ? data['result'] : null;
      final found = [
        if (rows is List)
          for (final row in rows.whereType<Map>())
            ?StudioTrack.fromCloud(row['song']),
      ];
      if (mounted && token == generation) {
        setState(() {
          songs = found;
          message = found.isEmpty ? '未找到匹配，试试副歌部分' : null;
        });
      }
    } catch (error) {
      if (mounted && token == generation) {
        if (stage == '正在聆听…') {
          unawaited(
            channel.invokeMethod<void>('cancel').catchError((Object _) {}),
          );
        }
        setState(
          () => message = error is PlatformException
              ? error.message ?? '未能捕获设备播放'
              : error is FeatureFailure
              ? error.message
              : '识别未完成，请重试',
        );
      }
    } finally {
      if (mounted && token == generation) setState(() => stage = null);
    }
  }

  @override
  Widget build(BuildContext context) => FeatureFrame(
    name: '听歌识曲',
    child: ListView(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 32),
      children: [
        Center(
          child: AnimatedScale(
            scale: stage == '正在聆听…' ? 1.09 : 1,
            duration: motionTime(context, 270),
            curve: cleanEase,
            child: RoundTool(
              key: const ValueKey('recognize-start'),
              label: stage == null ? '开始识别' : '取消识别',
              size: 80,
              iconSize: 34,
              fill: palette(context).accentWash,
              color: palette(context).accent,
              icon: stage == null
                  ? CupertinoIcons.waveform
                  : CupertinoIcons.stop_fill,
              onTap: stage == null ? start : () => setState(cancel),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text(
            stage ?? message ?? '识别设备正在播放的音乐',
            textAlign: TextAlign.center,
            style: type(16),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            '采集 $captureSeconds 秒设备音频，仅发送指纹',
            style: type(13, color: palette(context).muted),
          ),
        ),
        const SizedBox(height: 20),
        for (final (index, track) in songs.indexed)
          TrackRow(
            track: track,
            order: index,
            studio: widget.studio,
            playlist: songs,
            onlineArt: true,
          ),
      ],
    ),
  );
}
