import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cryptography/cryptography.dart' as crypt;
import 'package:pointycastle/export.dart';

import 'protocol.dart';

const _maxConfig = 2 * 1024 * 1024;
final _modulus = BigInt.parse(
  'e4e79c1cb27a9fab7d2c740e99e923ec51c009169ec3a380c60404e01b060f0160cdc631d9fb7fe53b228a5ff11bee42b965d28c6c2036193f4ccdc7ed853d11',
  radix: 16,
);
final _stringMask = hexBytes('aefda2d1832b518a7741c325fb2687f0');
const _codeMask = [
  0x94b4f825,
  0x977c6795,
  0x327de32b,
  0x16da5ba1,
  0xcf55a2eb,
  0x080bb445,
  0x021af055,
  0xfc56b8bd,
];
Never _invalid() => throw const FormatException('无效的 NEAPI 配置或数据包');

class NeapiKeys {
  NeapiKeys(
    this.version,
    this.encrypt,
    this.decrypt, {
    this.offsets = const {},
  });
  final int version;
  final Uint8List encrypt, decrypt;
  final Map<String, int> offsets;

  static NeapiKeys decode(Uint8List signed) {
    if (signed.length < 69 || signed.length > _maxConfig) _invalid();
    final integer = BigInt.parse(hexText(signed.sublist(0, 64)), radix: 16);
    if (integer >= _modulus) _invalid();
    final block = hexBytes(
      integer
          .modPow(BigInt.from(65537), _modulus)
          .toRadixString(16)
          .padLeft(128, '0'),
    );
    final boundary = block.indexOf(0, 2);
    if (block[0] != 0 ||
        block[1] != 1 ||
        boundary < 10 ||
        boundary >= 63 ||
        block.sublist(2, boundary).any((octet) => octet != 255)) {
      _invalid();
    }
    final size = ByteData.sublistView(signed).getUint32(64, Endian.little);
    if (size == 0 || size > signed.length - 68) _invalid();
    final cipher = RC4Engine()
      ..init(false, KeyParameter(block.sublist(boundary + 1)));
    final packed = cipher.process(signed.sublist(68, 68 + size));
    return fromContainer(
      ZstdDecoder(maxWindowSize: 8 << 20)
          .decodeBytes(packed, maxOutputSize: _maxConfig, throwOnError: true),
    );
  }

  static NeapiKeys fromContainer(Uint8List plain) {
    if (plain.length < 41 ||
        plain.length > _maxConfig ||
        ascii.decode(plain.sublist(0, 4), allowInvalid: true) != 'ECFG' ||
        hexText(plain.sublist(6, 10)) != '7f454c46') {
      _invalid();
    }
    final reader = _Reader(plain, 40);
    final main = reader.prototype(0);
    if (main.children.isEmpty) _invalid();
    final registers = <int, dynamic>{};
    for (final opcode in main.code) {
      if ((opcode & 63) == 1) {
        registers[(opcode >> 6) & 255] = main.constantAt(
          (opcode >> 14) & 0x3ffff,
        );
      }
    }
    final nested = main.children.first;
    final offsets = <int, int>{};
    int? direction;
    for (final instruction in nested.code) {
      final op = instruction & 63;
      if (op == 31) {
        final operand = (instruction >> 14) & 511;
        final value = (operand & 256) != 0
            ? nested.constantAt(operand & 255)
            : null;
        if (value is int) direction = value;
      } else if (op == 5 && direction != null) {
        final index = (instruction >> 23) & 511;
        if (index >= nested.upvalues.length) _invalid();
        final (local, register) = nested.upvalues[index];
        final value = registers[register];
        if (local == 1 && value is int) {
          offsets[direction] = value;
          direction = null;
        }
      }
    }
    final blocks =
        main.constants
            .whereType<String>()
            .where(
              (value) => RegExp(r'^[A-Za-z0-9+/]{64,}={0,2}$').hasMatch(value),
            )
            .toList()
          ..sort((left, right) => right.length.compareTo(left.length));
    if (blocks.isEmpty) _invalid();
    final blob = base64Decode(blocks.first);
    Uint8List keyAt(int direction) {
      final start = offsets[direction];
      if (start == null || start < 0 || start + 32 > blob.length) _invalid();
      return blob.sublist(start, start + 32);
    }

    return NeapiKeys(
      ByteData.sublistView(plain).getUint16(4),
      keyAt(251),
      keyAt(503),
      offsets: {'encrypt': offsets[251]!, 'decrypt': offsets[503]!},
    );
  }

  Future<String> seal(String text, MusicProtocol protocol) async {
    final nonce = protocol.bytes(12), associated = protocol.bytes(16);
    final box = await crypt.Chacha20.poly1305Aead().encrypt(
      ZstdEncoder().encodeBytes(utf8.encode(text)),
      secretKey: crypt.SecretKey(encrypt),
      nonce: nonce,
      aad: associated,
    );
    final header = ByteData(41)
      ..setUint16(4, version)
      ..setUint16(6, 12, Endian.little)
      ..setUint8(20, 16)
      ..setUint32(37, box.cipherText.length + 16, Endian.little);
    final bytes = header.buffer.asUint8List()
      ..setRange(0, 4, ascii.encode('CSJM'))
      ..setRange(8, 20, nonce)
      ..setRange(21, 37, associated);
    return base64Encode([...bytes, ...box.cipherText, ...box.mac.bytes]);
  }

  Future<dynamic> open(String text) async {
    final bytes = base64Decode(text.trim());
    if (bytes.length < 57 ||
        ascii.decode(bytes.sublist(0, 4), allowInvalid: true) != 'CSJM') {
      _invalid();
    }
    final data = ByteData.sublistView(bytes);
    if (data.getUint16(6, Endian.little) != 12 ||
        bytes[20] != 16 ||
        data.getUint32(37, Endian.little) != bytes.length - 41) {
      _invalid();
    }
    final box = crypt.SecretBox.fromConcatenation(
      [...bytes.sublist(8, 20), ...bytes.sublist(41)],
      nonceLength: 12,
      macLength: 16,
    );
    final packed = await crypt.Chacha20.poly1305Aead().decrypt(
      box,
      secretKey: crypt.SecretKey(decrypt),
      aad: bytes.sublist(21, 37),
    );
    final plain = utf8.decode(
      ZstdDecoder(maxWindowSize: 16 << 20)
          .decodeBytes(packed, maxOutputSize: 32 << 20, throwOnError: true),
    );
    try {
      return jsonDecode(plain);
    } on FormatException {
      final boundary = plain.indexOf('}{');
      if (boundary < 0) rethrow;
      return jsonDecode(plain.substring(0, boundary + 1));
    }
  }
}

class _Prototype {
  _Prototype(this.code, this.constants, this.upvalues, this.children);
  final List<int> code;
  final List<Object?> constants;
  final List<(int, int)> upvalues;
  final List<_Prototype> children;
  Object? constantAt(int index) =>
      index < constants.length ? constants[index] : _invalid();
}

class _Reader {
  _Reader(this.bytes, this.offset) : data = ByteData.sublistView(bytes);
  final Uint8List bytes;
  final ByteData data;
  int offset;
  int take(int length) {
    if (length < 0 || length > bytes.length - offset) _invalid();
    final start = offset;
    offset += length;
    return start;
  }

  int u8() => bytes[take(1)];
  int u32() => data.getUint32(take(4), Endian.little);
  int count() {
    final count = u32();
    if (count > 65536 || count > bytes.length - offset) _invalid();
    return count;
  }

  String? text() {
    final tag = u8();
    if (tag == 0) return null;
    final length = (tag == 255 ? u32() : tag) - 1, start = take(length);
    return utf8.decode([
      for (var index = 0; index < length; index++)
        bytes[start + index] ^ _stringMask[index & 15],
    ], allowMalformed: true);
  }

  _Prototype prototype(int depth) {
    if (depth > 32) _invalid();
    text();
    take(11);
    final code = List.generate(
      count(),
      (index) => u32() ^ _codeMask[index & 7],
    );
    final constants = List<Object?>.generate(count(), (_) {
      switch (u8()) {
        case 0:
          return null;
        case 1:
          take(1);
          return null;
        case 3:
          take(8);
          return null;
        case 19:
          return data.getInt64(take(8), Endian.little);
        case 4:
        case 20:
          return text();
        default:
          return _invalid();
      }
    });
    final upvalues = List.generate(count(), (_) => (u8(), u8()));
    final children = List.generate(count(), (_) => prototype(depth + 1));
    take(count() * 4);
    final locals = count();
    for (var index = 0; index < locals; index++) {
      text();
      take(8);
    }
    final names = count();
    for (var index = 0; index < names; index++) {
      text();
    }
    return _Prototype(code, constants, upvalues, children);
  }
}
