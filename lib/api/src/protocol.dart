import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart' as crypt;
import 'package:pointycastle/export.dart';

import 'wire.dart';

const _eapiKey = 'e82ckenh8dichen8';
const _linuxKey = 'rFgB&h#%2?^eDg:Q';
const _separator = '-36cd479b6b5-';
const _alphabet =
    'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
final _modulus = BigInt.parse(
  'e0b509f6259df8642dbc35662901477df22677ec152b5ff68ace615bb7b725152b3ab17a876aea8a5aa76d2e417629ec4ee341f56135fccf695280104e0312ecbda92557c93870114af6c9d05c4f7f0c3685b7a46bee255932575cce10b424d813cfe4875d3e82047b97ddef52741d546b8e289dc6935b3ece0462db0a22b8e7',
  radix: 16,
);
final _exchangeKey = hexBytes(
  'ab1d5a430f6bb04a3f01e81ddd72bd916d5ce591248ac128714806d7f8fb1b84',
);
const _exchangeSignature =
    'mUHCwVNWJbunMqAHf5MImuirT6plvs6VSFW62MGHstFQxhBGdEoIhLItH3djc4+FB/OKty3+lL2rGeoFBpVe5g==';

String hexText(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
Uint8List hexBytes(String value) {
  if (value.length.isOdd || !RegExp(r'^[0-9a-fA-F]*$').hasMatch(value)) {
    throw const FormatException('无效的十六进制数据');
  }
  return Uint8List.fromList([
    for (var index = 0; index < value.length; index += 2)
      int.parse(value.substring(index, index + 2), radix: 16),
  ]);
}

Uint8List _aes(
  List<int> input,
  List<int> key, {
  bool decrypt = false,
  List<int>? iv,
}) {
  final cipher = PaddedBlockCipherImpl(
    PKCS7Padding(),
    iv == null ? ECBBlockCipher(AESEngine()) : CBCBlockCipher(AESEngine()),
  );
  final secret = KeyParameter(Uint8List.fromList(key));
  cipher.init(
    !decrypt,
    PaddedBlockCipherParameters(
      iv == null ? secret : ParametersWithIV(secret, Uint8List.fromList(iv)),
      null,
    ),
  );
  return cipher.process(Uint8List.fromList(input));
}

String formBody(Map<String, dynamic> fields) => fields.entries
    .map(
      (entry) =>
          '${Uri.encodeQueryComponent(entry.key)}=${Uri.encodeQueryComponent(wireString(entry.value))}',
    )
    .join('&');

class MusicProtocol {
  MusicProtocol(this.random);
  final Random random;
  Uint8List bytes(int length) =>
      Uint8List.fromList(List.generate(length, (_) => random.nextInt(256)));

  Json weapi(dynamic data, {String? secret}) {
    final key =
        secret ??
        List.generate(
          16,
          (_) => _alphabet[random.nextInt(_alphabet.length)],
        ).join();
    final iv = ascii.encode('0102030405060708');
    final first = base64Encode(
      _aes(
        utf8.encode(wireJson(data)),
        ascii.encode('0CoJUm6Qyw8W8jud'),
        iv: iv,
      ),
    );
    final encrypted = _aes(ascii.encode(first), ascii.encode(key), iv: iv);
    final integer = BigInt.parse(
      hexText(ascii.encode(key).reversed.toList()),
      radix: 16,
    );
    return {
      'params': base64Encode(encrypted),
      'encSecKey': integer
          .modPow(BigInt.from(65537), _modulus)
          .toRadixString(16)
          .padLeft(256, '0'),
    };
  }

  Json eapi(String path, Json data) {
    final text = wireJson(data);
    final digest = wireMd5('nobody${path}use${text}md5forencrypt');
    return {
      'params': hexText(
        _aes(
          utf8.encode('$path$_separator$text$_separator$digest'),
          ascii.encode(_eapiKey),
        ),
      ).toUpperCase(),
    };
  }

  Json linuxapi(Json envelope) => {
    'eparams': hexText(
      _aes(utf8.encode(wireJson(envelope)), ascii.encode(_linuxKey)),
    ).toUpperCase(),
  };
  dynamic linuxRequest(String hex) => jsonDecode(
    utf8.decode(_aes(hexBytes(hex), ascii.encode(_linuxKey), decrypt: true)),
  );
  dynamic eapiRequest(String hex) {
    final text = utf8.decode(
      _aes(hexBytes(hex), ascii.encode(_eapiKey), decrypt: true),
    );
    final start = text.indexOf(_separator), end = text.lastIndexOf(_separator);
    if (start < 0 || end <= start) throw const FormatException('无效的请求包');
    return {
      'url': text.substring(0, start),
      'data': jsonDecode(text.substring(start + _separator.length, end)),
    };
  }

  dynamic decodeResponse(List<int> encrypted) {
    final decoded = _aes(encrypted, ascii.encode(_eapiKey), decrypt: true);
    final zipped = decoded.length > 1 && decoded[0] == 31 && decoded[1] == 139;
    return jsonDecode(utf8.decode(zipped ? gzip.decode(decoded) : decoded));
  }

  String signExchange(String timestamp, String nonce) => base64Encode(
    Hmac(
      sha256,
      utf8.encode(_exchangeSignature),
    ).convert(utf8.encode('$timestamp$nonce')).bytes,
  );
  Json openExchange(String input) => asFields(
    jsonDecode(
      utf8.decode(_aes(base64Decode(input), _exchangeKey, decrypt: true)),
    ),
  );

  Future<Json> xeapi(
    String path,
    Json data,
    Json keyState, {
    String sessionId = '',
    String sessionKey = '',
  }) async {
    final dynamicKey = sessionKey.isEmpty
        ? bytes(16)
        : Uint8List.fromList(utf8.encode(sessionKey));
    final content = formBody({...data}..remove('e_r'));
    final query = Uri.parse(path).query;
    final plain = utf8.encode(
      wireJson({
        if (content.isNotEmpty) 'content': content,
        'queryString': '${query.isEmpty ? '' : '$query&'}e_r=true',
      }),
    );
    final inner = _aes(plain, _exchangeKey);
    final mask = bytes(16), rotation = 0x0f;
    final mixed = [
      for (var index = 0; index < inner.length; index++)
        inner[index] ^ mask[index & rotation],
    ];
    final shift = (mask[0] & rotation) % mixed.length;
    final payload = _aes([
      ...mask,
      ...mixed.skip(shift),
      ...mixed.take(shift),
    ], dynamicKey);
    final exchange = crypt.X25519();
    final ephemeral = await exchange.newKeyPairFromSeed(bytes(32));
    final public = await ephemeral.extractPublicKey();
    final shared = await exchange.sharedSecretKey(
      keyPair: ephemeral,
      remotePublicKey: crypt.SimplePublicKey(
        base64Decode(keyState['publicKey'] as String),
        type: crypt.KeyPairType.x25519,
      ),
    );
    final prk = Hmac(
      sha256,
      Uint8List(32),
    ).convert(await shared.extractBytes()).bytes;
    final derived = Hmac(
      sha256,
      prk,
    ).convert([...public.bytes, 1]).bytes.sublist(0, 16);
    final iv = bytes(12);
    final sealed = await crypt.AesGcm.with128bits().encrypt(
      utf8.encode(
        '${base64Encode(dynamicKey)}|android|${keyState['sk'] ?? ''}',
      ),
      secretKey: crypt.SecretKey(derived),
      nonce: iv,
    );
    return {
      'C': base64UrlEncode(payload).replaceAll('=', ''),
      'S': base64Encode([
        ...public.bytes,
        ...iv,
        ...sealed.cipherText,
        ...sealed.mac.bytes,
      ]),
      'R': base64Encode(
        _aes(
          utf8.encode(
            '${keyState['version']}|${sessionKey.isEmpty ? '' : sessionId}',
          ),
          _exchangeKey,
        ),
      ),
    };
  }
}
