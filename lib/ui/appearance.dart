import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:path_provider/path_provider.dart';

enum StudioTint {
  rose('玫瑰', Color(0xffbf2951), Color(0xffff819e)),
  ocean('海蓝', Color(0xff00649b), Color(0xff80caff)),
  fern('松绿', Color(0xff176e52), Color(0xff79d9b4)),
  iris('鸢尾', Color(0xff6c42ac), Color(0xffc8a6ff)),
  persimmon('柿橙', Color(0xffa33f16), Color(0xffffaa80)),
  lagoon('青瓷', Color(0xff00686d), Color(0xff78d9d8)),
  amber('琥珀', Color(0xff805b00), Color(0xffeac978)),
  graphite('石墨', Color(0xff43516a), Color(0xffc4cddf));

  const StudioTint(this.label, this.light, this.dark);
  final String label;
  final Color light, dark;
}

enum GlassFinish {
  airy('通透', -.13),
  balanced('均衡', 0),
  rich('浓郁', .15);

  const GlassFinish(this.label, this.densityOffset);
  final String label;
  final double densityOffset;
}

class Appearance extends ChangeNotifier {
  Brightness? brightness;
  StudioTint tint = StudioTint.rose;
  GlassFinish finish = GlassFinish.balanced;
  int _revision = 0;
  bool _closed = false;
  Future<void> _writes = Future.value();
  Future<File> _file() async => File.fromUri(
    (await getApplicationSupportDirectory()).uri.resolve('appearance.json'),
  );
  Future<void> restore() async {
    try {
      final data = jsonDecode(await (await _file()).readAsString());
      if (_revision != 0 || _closed || data is! Map) return;
      brightness = Brightness.values
          .where((value) => value.name == data['brightness'])
          .firstOrNull;
      tint =
          StudioTint.values
              .where((value) => value.name == data['tint'])
              .firstOrNull ??
          StudioTint.rose;
      finish =
          GlassFinish.values
              .where((value) => value.name == data['finish'])
              .firstOrNull ??
          GlassFinish.balanced;
      notifyListeners();
    } catch (_) {
      return;
    }
  }

  void change(Brightness? mode, StudioTint color, {GlassFinish? material}) {
    _revision++;
    brightness = mode;
    tint = color;
    finish = material ?? finish;
    notifyListeners();
    final json = jsonEncode({
      'brightness': mode?.name,
      'tint': color.name,
      'finish': finish.name,
    });
    _writes = _writes
        .then((_) async {
          final file = await _file();
          await file.parent.create(recursive: true);
          final stage = File('${file.path}.tmp');
          await stage.writeAsString(json, flush: true);
          await stage.rename(file.path);
        })
        .catchError((Object _) {});
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}

class AppearanceScope extends InheritedNotifier<Appearance> {
  const AppearanceScope({
    super.key,
    required Appearance appearance,
    required super.child,
  }) : super(notifier: appearance);
  static Appearance? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppearanceScope>()?.notifier;
}
