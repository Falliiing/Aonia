class LyricLine {
  const LyricLine(this.time, this.text);
  final Duration? time;
  final String text;
}

List<LyricLine> parseLyrics(String source) {
  final timestamp = RegExp(r'\[(\d{1,3}):([0-5]\d)(?:[.:](\d{1,3}))?\]');
  final yrc = RegExp(r'^\[(\d+),\d+\]');
  final wordStamp = RegExp(r'\(\d+,\d+,\d+\)');
  final offset =
      int.tryParse(
        RegExp(
              r'\[offset:\s*([+-]?\d+)\s*\]',
              caseSensitive: false,
            ).firstMatch(source)?[1] ??
            '',
      ) ??
      0;
  final metadata = RegExp(
    r'\[(?:ar|al|ti|au|by|offset|re|ve|length):[^\]]*\]',
    caseSensitive: false,
  );
  final timed = <LyricLine>[], plain = <LyricLine>[];
  for (final row in source.split('\n')) {
    final wordLine = yrc.firstMatch(row.trimLeft());
    if (wordLine != null) {
      final text = row
          .trimLeft()
          .substring(wordLine.end)
          .replaceAll(wordStamp, '')
          .trim();
      final time = int.tryParse(wordLine[1]!);
      if (text.isNotEmpty && time != null) {
        timed.add(LyricLine(Duration(milliseconds: time), text));
      }
      continue;
    }
    if (row.trimLeft().startsWith('{"t":')) continue;
    final text = row.replaceAll(timestamp, '').replaceAll(metadata, '').trim();
    if (text.isEmpty) continue;
    final stamps = timestamp.allMatches(row);
    if (stamps.isEmpty) plain.add(LyricLine(null, text));
    for (final stamp in stamps) {
      final millis =
          (int.parse(stamp[1]!) * 60 + int.parse(stamp[2]!)) * 1000 +
          int.parse((stamp[3] ?? '').padRight(3, '0')) -
          offset;
      timed.add(
        LyricLine(Duration(milliseconds: millis < 0 ? 0 : millis), text),
      );
    }
  }
  if (timed.isEmpty) return plain;
  timed.sort((left, right) => left.time!.compareTo(right.time!));
  return timed;
}

int activeLyric(List<LyricLine> lines, Duration position) {
  if (lines.isEmpty || lines.first.time == null) return -1;
  int low = 0, high = lines.length;
  while (low < high) {
    final mid = (low + high) ~/ 2;
    if (lines[mid].time! <= position) {
      low = mid + 1;
    } else {
      high = mid;
    }
  }
  return low - 1;
}
