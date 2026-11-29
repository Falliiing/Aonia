import 'dart:convert';
import 'dart:io';

import 'package:aonia/api/netease.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final snapshot = jsonDecode(
    File('test/fixtures/modules_4_41_1.json').readAsStringSync(),
  ) as Json;
  final modules = {
    for (final endpoint in NeteaseEndpoint.values) endpoint.module: endpoint,
  };
  final captured = snapshot['fixtures'] as List;
  final clock = DateTime.fromMillisecondsSinceEpoch(
    snapshot['clock'],
    isUtc: true,
  );

  test('the fixture and local catalog refer to the same pinned release', () {
    expect(snapshot['version'], upstreamVersion);
    expect(snapshot['commit'], upstreamCommit);
    expect(modules, hasLength(459));
    final client = NeteaseMusic();
    addTearDown(client.close);
    expect(client.supportedEndpoints, NeteaseEndpoint.values.toSet());
    expect(captured, hasLength(1281));
    expect(captured.map((entry) => entry['name']).toSet(), hasLength(428));
    expect(
      NeteaseEndpoint.values.map((entry) => entry.path).toSet(),
      hasLength(459),
    );
  });

  for (final module
      in captured.map((entry) => entry['name'] as String).toSet()) {
    test(
      '$module matches the upstream request and response contract',
      () async {
        for (final fixture in captured.where(
          (entry) => entry['name'] == module,
        )) {
          final calls = <Json>[];
          final client = NeteaseMusic(
            offline: false,
            clock: () => clock,
            sender: (path, data, options) async {
              calls.add({'path': path, 'data': data, 'options': options});
              return jsonDecode(jsonEncode(snapshot['reply'])) as Json;
            },
          );
          try {
            final variant = fixture['variant'];
            final reply = await client.operations[modules[module]!](
              snapshot['parameters'][variant],
            );
            final expectedCalls = fixture['calls'] as List;
            for (final expected in expectedCalls) {
              expected['options']['cookie'] ??= <String, dynamic>{};
            }
            expect(calls, expectedCalls, reason: '$module: $variant requests');
            expect(
              reply,
              fixture['result'],
              reason: '$module: $variant response',
            );
          } finally {
            client.close();
          }
        }
      },
    );
  }
}
