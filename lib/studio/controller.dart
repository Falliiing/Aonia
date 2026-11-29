import 'dart:async';

import 'package:flutter/foundation.dart';

import '../library/local_player.dart';
import 'backend.dart';
import 'track.dart';

typedef Timeline = ({Duration position, Duration total});

class StudioController extends ChangeNotifier {
  StudioController(this.backend) {
    _events.addAll([
      backend.output.phase.listen(_onPhase, onError: _streamError),
      backend.output.position.listen((value) {
        if (!_closed) {
          timeline.value = (position: value, total: timeline.value.total);
        }
      }, onError: _streamError),
      backend.output.duration.listen((value) {
        if (!_closed && value > Duration.zero) {
          timeline.value = (position: timeline.value.position, total: value);
        }
      }, onError: _streamError),
    ]);
  }
  final StudioBackend backend;
  final timeline = ValueNotifier<Timeline>((
    position: Duration.zero,
    total: Duration.zero,
  ));
  final _events = <StreamSubscription<dynamic>>[];
  List<StudioTrack> tracks = [], favorites = [], queue = [];
  Set<String> cloudFavoriteIds = {};
  StudioTrack? current;
  PlaybackPhase phase = PlaybackPhase.stopped;
  bool importing = false, ready = false, _closed = false, _switching = false;
  String? loadError;
  int noticeNumber = 0;
  String notice = '';
  Future<void> _commands = Future.value(), _writes = Future.value();
  Future<void>? _importTask;
  bool get playing => phase == PlaybackPhase.playing;
  bool liked(StudioTrack track, {bool online = false}) =>
      online && track.origin == TrackOrigin.cloud
      ? cloudFavoriteIds.contains(track.id)
      : favorites.any((item) => item.id == track.id);
  List<StudioTrack> localResults(String query) =>
      [...tracks, ...sessions].where((track) => track.matches(query)).toList();
  void _changed() {
    if (!_closed) notifyListeners();
  }

  void _say(String text) {
    notice = text;
    noticeNumber++;
    _changed();
  }

  void _streamError(Object error) {
    if (!_closed) {
      phase = PlaybackPhase.stopped;
      _say('播放中断，请重试');
    }
  }

  void _onPhase(PlaybackPhase value) {
    if (_closed || value == phase) return;
    phase = value;
    _changed();
    if (value == PlaybackPhase.completed && !_switching) {
      final index = queue.indexWhere((track) => track.id == current?.id);
      if (index >= 0 && index + 1 < queue.length) {
        unawaited(play(queue[index + 1], queue));
      }
    }
  }

  Future<void> initialize() async {
    if (_closed) return;
    loadError = null;
    try {
      await _readCollection();
      ready = true;
    } catch (_) {
      ready = false;
      loadError = '曲库读取失败';
    }
    _changed();
  }

  Future<void> _readCollection() async {
    final snapshot = await backend.collection();
    if (_closed) return;
    tracks = List.unmodifiable(snapshot.tracks);
    favorites = List.unmodifiable(snapshot.favorites);
  }

  Future<void> importAudio() {
    if (_closed) return Future.value();
    return _importTask ??= _import().whenComplete(() => _importTask = null);
  }

  Future<void> _import() async {
    importing = true;
    _changed();
    try {
      final count = await backend.importAudio();
      if (count > 0 && !_closed) {
        await _readCollection();
        _say('已导入 $count 首');
      }
    } catch (_) {
      _say('部分文件未能导入');
    } finally {
      importing = false;
      _changed();
    }
  }

  Future<void> toggleFavorite(StudioTrack track, {bool online = false}) {
    return _writes = _writes.then((_) async {
      if (_closed) return;
      try {
        final remote = online && track.origin == TrackOrigin.cloud;
        final next = !liked(track, online: remote);
        await backend.favorite(track, next, online: remote);
        if (remote) {
          if (next) {
            cloudFavoriteIds.add(track.id);
          } else {
            cloudFavoriteIds.remove(track.id);
          }
        } else {
          await _readCollection();
        }
        _changed();
      } on StudioError catch (error) {
        _say(error.message);
      } catch (_) {
        _say('未能保存收藏');
      }
    });
  }

  void setCloudFavorites(List<StudioTrack> songs) {
    cloudFavoriteIds = songs.map((song) => song.id).toSet();
    _changed();
  }

  Future<void> _command(Future<void> Function() action) {
    return _commands = _commands.then((_) async {
      if (_closed) return;
      try {
        await action();
      } on StudioError catch (error) {
        _say(error.message);
      } catch (_) {
        _say('无法播放，请检查音频文件或连接');
      }
    });
  }

  Future<void> _select(StudioTrack track, List<StudioTrack> context) async {
    _switching = true;
    final previous = timeline.value;
    timeline.value = (position: Duration.zero, total: track.duration);
    try {
      await backend.play(track);
      if (_closed) return;
      current = track;
      queue = List.unmodifiable(
        context.any((item) => item.id == track.id) ? context : [track],
      );
      phase = PlaybackPhase.playing;
      _changed();
    } catch (_) {
      if (!_closed) timeline.value = previous;
      rethrow;
    } finally {
      _switching = false;
    }
  }

  Future<void> play(StudioTrack track, List<StudioTrack> context) =>
      _command(() => _select(track, context));
  Future<void> toggle(StudioTrack track, List<StudioTrack> context) =>
      _command(() async {
        if (current?.id != track.id ||
            phase == PlaybackPhase.completed ||
            phase == PlaybackPhase.stopped) {
          await _select(track, context);
        } else if (playing) {
          await backend.output.pause();
          _onPhase(PlaybackPhase.paused);
        } else {
          await backend.output.resume();
          _onPhase(PlaybackPhase.playing);
        }
      });
  Future<void> skip(int direction) => _command(() async {
    if (queue.isEmpty) return;
    final index = queue.indexWhere((item) => item.id == current?.id);
    await _select(queue[(index + direction) % queue.length], queue);
  });
  Future<void> seek(Duration target) => _command(() async {
    final total = timeline.value.total;
    if (current == null || total <= Duration.zero) return;
    final value = Duration(
      milliseconds: target.inMilliseconds.clamp(0, total.inMilliseconds),
    );
    await backend.output.seek(value);
    if (!_closed) timeline.value = (position: value, total: total);
  });
  @override
  void dispose() {
    _closed = true;
    for (final subscription in _events) {
      unawaited(subscription.cancel());
    }
    unawaited(
      Future.wait([_commands, _writes, ?_importTask])
          .then((_) => backend.close()),
    );
    timeline.dispose();
    super.dispose();
  }
}
