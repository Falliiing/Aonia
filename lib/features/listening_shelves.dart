part of 'social.dart';

class PodcastStation {
  const PodcastStation(this.id, this.name, this.host, this.cover);
  final String id, name, host;
  final String? cover;
  static PodcastStation? parse(dynamic row) {
    final raw = _map(row), id = socialId(raw['id']), name = _text(raw['name']);
    return id == null || name.isEmpty
        ? null
        : PodcastStation(
            id,
            name,
            _text(_map(raw['dj'])['nickname']),
            cloudImage([raw['picUrl']], [raw['picId_str'], raw['picId']]),
          );
  }
}

extension ListeningShelves on SocialApi {
  Future<List<StudioTrack>> privateFm() async {
    final body = await _body(NeteaseEndpoint.personalFm, {});
    return _list(body['data'])
        .map(StudioTrack.fromCloud)
        .whereType<StudioTrack>()
        .toList();
  }

  Future<SocialPage<StudioTrack>> recentTracks() async {
    return SocialPage([for (final row in await footprints()) row.track]);
  }

  Future<SocialPage<StudioTrack>> cloudTracks(int offset) async {
    final body = await _body(NeteaseEndpoint.userCloud, {
      'offset': offset,
      'limit': SocialApi.pageSize,
    });
    final rows = _list(body['data']);
    final end = offset + rows.length;
    return SocialPage(
      rows.map(StudioTrack.fromCloudUpload).whereType<StudioTrack>().toList(),
      next:
          rows.isNotEmpty &&
              (body['hasMore'] == true || end < _integer(body['count']))
          ? end
          : null,
    );
  }

  Future<SocialPage<PodcastStation>> podcastStations() async {
    final body = await _body(NeteaseEndpoint.djRecommend, {});
    return SocialPage(
      _list(body['djRadios'])
          .map(PodcastStation.parse)
          .whereType<PodcastStation>()
          .toList(),
    );
  }

  Future<SocialPage<StudioTrack>> episodes(
    PodcastStation station,
    int offset,
  ) async {
    final body = await _body(NeteaseEndpoint.djProgram, {
      'rid': station.id,
      'offset': offset,
      'limit': SocialApi.pageSize,
    });
    final rows = _list(body['programs']);
    StudioTrack? track(Map program) {
      final song = _map(program['mainSong']);
      return StudioTrack.fromCloud({
        ...song,
        'id': song['id'] ?? program['mainTrackId'],
        'name': _text(program['name']).isNotEmpty
            ? program['name']
            : song['name'],
        'dt': song['dt'] ?? song['duration'] ?? program['duration'],
        if (_list(song['ar'] ?? song['artists']).isEmpty)
          'ar': [
            {'name': station.host.isEmpty ? station.name : station.host},
          ],
        'coverUrl': program['coverUrl'] ?? station.cover,
      });
    }

    final end = offset + rows.length;
    return SocialPage(
      rows.whereType<Map>().map(track).whereType<StudioTrack>().toList(),
      next:
          rows.isNotEmpty &&
              (body['more'] == true || end < _integer(body['count']))
          ? end
          : null,
    );
  }
}
