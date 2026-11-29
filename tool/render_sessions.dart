import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

void main() {
  const rate = 22050;
  final destination = Directory('assets/audio')..createSync(recursive: true);
  final scores = [
    ('tidal', 72, [50, 57, 64, 69, 66, 62, 57, 64], [50, 47, 43, 45]),
    ('dunes', 86, [57, 64, 67, 71, 62, 69, 65, 64], [45, 48, 43, 41]),
    ('clouds', 64, [60, 67, 74, 71, 67, 64, 62, 67], [48, 52, 45, 43]),
  ];
  for (final (name, bpm, melody, bass) in scores) {
    final beat = 60 / bpm;
    final seconds = (beat * 32 + 2).ceil();
    final count = rate * seconds;
    final signal = Float64List(count);
    double frequency(int midi) => 440 * pow(2, (midi - 69) / 12).toDouble();
    void note(double onset, double length, int midi, double gain, bool pad) {
      final start = (onset * rate).round();
      final samples = min((length * rate).round(), count - start);
      final omega = 2 * pi * frequency(midi);
      for (var index = 0; index < samples; index++) {
        final time = index / rate;
        final env =
            min(1.0, time / (pad ? .34 : .012)) *
            exp(-time * (pad ? .34 : 1.8)) *
            min(1.0, (length - time) / .22);
        signal[start + index] +=
            gain *
            env *
            (sin(omega * time) +
                (pad ? .18 : .32) * sin(omega * 2 * time) +
                .11 * sin(omega * (pad ? 1.004 : 3.002) * time));
      }
    }

    for (var bar = 0; bar < 8; bar++) {
      final root = bass[bar % 4];
      note(bar * 4 * beat, 4.4 * beat, root, .115, true);
      note(bar * 4 * beat, 4.4 * beat, root + 7, .07, true);
      for (var pulse = 0; pulse < 4; pulse++) {
        final pitch =
            melody[(pulse + bar * 2) % melody.length] + (bar == 6 ? 12 : 0);
        final onset = (bar * 4 + pulse) * beat;
        note(onset, 2.2 * beat, pitch + 12, .16, false);
        note(onset + .75 * beat, 1.6 * beat, pitch + 12, .038, false);
      }
    }
    final data = ByteData(44 + count * 2)
      ..setUint32(0, 0x52494646)
      ..setUint32(4, 36 + count * 2, Endian.little)
      ..setUint32(8, 0x57415645)
      ..setUint32(12, 0x666d7420)
      ..setUint32(16, 16, Endian.little)
      ..setUint16(20, 1, Endian.little)
      ..setUint16(22, 1, Endian.little)
      ..setUint32(24, rate, Endian.little)
      ..setUint32(28, rate * 2, Endian.little)
      ..setUint16(32, 2, Endian.little)
      ..setUint16(34, 16, Endian.little)
      ..setUint32(36, 0x64617461)
      ..setUint32(40, count * 2, Endian.little);
    for (var index = 0; index < count; index++) {
      final fade = min(1.0, (count - index) / (rate * 1.5));
      data.setInt16(
        44 + index * 2,
        (signal[index].clamp(-.95, .95) * fade * 31000).round(),
        Endian.little,
      );
    }
    File.fromUri(destination.uri.resolve('$name.wav'))
        .writeAsBytesSync(data.buffer.asUint8List());
    stdout.writeln('$name: $seconds s');
  }
}
