import 'dart:convert';

import 'package:crypto/crypto.dart';

typedef Json = Map<String, dynamic>;

const upstreamVersion = '4.41.1';
const upstreamCommit = '23d9e9d7ee5dfeccfc3b15916ccd9da1f76d3ea4';

enum _Missing { value }

const missing = _Missing.value;
const resourcePrefixes = {
  '0': 'R_SO_4_',
  '1': 'R_MV_5_',
  '2': 'A_PL_0_',
  '3': 'R_AL_3_',
  '4': 'A_DJ_1_',
  '5': 'R_VI_62_',
  '6': 'A_EV_2_',
  '7': 'A_DR_14_',
};
final resourceNumbers = resourcePrefixes.map(
  (key, prefix) => MapEntry(key, prefix.split('_').reversed.elementAt(1)),
);
const clientConfiguration = <String, dynamic>{};

bool absent(dynamic value) => value == null || value == missing;
dynamic whenAbsent(dynamic value, dynamic Function() fallback) =>
    absent(value) ? fallback() : value;
dynamic whenFalsy(dynamic value, dynamic Function() fallback) =>
    truth(value) ? value : fallback();
dynamic whenTruthy(dynamic value, dynamic Function() next) =>
    truth(value) ? next() : value;
bool truth(dynamic value) =>
    !(absent(value) ||
        value == false ||
        value == '' ||
        value == 0 ||
        (value is num && value.isNaN));
dynamic optionBool(dynamic value) =>
    value == '' ? '' : value == true || value == 'true' || wireEqual(value, 1);
String wireType(dynamic value) => switch (value) {
  _Missing() => 'undefined',
  String() => 'string',
  bool() => 'boolean',
  num() => 'number',
  _ => 'object',
};

dynamic field(dynamic value, dynamic key) {
  if (value is Map) {
    final name = wireString(key);
    return value.containsKey(name) ? value[name] : missing;
  }
  if (value is List || value is String) {
    if (key == 'length') return value.length;
    final index = int.tryParse('$key');
    if (index != null && index >= 0 && index < value.length) {
      return value[index];
    }
  }
  return missing;
}

String wireString(dynamic value) {
  if (value == missing) return 'undefined';
  if (value is List) {
    return value
        .map((entry) => absent(entry) ? '' : wireString(entry))
        .join(',');
  }
  if (value is Map) return '[object Object]';
  if (value is double && value.isFinite && value == value.truncateToDouble()) {
    return value.toInt().toString();
  }
  return '$value';
}

num wireNumber(dynamic value) {
  if (value == null || value == false) return 0;
  if (value == true) return 1;
  if (value is num) return value;
  final text = wireString(value).trim();
  return text.isEmpty ? 0 : num.tryParse(text) ?? double.nan;
}

num wireInteger(dynamic value, [int radix = 10]) {
  final text = wireString(value).trimLeft();
  final hex =
      radix == 16 || (radix == 10 && RegExp(r'^[+-]?0[xX]').hasMatch(text));
  final match =
      (hex
              ? RegExp(r'^([+-]?)(?:0[xX])?([a-fA-F0-9]+)')
              : RegExp(r'^([+-]?)([0-9]+)'))
          .firstMatch(text);
  if (match == null) return double.nan;
  return (match[1] == '-' ? -1 : 1) *
      int.parse(match[2]!, radix: hex ? 16 : radix);
}

bool wireIsNan(dynamic value) => wireNumber(value).isNaN;
bool isWireInteger(dynamic value) =>
    value is num && value.isFinite && value == value.truncate();
bool wireEqual(dynamic left, dynamic right) {
  if (absent(left) || absent(right)) return absent(left) && absent(right);
  if (left == right) return true;
  if (left is String && right is String) return false;
  return wireNumber(left) == wireNumber(right);
}

dynamic wireAdd(dynamic left, dynamic right) =>
    left is String ||
        right is String ||
        left is Map ||
        right is Map ||
        left is List ||
        right is List
    ? wireString(left) + wireString(right)
    : wireNumber(left) + wireNumber(right);
Json asFields(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : {};
dynamic cleanValue(dynamic value) {
  if (value == missing || (value is num && !value.isFinite)) return null;
  if (value is Map) {
    return <String, dynamic>{
      for (final entry in value.entries)
        if (entry.value != missing)
          wireString(entry.key): cleanValue(entry.value),
    };
  }
  if (value is List) return value.map(cleanValue).toList();
  if (value is double && value == value.truncateToDouble()) {
    return value.toInt();
  }
  return value;
}

String wireJson(dynamic value) => jsonEncode(cleanValue(value));
dynamic decodeWireJson(dynamic value) => jsonDecode(wireString(value));
String wireMd5(dynamic value) =>
    md5.convert(utf8.encode(absent(value) ? '' : wireString(value))).toString();
List<String> wireSplit(dynamic value, Pattern separator) {
  if (value is! String) throw const FormatException('参数需要使用分隔字符串');
  return value.split(separator);
}

List<dynamic> wireMap(dynamic list, dynamic Function(dynamic) convert) =>
    (list as List).map(convert).toList();
List<dynamic> wireWhere(dynamic list, dynamic Function(dynamic) filter) =>
    (list as List).where((entry) => truth(filter(entry))).toList();
String wireJoin(dynamic list, String separator) => (list as List)
    .map((entry) => absent(entry) ? '' : wireString(entry))
    .join(separator);
String wireReplace(dynamic text, Pattern pattern, String replacement) =>
    (text as String).replaceAll(pattern, replacement);
String wireTrim(dynamic value) => (value as String).trim();
String wireUpper(dynamic value) => (value as String).toUpperCase();
num wireCharCode(dynamic value) =>
    (value as String).isEmpty ? double.nan : value.codeUnitAt(0);
String wireConcat(dynamic first, dynamic second) =>
    wireString(first) + wireString(second);
int wireIndex(dynamic list, dynamic value) => (list as List).indexOf(value);
bool wireContains(dynamic collection, dynamic value) =>
    collection.contains(value) as bool;
bool wireTest(RegExp pattern, dynamic value) =>
    pattern.hasMatch(wireString(value));
List<dynamic> wireValues(dynamic object) => (object as Map).values.toList();
int dateMillis(DateTime date) => date.millisecondsSinceEpoch;
int wireYear(DateTime date) => date.year;
int wireMonth(DateTime date) => date.month - 1;
String wireLocalDate(DateTime date) =>
    '${date.year}/${date.month}/${date.day} ${date.toString().substring(11, 19)}';
String encodeWholeUri(dynamic value) => Uri.encodeFull(wireString(value));

Map<String, String> parseCookies(dynamic input) {
  if (input is Map) {
    return input.map(
      (key, value) => MapEntry(wireString(key), wireString(value)),
    );
  }
  final result = <String, String>{};
  if (input is String) {
    for (final pair in input.split(';')) {
      final index = pair.indexOf('=');
      if (index > 0) {
        result[pair.substring(0, index).trim()] = pair
            .substring(index + 1)
            .trim();
      }
    }
  }
  return result;
}

Json requestOptions(Json query, [String crypto = '', dynamic token = false]) =>
    {
      'crypto': whenFalsy(query['crypto'], () => crypto),
      'cookie': parseCookies(query['cookie']),
      if (truth(query['e_r'])) 'e_r': optionBool(query['e_r']),
      'checkToken': token == 'v2' || token == 'v3'
          ? token
          : whenFalsy(query['checkToken'], () => token),
    };
