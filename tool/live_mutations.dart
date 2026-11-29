import 'package:aonia/api/netease.dart';
import 'package:aonia/features/service.dart';

typedef LiveCheck = Future<FeatureReply> Function(
  String name,
  Future<Json> Function() request,
);

Future<Map<String, dynamic>> verifyReversibleWrites({
  required NeteaseMusic music,
  required String uid,
  required List<String> candidates,
  required LiveCheck check,
  required String title,
  Duration settle = const Duration(milliseconds: 700),
}) async {
  final outcome = <String, dynamic>{};
  final sdk = music.operations;
  final songIds = candidates
      .where((value) => RegExp(r'^[1-9]\d*$').hasMatch(value))
      .toSet();
  final home = await check('user/detail', () => sdk.userDetail({'uid': uid}));
  final profile = home.body is Map ? home.body['profile'] : null;
  outcome['profileVerified'] =
      home.ok && profile is Map && '${profile['userId']}' == uid;
  if (outcome['profileVerified'] != true || songIds.isEmpty) return outcome;

  bool owned(dynamic playlist) =>
      playlist is Map &&
      playlist['name'] == title &&
      '${playlist['userId'] ?? playlist['creatorId'] ?? (playlist['creator'] is Map ? playlist['creator']['userId'] : null)}' ==
          uid;
  Future<bool> readUntil(Future<bool> Function() inspect) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      if (attempt != 0) await Future<void>.delayed(settle);
      if (await inspect()) return true;
    }
    return false;
  }

  final created = await check(
    'playlist/create',
    () =>
        sdk.playlistCreate({'name': title, 'privacy': '10', 'type': 'NORMAL'}),
  );
  final item = created.body is Map ? created.body['playlist'] : null;
  final playlistId = item is Map ? '${item['id']}' : '';
  if (created.ok && RegExp(r'^[1-9]\d*$').hasMatch(playlistId)) {
    final songId = songIds.first;
    outcome['testPlaylist'] = title;
    Future<Map?> detail() async {
      final current = await check(
        'playlist/detail',
        () => sdk.playlistDetail({'id': playlistId}),
      );
      final info = current.body is Map ? current.body['playlist'] : null;
      return current.ok && owned(info) && playlistId == '${info['id']}'
          ? info as Map
          : null;
    }

    try {
      final inspected = await detail();
      final existing = inspected?['trackIds'];
      final privateEmpty =
          inspected != null &&
          '${inspected['privacy']}' == '10' &&
          existing is List &&
          existing.isEmpty;
      outcome['privateEmptyPlaylistVerified'] = privateEmpty;
      if (privateEmpty) {
        final add = await check(
          'playlist/tracks:add',
          () => sdk.playlistTracks({
            'op': 'add',
            'pid': playlistId,
            'tracks': songId,
          }),
        );
        outcome['trackAddedAndReadBack'] =
            add.ok &&
            await readUntil(() async {
              final result = await check(
                'playlist/track/all:verify',
                () => music.playlistTracks(playlistId, limit: 5),
              );
              return result.ok &&
                  result
                      .tracks(NeteaseEndpoint.playlistTrackAll)
                      .any((song) => song.remoteId == songId);
            });
      }
    } finally {
      final current = await detail();
      final entries = current?['trackIds'];
      final safeToRemove =
          current != null &&
          '${current['privacy']}' == '10' &&
          entries is List &&
          entries.every((track) => track is Map && '${track['id']}' == songId);
      if (safeToRemove) {
        final deleted = await check(
          'playlist/delete:cleanup',
          () => sdk.playlistDelete({'id': playlistId}),
        );
        outcome['playlistRemoved'] =
            deleted.ok &&
            await readUntil(() async {
              final result = await check(
                'user/playlist:cleanup',
                () => sdk.userPlaylist({'uid': uid, 'limit': 100}),
              );
              final remaining = result.body is Map
                  ? result.body['playlist']
                  : null;
              return result.ok &&
                  remaining is List &&
                  remaining.every(
                    (record) =>
                        record is Map && '${record['id']}' != playlistId,
                  );
            });
      } else {
        outcome['playlistRemoved'] = false;
      }
    }
  }

  Future<Set<String>?> likes(String label) async {
    final response = await check(label, () => sdk.likelist({'uid': uid}));
    final ids = response.body is Map ? response.body['ids'] : null;
    if (!response.ok ||
        ids is! List ||
        !ids.every((item) => RegExp(r'^\d+$').hasMatch('$item'))) {
      return null;
    }
    return ids.map((value) => '$value').toSet();
  }

  final initial = await likes('likelist:before');
  final target = initial == null
      ? null
      : songIds.where((id) => !initial.contains(id)).firstOrNull;
  if (target == null) {
    outcome['favoriteTest'] = 'skipped_no_known_unliked_candidate';
    return outcome;
  }
  final changed = await check(
    'like:add',
    () => sdk.like({'id': target, 'like': 'true'}),
  );
  if (changed.ok) {
    try {
      outcome['likeAddedAndReadBack'] = await readUntil(
        () async => (await likes('likelist:verify'))?.contains(target) == true,
      );
    } finally {
      final restored = await check(
        'like:cleanup',
        () => sdk.like({'id': target, 'like': 'false'}),
      );
      outcome['favoriteRestored'] =
          restored.ok &&
          await readUntil(
            () async =>
                (await likes('likelist:cleanup'))?.contains(target) == false,
          );
    }
  } else {
    outcome['likeAddedAndReadBack'] = false;
  }
  return outcome;
}
