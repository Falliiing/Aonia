import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

class NavFollower extends ChangeNotifier {
  NavFollower(TickerProvider vsync, this.value) : _target = value {
    _ticker = vsync.createTicker(_tick);
  }

  static final _follow = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 300),
    bounce: 0,
  );
  static final _settle = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 380),
    bounce: .32,
  );
  late final Ticker _ticker;
  SpringSimulation? _simulation;
  Duration _elapsed = Duration.zero, _origin = Duration.zero;
  double value, _target, velocity = 0;

  void aim(double target, {required bool tracking}) {
    final spring = tracking ? _follow : _settle;
    if (value == target && velocity == 0) {
      jumpTo(target);
      return;
    }
    _target = target;
    _origin = _ticker.isActive ? _elapsed : Duration.zero;
    _simulation = SpringSimulation(spring, value, target, velocity);
    if (!_ticker.isActive) _ticker.start();
  }

  void _tick(Duration elapsed) {
    _elapsed = elapsed;
    final time = (elapsed - _origin).inMicroseconds / 1000000;
    final motion = _simulation!;
    if (motion.isDone(time)) {
      jumpTo(_target);
    } else {
      value = motion.x(time);
      velocity = motion.dx(time);
      notifyListeners();
    }
  }

  void jumpTo(double target) {
    final changed = value != target || velocity != 0;
    _ticker.stop();
    _simulation = null;
    _elapsed = Duration.zero;
    _target = value = target;
    velocity = 0;
    if (changed) notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
