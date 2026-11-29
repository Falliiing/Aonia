import 'dart:io';

void main(List<String> arguments) {
  final report = File(arguments.firstOrNull ?? 'coverage/lcov.info');
  final records = <String, Map<int, bool>>{};
  var source = '';
  for (final line in report.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      source = line.substring(3).replaceAll('\\', '/');
      final marker = source.lastIndexOf('/lib/');
      if (marker >= 0) source = source.substring(marker + 1);
    } else if (line.startsWith('DA:')) {
      final values = line.substring(3).split(',');
      final lines = records.putIfAbsent(source, () => {});
      final number = int.parse(values.first);
      lines[number] = (lines[number] ?? false) || int.parse(values[1]) > 0;
    }
  }
  final api = records.keys.where((path) => path.startsWith('lib/api/'));
  final library = records.keys.where(
    (path) =>
        path.startsWith('lib/library/') && !path.endsWith('/native_audio.dart'),
  );
  final studio = records.keys.where((path) => path.startsWith('lib/studio/'));
  final features = records.keys.where(
    (path) => path.startsWith('lib/features/'),
  );
  if (api.isEmpty || library.isEmpty || studio.isEmpty || features.isEmpty) {
    stderr.writeln('Missing API, library, features or studio coverage');
    exitCode = 1;
    return;
  }
  void show(String name, Iterable<String> paths) {
    final all = paths.expand((path) => records[path]!.values).toList();
    final hit = all.where((covered) => covered).length;
    stdout.writeln(
      '$name: $hit/${all.length} (${(100 * hit / all.length).toStringAsFixed(2)}%)',
    );
  }

  show('Dart API', api);
  show('Local library and player', library);
  show('Studio logic', studio);
  show('Feature catalog and workflows', features);
  show('Combined logic', [...api, ...library, ...studio, ...features]);
}
