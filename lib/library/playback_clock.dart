import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

class PlaybackClock implements PositionUpdater {
  PlaybackClock(
    this.getPosition, {
    this.interval = const Duration(milliseconds: 150),
  });

  @override
  final Future<Duration?> Function() getPosition;
  final Duration interval;
  final _positions = StreamController<Duration>.broadcast();
  Timer? _timer;
  int _generation = 0;
  bool _pending = false, _closed = false;

  @override
  Stream<Duration> get positionStream => _positions.stream;

  @override
  Future<void> update() async {
    if (_closed) return;
    final generation = ++_generation;
    _pending = true;
    try {
      final position = await getPosition();
      if (!_closed && generation == _generation && position != null) {
        _positions.add(position);
      }
    } on Exception {
      return;
    } finally {
      if (generation == _generation) _pending = false;
    }
  }

  @override
  void start() {
    if (_closed || _timer != null) return;
    unawaited(update());
    _timer = Timer.periodic(interval, (_) {
      if (!_pending) unawaited(update());
    });
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;
    ++_generation;
    _pending = false;
  }

  @override
  Future<void> stopAndUpdate() {
    stop();
    return update();
  }

  @override
  Future<void> dispose() {
    _closed = true;
    stop();
    return _positions.close();
  }
}
