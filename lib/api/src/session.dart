import 'dart:io' show Cookie, HttpException;

class MusicSession {
  MusicSession(this.now);
  final DateTime Function() now;
  final _values = <String, ({String value, DateTime? until})>{};
  int _generation = 0;
  int get generation => _generation;

  Map<String, String> get cookies {
    final time = now();
    _values.removeWhere(
      (_, item) => item.until != null && !item.until!.isAfter(time),
    );
    return _values.map((name, item) => MapEntry(name, item.value));
  }

  void restore(Map<String, String> values) {
    clear();
    for (final entry in values.entries) {
      _values[entry.key] = (value: entry.value, until: null);
    }
  }

  void clear() {
    _generation++;
    _values.clear();
  }

  void receive(List<String> values, int generation) {
    if (generation != _generation) return;
    for (final value in values) {
      try {
        final cookie = Cookie.fromSetCookieValue(value);
        final domain = cookie.domain
            ?.replaceFirst(RegExp(r'^\.'), '')
            .toLowerCase();
        if (domain != null &&
            domain != '163.com' &&
            domain != 'music.163.com' &&
            !domain.endsWith('.music.163.com')) {
          continue;
        }
        final until = cookie.maxAge == null
            ? cookie.expires
            : now().add(Duration(seconds: cookie.maxAge!));
        if (cookie.value.isEmpty || until != null && !until.isAfter(now())) {
          _values.remove(cookie.name);
        } else {
          _values[cookie.name] = (value: cookie.value, until: until);
        }
      } on FormatException {
        continue;
      } on ArgumentError {
        continue;
      } on HttpException {
        continue;
      }
    }
  }
}
