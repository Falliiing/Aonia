part of 'social.dart';

typedef AccountPlaylists = ({SocialUser? viewer, List<SocialPlaylist> lists});

extension PlaylistLibrary on SocialApi {
  Future<AccountPlaylists> accountPlaylists({
    Future<SocialUser?>? account,
  }) async {
    final viewer = await (account ?? me());
    final lists = <SocialPlaylist>[];
    if (viewer != null) {
      final seen = <String>{};
      var offset = 0;
      while (true) {
        final page = await playlists(viewer.id, offset);
        final fresh = page.items.where((item) => seen.add(item.id)).toList();
        lists.addAll(fresh);
        if (fresh.isEmpty || page.next == null || page.next! <= offset) break;
        offset = page.next!;
      }
    }
    return (viewer: viewer, lists: lists);
  }

  Future<void> createList(String name) async {
    if (name.trim().isEmpty) throw const FeatureFailure('请输入歌单名称');
    await _body(NeteaseEndpoint.playlistCreate, {
      'name': name.trim(),
      'privacy': '10',
    });
  }

  Future<void> deleteList(SocialPlaylist list, String uid) async {
    if (!list.deletableBy(uid)) throw const FeatureFailure('不能删除此歌单');
    await _body(NeteaseEndpoint.playlistDelete, {'id': list.id});
  }

  Future<void> addSong(
    SocialPlaylist list,
    String uid,
    StudioTrack song,
  ) async {
    if (!list.writableBy(uid)) throw const FeatureFailure('不能修改此歌单');
    await _body(NeteaseEndpoint.playlistTracks, {
      'pid': list.id,
      'op': 'add',
      'tracks': song.remoteId,
    });
  }
}
