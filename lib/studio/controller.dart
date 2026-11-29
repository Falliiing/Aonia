import 'dart:async';

import 'package:flutter/foundation.dart';

import '../library/local_player.dart';
import '../features/social.dart';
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
  final libraryRevision = ValueNotifier(0);
  Future<SocialUser?>? _viewer;
  Future<SocialUser?> get viewer =>
      _viewer ??= SocialApi(backend.runFeature).me();
  Future<AccountPlaylists>? _library;
  Future<AccountPlaylists> get library =>
      _library ??= SocialApi(backend.runFeature)
          .accountPlaylists(account: viewer);
  void refreshLibrary() {
    if (_closed) return;
    _library = null;
    _viewer = null;
    libraryRevision.value++;
  }

  void notifyUser(String message) {
    if (!_closed) _say(message);
  }

  String get quality => backend is QualityPlayback
      ? (backend as QualityPlayback).quality
      : 'standard';
  Future<void> changeQuality(String level) => _command(() async {
    final player = backend;
    if (player is! QualityPlayback) throw const StudioError('此播放器不支持切换音质');
    final output = player as QualityPlayback;
    if (output.quality == level) return;
    final track = current, position = timeline.value.position, resume = playing;
    if (track != null) {
      await output.playAtQuality(track, level);
      if (_closed) return;
      await backend.output.seek(position);
      if (!resume) await backend.output.pause();
      phase = resume ? PlaybackPhase.playing : PlaybackPhase.paused;
    }
    output.quality = level;
    _changed();
  });
  final volume = ValueNotifier(1.0);
  Future<void>? _volumeWrite;
  double _appliedVolume = 1;
  Future<void> setVolume(double value) {
    if (_closed || !value.isFinite) return Future.value();
    volume.value = value.clamp(0, 1);
    return _volumeWrite ??= _applyVolume().whenComplete(
      () => _volumeWrite = null,
    );
  }

  Future<void> _applyVolume() async {
    while (!_closed && volume.value != _appliedVolume) {
      final target = volume.value;
      try {
        await backend.output.setVolume(target);
        _appliedVolume = target;
      } catch (_) {
        if (!_closed) {
          volume.value = _appliedVolume;
          _say('音量调整失败');
        }
        return;
      }
    }
  }

  final timeline = ValueNotifier<Timeline>((
    position: Duration.zero,
    total: Duration.zero,
  ));
  final _events = <StreamSubscription<dynamic>>[];
  List<StudioTrack> queue = [];
  Set<String> cloudFavoriteIds = {};
  StudioTrack? current;
  PlaybackPhase phase = PlaybackPhase.stopped;
  bool ready = false, _closed = false, _switching = false;
  String? loadError;
  int noticeNumber = 0;
  String notice = '';
  Future<void> _commands = Future.value(), _writes = Future.value();
  bool get playing => phase == PlaybackPhase.playing;
  bool liked(StudioTrack track) => cloudFavoriteIds.contains(track.id);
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
    ready = true;
    _changed();
  }

  Future<void> toggleFavorite(StudioTrack track) {
    return _writes = _writes.then((_) async {
      if (_closed) return;
      try {
        final next = !liked(track);
        await backend.favorite(track, next);
        if (next) {
          cloudFavoriteIds.add(track.id);
        } else {
          cloudFavoriteIds.remove(track.id);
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
      Future.wait([_commands, _writes, ?_volumeWrite])
          .then((_) => backend.close()),
    );
    timeline.dispose();
    libraryRevision.dispose();
    volume.dispose();
    super.dispose();
  }
}
