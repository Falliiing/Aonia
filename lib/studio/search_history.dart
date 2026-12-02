import 'dart:convert';
import 'dart:io';

import 'storage.dart';

class SearchHistory {
  SearchHistory([Directory? directory])
    : _store = directory == null
          ? null
          : AtomicStore(
              File.fromUri(directory.uri.resolve('search-history.json')),
            );

  final AtomicStore? _store;
  static const capacity = 16;
  Future<void> _pending = Future.value();
  Future<List<String>>? _items;

  Future<List<String>> read() async {
    await _pending;
    return _load();
  }

  Future<List<String>> _load() => _items ??= _readDisk();

  Future<List<String>> _readDisk() async {
    final file = _store?.file;
    if (file == null) return const [];
    try {
      final value = jsonDecode(await file.readAsString());
      return value is List
          ? List.unmodifiable(
              value
                  .whereType<String>()
                  .map((item) => item.trim())
                  .where((item) => item.isNotEmpty)
                  .toSet()
                  .take(capacity)
                  .toList(),
            )
          : const [];
    } on FileSystemException {
      return const [];
    } on FormatException {
      return const [];
    }
  }

  Future<void> add(String query) {
    final value = query.trim();
    if (value.isEmpty) return Future.value();
    return _edit(
      (items) => [
        value,
        ...items.where((item) => item != value).take(capacity - 1),
      ],
    );
  }

  Future<void> remove(Set<String> queries) {
    if (queries.isEmpty) return Future.value();
    final removed = Set.of(queries);
    return _edit((items) => items.where((item) => !removed.contains(item)));
  }

  Future<void> _edit(Iterable<String> Function(List<String>) edit) {
    final task = _pending.then((_) async {
      final next = List<String>.unmodifiable(edit(await _load()));
      await _store?.write(utf8.encode(jsonEncode(next)));
      _items = Future.value(next);
    });
    _pending = task.catchError((Object _) {});
    return task;
  }
}
