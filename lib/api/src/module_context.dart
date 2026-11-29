import 'dart:math';
import 'dart:typed_data';

import '../netease_endpoint.dart';
import 'wire.dart';

typedef ModuleHandler = Future<Json> Function(
  ModuleContext context,
  Json parameters,
);
typedef RequestSender = Future<Json> Function(
  String path,
  dynamic data,
  Json options,
);
typedef ResourceSender = Future<ResourceReply> Function(
  String method,
  Uri uri, {
  Map<String, String> headers,
  List<int>? bytes,
});
typedef VerificationProvider = Future<String?> Function(String version);

class ResourceReply {
  const ResourceReply(this.status, this.bytes, [this.headers = const {}]);
  final int status;
  final Uint8List bytes;
  final Map<String, String> headers;
}

class ModuleContext {
  ModuleContext({
    required this.sender,
    required this.resource,
    required this.now,
    required this.random,
    this.verification,
  });
  final RequestSender sender;
  final ResourceSender resource;
  final DateTime Function() now;
  final Random random;
  final VerificationProvider? verification;
  late final Future<Json> Function(NeteaseEndpoint, Json) invoke;
  int millis() => now().millisecondsSinceEpoch;
  String randomText(int length, String alphabet) => List.generate(
    length,
    (_) => alphabet[random.nextInt(alphabet.length)],
  ).join();
  String sessionId() => randomText(12, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789');
  Future<Json> request(String path, dynamic data, Json options) =>
      sender(path, cleanValue(data), asFields(cleanValue(options)));
}

Json answer(
  dynamic body, {
  int status = 200,
  List<dynamic> cookies = const [],
}) => {'status': status, 'body': body, 'cookie': cookies};
Json failure(int status, String message) =>
    answer({'code': status, 'message': message}, status: status);
