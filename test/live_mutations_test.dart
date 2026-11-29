import 'package:aonia/api/netease.dart';
import 'package:aonia/features/service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/live_mutations.dart';

class MutationFixture extends NeteaseMusic {
  final likes = {'12'}, tracks = <String>{}, writes = <String>[];
  bool otherOwner = false,
      foreignTrack = false,
      listReadDenied = false,
      cleanupDenied = false,
      signedIn = true;
  String? created;
  Json body(Json data) => {
    'status': 200,
    'body': {'code': 200, ...data},
  };
  Json get playlist => {
    'id': 22,
    'userId': otherOwner ? 4 : 3,
    'name': created,
    'privacy': 10,
    'trackIds': [
      for (final id in tracks) {'id': id},
    ],
  };
  @override
  Future<Json> call(
    NeteaseEndpoint endpoint, [
    Json parameters = const {},
  ]) async {
    switch (endpoint) {
      case NeteaseEndpoint.userDetail:
        return body({
          'profile': {'userId': signedIn ? 3 : 4},
        });
      case NeteaseEndpoint.playlistCreate:
        created = parameters['name'];
        expect(parameters['privacy'], '10');
        writes.add('create');
        return body({'playlist': playlist});
      case NeteaseEndpoint.playlistDetail:
        expect(parameters['id'], '22');
        return body({'playlist': playlist});
      case NeteaseEndpoint.playlistTracks:
        expect(parameters['pid'], '22');
        tracks.add(parameters['tracks']);
        if (foreignTrack) tracks.add('999');
        writes.add('add track');
        return body({});
      case NeteaseEndpoint.playlistTrackAll:
        return body({
          'songs': [
            for (final id in tracks) {'id': id, 'name': 'test'},
          ],
        });
      case NeteaseEndpoint.playlistDelete:
        expect(parameters['id'], '22');
        writes.add('delete');
        if (cleanupDenied) return body({'code': 403});
        created = null;
        return body({});
      case NeteaseEndpoint.userPlaylist:
        return body({
          'playlist': [if (created != null) playlist],
        });
      case NeteaseEndpoint.likelist:
        return listReadDenied
            ? body({'code': 403})
            : body({'ids': likes.toList()});
      case NeteaseEndpoint.like:
        expect(parameters['id'], '13');
        writes.add('like:${parameters['like']}');
        if (parameters['like'] == 'true') {
          likes.add('13');
        } else {
          likes.remove('13');
        }
        return body({});
      default:
        throw StateError('不允许的测试操作：$endpoint');
    }
  }

  Future<Json> verify() => verifyReversibleWrites(
    music: this,
    uid: '3',
    candidates: ['12', '13'],
    check: (_, request) async => FeatureReply(await request()),
    title: 'Aonia 联调 test',
    settle: Duration.zero,
  );
}

void main() {
  test('real-account rehearsal creates a private list, verifies the track and restores the original likes', () async {
    final music = MutationFixture();
    addTearDown(music.close);
    final outcome = await music.verify();
    expect(outcome['trackAddedAndReadBack'], true);
    expect(outcome['playlistRemoved'], true);
    expect(outcome['likeAddedAndReadBack'], true);
    expect(outcome['favoriteRestored'], true);
    expect(music.likes, {'12'});
    expect(music.created, isNull);
    expect(music.writes, [
      'create',
      'add track',
      'delete',
      'like:true',
      'like:false',
    ]);
  });
  test('refuses to modify a different user’s playlist or favorites with unknown initial state', () async {
    final music = MutationFixture()
      ..otherOwner = true
      ..listReadDenied = true;
    addTearDown(music.close);
    final outcome = await music.verify();
    expect(outcome['playlistRemoved'], false);
    expect(music.writes, ['create']);
  });
  test('does not delete a concurrently edited playlist; failed cleanup is reported', () async {
    for (final concurrent in [true, false]) {
      final music = MutationFixture()
        ..foreignTrack = concurrent
        ..cleanupDenied = !concurrent;
      addTearDown(music.close);
      final outcome = await music.verify();
      expect(outcome['playlistRemoved'], false);
      expect(music.writes.contains('delete'), !concurrent);
      expect(music.likes, {'12'});
    }
  });
  test('no verified identity means no mutations', () async {
    final music = MutationFixture()..signedIn = false;
    addTearDown(music.close);
    expect(await music.verify(), {'profileVerified': false});
    expect(music.writes, isEmpty);
  });
}
