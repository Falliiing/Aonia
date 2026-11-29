import 'package:material_ui/material_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'feature_layout.dart';
import 'feature_account.dart';
import 'record_widgets.dart';
import 'social_profile.dart';
import 'social_widgets.dart';

class CloudDiscoveryPage extends StatelessWidget {
  const CloudDiscoveryPage({super.key, required this.studio});
  final StudioController studio;

  @override
  Widget build(BuildContext context) => _PlaylistShelf(
    studio: studio,
    title: '推荐',
    eyebrow: 'DISCOVER',
    empty: '暂无推荐歌单',
    load: (api, page) => api.recommendations(),
  );
}

class CloudChartsPage extends StatelessWidget {
  const CloudChartsPage({super.key, required this.studio});
  final StudioController studio;

  @override
  Widget build(BuildContext context) => _PlaylistShelf(
    studio: studio,
    title: '排行榜',
    eyebrow: 'CHARTS',
    empty: '暂无排行榜',
    load: (api, page) => api.charts(),
  );
}

class _PlaylistShelf extends StatelessWidget {
  const _PlaylistShelf({
    required this.studio,
    required this.title,
    required this.eyebrow,
    required this.empty,
    required this.load,
  });
  final StudioController studio;
  final String title, eyebrow, empty;
  final Future<SocialPage<SocialPlaylist>> Function(SocialApi, int) load;

  @override
  Widget build(BuildContext context) {
    final side = MediaQuery.sizeOf(context).width < 600 ? 20.0 : 36.0;
    return SocialFeed<SocialPlaylist>(
      key: ValueKey(title),
      bottom: 120,
      header: Padding(
        padding: EdgeInsets.fromLTRB(side, 18, side, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SmallLabel(eyebrow),
            const SizedBox(height: 5),
            Text(title, style: type(32, weight: FontWeight.w800)),
          ],
        ),
      ),
      load: (page, _) => load(SocialApi(studio.backend.runFeature), page),
      identity: (item) => item.id,
      empty: empty,
      row: (playlist, _) => Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: ListTile(
          key: ValueKey('online-playlist-${playlist.id}'),
          contentPadding: const EdgeInsets.symmetric(vertical: 4),
          leading: SocialImage(playlist.cover, size: 58, person: false),
          title: Text(playlist.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text('${playlist.count} 首'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => openSocial(
            context,
            SocialPlaylistPage(studio: studio, playlist: playlist),
          ),
        ),
      ),
    );
  }
}

class CloudLikesPage extends StatefulWidget {
  const CloudLikesPage({super.key, required this.studio});
  final StudioController studio;
  @override
  State<CloudLikesPage> createState() => _CloudLikesPageState();
}

class _CloudLikesPageState extends State<CloudLikesPage> {
  SocialUser? _viewer;
  List<StudioTrack> _songs = [];
  Object? _error;
  bool _busy = true, _guest = false;
  int _generation = 0;

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() { _busy = true; _error = null; });
    try {
      final api = SocialApi(widget.studio.backend.runFeature);
      final viewer = await api.me();
      if (!mounted || generation != _generation) return;
      if (viewer == null) {
        setState(() { _viewer = null; _guest = true; _songs = []; });
        return;
      }
      final songs = await api.likedTracks(viewer.id);
      if (!mounted || generation != _generation) return;
      widget.studio.setCloudFavorites(songs);
      setState(() { _viewer = viewer; _guest = false; _songs = songs; });
    } catch (error) {
      if (mounted && generation == _generation) setState(() => _error = error);
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _login() async {
    await openSocial(context, QrAccountPage(call: widget.studio.backend.runFeature));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final side = MediaQuery.sizeOf(context).width < 600 ? 20.0 : 36.0;
    return ListenableBuilder(
      listenable: widget.studio,
      builder: (context, _) => RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, 18, side, 130),
          itemCount: _songs.where(widget.studio.liked).length + 2,
          itemBuilder: (context, index) {
            if (index == 0) return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [const SmallLabel('YOUR MUSIC'), const SizedBox(height: 5), Text('喜欢', style: type(32, weight: FontWeight.w800)), const SizedBox(height: 5), if (_viewer != null) Text('${_songs.length} 首', style: type(13, color: muted)), const SizedBox(height: 15)],
            );
            if (_busy && index == 1) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
            if (_guest && index == 1) return SocialNotice('登录后查看网易云喜欢', label: '扫码登录', icon: Icons.account_circle_outlined, onAction: _login);
            if (_error != null && index == 1) return SocialNotice(socialError(_error), onAction: _load);
            final songs = _songs.where(widget.studio.liked).toList();
            if (songs.isEmpty && index == 1) return const SocialNotice('还没有喜欢的歌曲');
            if (index == songs.length + 1) return const SizedBox(height: 12);
            final track = songs[index - 1];
            return ListenableBuilder(
              listenable: widget.studio,
              builder: (context, child) => TrackRow(
                key: ValueKey(track.id), track: track, order: index - 1,
                studio: widget.studio, playlist: songs, onlineArt: true,
              ),
            );
          },
        ),
      ),
    );
  }
}
