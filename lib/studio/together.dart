import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../api/netease.dart';
import '../features/service.dart';
import '../features/social.dart';
import 'controller.dart';
import 'storage.dart';
import 'track.dart';

bool validRoom(dynamic value) =>
    value != null && RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch('$value');

class TogetherRoom {
  const TogetherRoom(this.id, this.creator, this.members);
  final String id;
  final String? creator;
  final List<SocialUser> members;
  static TogetherRoom? parse(Map data) {
    final info = data['roomInfo'] ?? data;
    if (data['inRoom'] == false || info is! Map || !validRoom(info['roomId'])) {
      return null;
    }
    final users = info['roomUsers'];
    return TogetherRoom('${info['roomId']}', socialId(info['creatorId']), [
      if (users is List)
        for (final raw in users.whereType<Map>())
          ?SocialUser.parse(raw['user'] ?? raw),
    ]);
  }

  bool sameAudience(TogetherRoom? other) =>
      other != null &&
      id == other.id &&
      creator == other.creator &&
      listEquals(
        [for (final member in members) (member.id, member.name)],
        [for (final member in other.members) (member.id, member.name)],
      );

  Uri invite(String viewer, String? song) => Uri.https(
    'st.music.163.com',
    '/listen-together/share/',
    {'roomId': id, 'inviterId': viewer, 'songId': ?song},
  );
  static ({String room, String inviter})? parseInvite(String text) {
    final uri = Uri.tryParse(text.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'st.music.163.com' ||
        uri.path.replaceFirst(RegExp(r'/$'), '') != '/listen-together/share') {
      return null;
    }
    final room = uri.queryParameters['roomId'],
        inviter = socialId(uri.queryParameters['inviterId']);
    return validRoom(room) && inviter != null
        ? (room: room!, inviter: inviter)
        : null;
  }
}

class Together extends ChangeNotifier {
  Together(this.studio);
  final StudioController studio;
  bool enabled = false,
      initialized = false,
      closed = false,
      _polling = false,
      _applying = false;
  int epoch = 0, sequence = 1, _readRevision = 0;
  String? owner, error, _lastSong, _lastQueue, _remoteQueue;
  bool? _playing;
  TogetherRoom? room;
  Map? _lastRemote;
  Timer? pulse;
  Future<void> _commands = Future.value();
  Future<void>? _restore;
  late final _preference = studio.memory == null
      ? null
      : AtomicStore(
          File.fromUri(
            studio.memory!.store.file.parent.uri.resolve(
              'together-enabled.txt',
            ),
          ),
        );
  bool _active(int token) => enabled && !closed && epoch == token;
  void _emit() {
    if (!closed) notifyListeners();
  }

  Future<void> _prefs() async {
    if (_preference != null && await _preference.file.exists()) {
      enabled = (await _preference.file.readAsString()).trim() == 'on';
    }
    initialized = true;
  }

  Future<void> start() async {
    final token = ++epoch;
    _installRoom(null);
    owner = null;
    error = null;
    _emit();
    try {
      await (_restore ??= _prefs());
      if (!_active(token)) return;
      final viewer = await studio.viewer;
      if (!_active(token) || viewer == null) return;
      owner = viewer.id;
      await refresh();
    } catch (_) {
      if (_active(token)) error = '一起听状态暂时不可用';
    } finally {
      _emit();
    }
  }

  Future<void> setEnabled(bool value) async {
    await (_restore ??= _prefs());
    if (closed || value == enabled) return;
    enabled = value;
    final token = ++epoch;
    _installRoom(null);
    error = null;
    _emit();
    await _preference?.write(utf8.encode(value ? 'on' : 'off'));
    if (_active(token)) await start();
  }

  Future<Map> _call(NeteaseEndpoint endpoint, Map<String, dynamic> args) async {
    final reply = FeatureReply(await studio.backend.runFeature(endpoint, args));
    reply.requireSuccess();
    final data = reply.data is Map ? reply.data as Map : const {};
    if (data['success'] == false) throw const FeatureFailure('网易云未接受房间操作');
    return data;
  }

  void _installRoom(TogetherRoom? next) {
    if (room?.id != next?.id || next == null) {
      pulse?.cancel();
      pulse = null;
      _remember();
      _remoteQueue = null;
      _lastRemote = null;
    }
    room = next;
    if (next != null) {
      pulse ??= Timer.periodic(
        const Duration(seconds: 8),
        (_) => unawaited(_pulse()),
      );
    }
  }

  Future<void> refresh() async {
    final token = epoch, revision = ++_readRevision;
    if (!_active(token) || owner == null) return;
    final data = await _call(NeteaseEndpoint.listentogetherStatus, {});
    if (!_active(token) || revision != _readRevision) return;
    final next = TogetherRoom.parse(data);
    if (data['inRoom'] == true && next == null) {
      throw const FeatureFailure('房间资料不完整');
    }
    final changed =
        next?.id != room?.id ||
        next != null && !next.sameAudience(room) ||
        error != null;
    _installRoom(next);
    error = null;
    if (changed) _emit();
    if (next == null) return;
    bool active() =>
        _active(token) && next.id == room?.id && revision == _readRevision;
    await _commands;
    if (!active()) return;
    await _syncQueue(next.id, active);
    if (!active()) return;
    final state =
        _playState(data) ??
        _playState(
          await _call(NeteaseEndpoint.listentogetherRoomCheck, {
            'roomId': next.id,
          }),
        );
    if (active() && state != null) await _applyRemote(state, active);
  }

  Future<void> createOrJoin([String? invitation]) async {
    final token = epoch;
    if (!_active(token) || owner == null) {
      throw const FeatureFailure('请先登录并开启一起听');
    }
    final invite = invitation == null
        ? null
        : TogetherRoom.parseInvite(invitation);
    if (invitation != null && invite == null) {
      throw const FeatureFailure('请输入完整的网易云一起听邀请链接');
    }
    final data = await _call(
      invite == null
          ? NeteaseEndpoint.listentogetherRoomCreate
          : NeteaseEndpoint.listentogetherAccept,
      invite == null
          ? {}
          : {'roomId': invite.room, 'inviterId': invite.inviter},
    );
    if (!_active(token)) return;
    if (data['success'] == false) throw const FeatureFailure('未能进入房间');
    final next = TogetherRoom.parse(data);
    if (next != null) {
      _installRoom(next);
      _emit();
    }
    if (next == null || invite != null) await refresh();
    if (!_active(token)) return;
    if (room == null) throw const FeatureFailure('未能获取房间，请刷新状态');
    if (invite == null) {
      playbackChanged(force: true);
    }
  }

  Future<void> _syncQueue(String id, bool Function() active) async {
    final localQueue = _lastQueue;
    final data = await _call(NeteaseEndpoint.listentogetherSyncPlaylistGet, {
      'roomId': id,
    });
    if (!active() || localQueue != _lastQueue) return;
    final playlist = data['playlist'];
    final display = playlist is Map ? playlist['displayList'] : null;
    final ids = display is Map ? display['result'] : display;
    if (ids is! List || ids.isEmpty) return;
    final valid = ids.map(socialId).whereType<String>().take(1000).toList();
    final signature = valid.join(',');
    if (valid.isEmpty || signature == _remoteQueue) return;
    final known = {for (final track in studio.queue) track.remoteId: track};
    final missing = valid
        .where((key) => !known.containsKey(key))
        .toSet()
        .toList();
    for (var start = 0; start < missing.length; start += 200) {
      final fetched = await _songs(missing.skip(start).take(200).toList());
      if (!active() || localQueue != _lastQueue) return;
      known.addEntries(fetched.map((song) => MapEntry(song.remoteId, song)));
    }
    final songs = [for (final key in valid) ?known[key]];
    if (songs.isEmpty) return;
    _applying = true;
    try {
      await studio.adoptRoomQueue(songs, active);
      if (active()) _remoteQueue = signature;
    } finally {
      if (active()) _remember();
      _applying = false;
    }
  }

  Future<List<StudioTrack>> _songs(List<String> ids) async {
    final reply = FeatureReply(
      await studio.backend.runFeature(NeteaseEndpoint.songDetail, {
        'ids': ids.join(','),
      }),
    );
    reply.requireSuccess();
    final raw = reply.body is Map ? reply.body['songs'] : null;
    if (raw is! List) return [];
    final tracks = {
      for (final track
          in raw.map(StudioTrack.fromCloud).whereType<StudioTrack>())
        track.remoteId: track,
    };
    return [for (final id in ids) ?tracks[id]];
  }

  Future<void> leave() async {
    final token = epoch, id = room?.id;
    if (!_active(token) || id == null) return;
    final data = await _call(NeteaseEndpoint.listentogetherEnd, {'roomId': id});
    if (!_active(token)) return;
    if (data['success'] == false) throw const FeatureFailure('未能结束房间');
    epoch++;
    _installRoom(null);
    _emit();
  }

  void _remember() {
    _lastSong = studio.current?.remoteId;
    _playing = studio.playing;
    _lastQueue = studio.queue
        .take(1000)
        .map((track) => track.remoteId)
        .join(',');
  }

  void playbackChanged({bool seek = false, bool force = false}) {
    final id = room?.id,
        song = studio.current?.remoteId,
        token = epoch,
        uid = owner;
    if (!_active(token) ||
        _applying ||
        studio.switchingTrack ||
        id == null ||
        song == null ||
        uid == null) {
      return;
    }
    final queue = studio.queue
            .map((track) => track.remoteId)
            .take(1000)
            .join(','),
        changed = force || queue != _lastQueue;
    final former = _lastSong,
        playing = studio.playing,
        status = playing ? 'PLAY' : 'PAUSE';
    final command = force || former != song
        ? 'GOTO'
        : seek
        ? 'seek'
        : playing != _playing
        ? status
        : null;
    if (command == null && !changed) return;
    final progress = studio.timeline.value.position.inMilliseconds;
    _lastSong = song;
    _playing = playing;
    _lastQueue = queue;
    _commands = _commands
        .then((_) async {
          if (!_active(token) || room?.id != id) return;
          if (changed && queue.isNotEmpty) {
            await _call(NeteaseEndpoint.listentogetherSyncListCommand, {
              'roomId': id,
              'commandType': 'REPLACE',
              'userId': uid,
              'version': DateTime.now().millisecondsSinceEpoch,
              'displayList': queue,
              'randomList': queue,
            });
            if (_active(token) && room?.id == id) _remoteQueue = queue;
          }
          if (command != null && _active(token) && room?.id == id) {
            await _call(NeteaseEndpoint.listentogetherPlayCommand, {
              'roomId': id,
              'commandType': command,
              'progress': progress,
              'playStatus': status,
              'formerSongId': former ?? '-1',
              'targetSongId': song,
              'clientSeq': sequence++,
            });
          }
        })
        .catchError((Object _) {
          if (_active(token) && room?.id == id) {
            _lastQueue = null;
            error = '播放同步暂时中断';
            _emit();
          }
        });
  }

  Future<void> _pulse() async {
    final id = room?.id, token = epoch;
    if (id == null || _polling || !_active(token)) return;
    _polling = true;
    try {
      final song = studio.current?.remoteId;
      if (song != null) {
        final data = await _call(NeteaseEndpoint.listentogetherHeatbeat, {
          'roomId': id,
          'songId': song,
          'playStatus': studio.playing ? 'PLAY' : 'PAUSE',
          'progress': studio.timeline.value.position.inMilliseconds,
        });
        final state = _playState(data);
        if (state != null) {
          await _applyRemote(state, () => _active(token) && room?.id == id);
        }
      }
      if (_active(token) && room?.id == id) await refresh();
    } catch (_) {
      if (_active(token)) {
        error = '暂时无法同步房间';
        _emit();
      }
    } finally {
      _polling = false;
    }
  }

  Map? _playState(Map data) {
    final info = data['roomInfo'];
    for (final state in [
      data['playStatusInfo'],
      data['playInfo'],
      data['commandInfo'],
      if (info is Map) ...[
        info['playStatusInfo'],
        info['playInfo'],
        info['commandInfo'],
        info,
      ],
      data,
    ].whereType<Map>()) {
      if (socialId(
                state['targetSongId'] ??
                    state['songId'] ??
                    state['currentSongId'],
              ) !=
              null &&
          ['PLAY', 'PAUSE'].contains(state['playStatus'])) {
        return state;
      }
    }
    return null;
  }

  Future<void> _applyRemote(Map state, bool Function() active) async {
    if (!active() || _applying || mapEquals(state, _lastRemote)) {
      return;
    }
    final id = socialId(
          state['targetSongId'] ?? state['songId'] ?? state['currentSongId'],
        ),
        status = state['playStatus'];
    if (id == null || !['PLAY', 'PAUSE'].contains(status)) return;
    _applying = true;
    try {
      var track = studio.queue.where((song) => song.remoteId == id).firstOrNull;
      track ??= (await _songs([id])).firstOrNull;
      if (track == null || !active()) return;
      if (studio.current?.remoteId != id) {
        await studio.adoptRoomQueue(
          studio.queue.contains(track)
              ? studio.queue
              : [track, ...studio.queue],
          active,
          select: id,
        );
      }
      if (!active()) return;
      if (studio.playing != (status == 'PLAY')) {
        await studio.setSystemPlaying(status == 'PLAY');
      }
      final progress = int.tryParse('${state['progress']}');
      if (progress != null &&
          active() &&
          (studio.timeline.value.position.inMilliseconds - progress).abs() >
              1500) {
        await studio.seek(Duration(milliseconds: progress));
      }
      if (active() &&
          studio.current?.remoteId == id &&
          studio.playing == (status == 'PLAY')) {
        _lastRemote = Map.of(state);
      }
    } finally {
      if (active()) _remember();
      _applying = false;
    }
  }

  @override
  void dispose() {
    closed = true;
    epoch++;
    pulse?.cancel();
    super.dispose();
  }
}
