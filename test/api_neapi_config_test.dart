import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:aonia/api/src/neapi.dart';
import 'package:aonia/api/src/protocol.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List exampleConfig({int offset = 32, int upvalue = 1, bool table = true}) {
  final file = BytesBuilder();
  const mask = [0x94b4f825, 0x977c6795, 0x327de32b, 0x16da5ba1];
  final textMask = hexBytes('aefda2d1832b518a7741c325fb2687f0');
  void u32(int value) => file.add(
    (ByteData(4)..setUint32(0, value, Endian.little)).buffer.asUint8List(),
  );
  void text(String value) {
    final bytes = utf8.encode(value);
    if (bytes.length < 254) {
      file.addByte(bytes.length + 1);
    } else {
      file.addByte(255);
      u32(bytes.length + 1);
    }
    file.add([
      for (var index = 0; index < bytes.length; index++)
        bytes[index] ^ textMask[index % 16],
    ]);
  }

  void instructions(List<int> words) {
    u32(words.length);
    for (final (index, word) in words.indexed) {
      u32(word ^ mask[index]);
    }
  }

  void integer(int value) {
    file.addByte(19);
    file.add(
      (ByteData(8)..setInt64(0, value, Endian.little)).buffer.asUint8List(),
    );
  }

  void debugInfo() {
    u32(1);
    u32(8);
    u32(1);
    text('sample');
    u32(0);
    u32(1);
    u32(1);
    text('local');
  }

  final header = Uint8List(40)
    ..setAll(0, ascii.encode('ECFG'))
    ..setAll(4, [1, 2, 127, 69, 76, 70]);
  file.add(header);
  file.add(Uint8List(12));
  instructions([1, 1 | (1 << 6) | (1 << 14)]);
  u32(7);
  integer(0);
  integer(offset);
  file.addByte(20);
  text(
    table ? base64Encode(List.generate(240, (index) => index)) : 'no key data',
  );
  file.addByte(4);
  text(table ? base64Encode(List.filled(48, 0)) : 'short');
  file.add([0, 1, 1, 3]);
  file.add(Uint8List(8));
  u32(0);
  u32(1);
  file.add(Uint8List(12));
  instructions([31 | (256 << 14), 5, 31 | (257 << 14), 5 | (upvalue << 23)]);
  u32(2);
  integer(251);
  integer(503);
  u32(2);
  file.add([1, 0, 1, 1]);
  u32(0);
  debugInfo();
  debugInfo();
  return file.takeBytes();
}

void main() {
  test('reads big-endian version and direction-specific keys from a synthetic ECFG container', () {
    final binary = exampleConfig();
    final config = NeapiKeys.fromContainer(binary);
    expect(config.version, 258);
    expect(config.offsets, {'encrypt': 0, 'decrypt': 32});
    expect(config.encrypt, List.generate(32, (index) => index));
    expect(config.decrypt, List.generate(32, (index) => index + 32));
    for (final malformed in [
      exampleConfig(offset: -1),
      exampleConfig(offset: 225),
      exampleConfig(upvalue: 2),
      exampleConfig(table: false),
      binary.sublist(0, 60),
      binary.sublist(0, binary.length - 1),
    ]) {
      expect(() => NeapiKeys.fromContainer(malformed), throwsFormatException);
    }
  });

  test('packet header lengths and authentication are checked before accepting records', () async {
    final config = NeapiKeys(17, Uint8List(32), Uint8List(32));
    final protocol = MusicProtocol(Random(4));
    final sealed = await config.seal('{"code":200}', protocol);
    expect(await config.open(sealed), {'code': 200});
    for (final index in [0, 6, 20, 37]) {
      final bytes = base64Decode(sealed);
      bytes[index] ^= 1;
      await expectLater(
        config.open(base64Encode(bytes)),
        throwsFormatException,
      );
    }
    await expectLater(
      config.open(await config.seal('not json', protocol)),
      throwsFormatException,
    );
  });
}
