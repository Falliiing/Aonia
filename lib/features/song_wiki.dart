import '../api/netease.dart';
import 'service.dart';

class WikiSection {
  const WikiSection(this.name, this.values);
  final String name;
  final List<String> values;
}

Iterable<Map> _maps(dynamic source, {int limit = 40}) =>
    source is List ? source.take(limit).whereType<Map>() : const [];

String _text(dynamic source) => source is String ? source.trim() : '';

String _title(dynamic element) => element is Map && element['mainTitle'] is Map
    ? _text(element['mainTitle']['title'])
    : '';

List<WikiSection> parseSongWiki(dynamic data) {
  final groups = <String, Set<String>>{};
  for (final block in _maps(data is Map ? data['blocks'] : null)) {
    if (block['code'] != 'SONG_PLAY_ABOUT_SONG_BASIC' &&
        block['showType'] != 'SONG_PLAY_ABOUT_TAB_SONG_BASIC') {
      continue;
    }
    for (final creative in _maps(block['creatives'])) {
      final element = creative['uiElement'];
      final name = _title(element);
      if (name.isEmpty || element is! Map) continue;
      final values = groups.putIfAbsent(name, () => <String>{});
      values.addAll(
        _maps(element['textLinks'])
            .map((link) => _text(link['text']))
            .where((text) => text.isNotEmpty),
      );
      for (final resource in _maps(creative['resources'])) {
        if (resource['valid'] == false) continue;
        final ui = resource['uiElement'];
        final title = _title(ui);
        if (title.isEmpty || ui is! Map) continue;
        final detail = _maps(ui['subTitles'])
            .map((sub) => _text(sub['title']))
            .join();
        values.add(detail.isEmpty ? title : '$title · $detail');
      }
    }
  }
  return [
    for (final entry in groups.entries)
      if (entry.value.isNotEmpty)
        WikiSection(entry.key, entry.value.toList(growable: false)),
  ];
}

Future<List<WikiSection>> readSongWiki(FeatureCall call, String song) async {
  final reply = FeatureReply(
    await call(NeteaseEndpoint.songWikiSummary, {'id': song}),
  );
  reply.requireSuccess();
  return parseSongWiki(reply.data);
}
