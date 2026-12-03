import 'package:cupertino_ui/cupertino_ui.dart';

import '../api/netease.dart';
import '../features/service.dart';
import '../features/social.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'feature_layout.dart';
import 'glass_popover.dart';
import 'record_widgets.dart';
import 'social_profile.dart';
import 'social_widgets.dart';

class ArtistByline extends StatelessWidget {
  const ArtistByline(this.track, this.studio, {super.key, this.size = 13});
  final StudioTrack track;
  final StudioController studio;
  final double size;

  Future<void> open(BuildContext context, Rect anchor) async {
    final linked = track.credits.where((artist) => artist.linked).toList();
    final credit = linked.length == 1
        ? linked.first
        : await glassPopover<ArtistCredit>(
            context,
            anchor,
            title: '歌曲作者',
            width: 320,
            builder: (context) => Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 8,
              children: [
                for (final artist in linked)
                  _ArtistTile(studio: studio, artist: artist),
              ],
            ),
          );
    if (!context.mounted || credit == null) return;
    await openSocial(
      context,
      credit.artistId == null
          ? ProfilePage(
              studio: studio,
              peer: SocialUser(credit.userId!, credit.name),
            )
          : ArtistPage(studio: studio, credit: credit),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Text(
      track.credit,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: type(size, color: palette(context).muted),
    );
    if (!track.credits.any((artist) => artist.linked)) return text;
    return Builder(
      builder: (button) => SpringTap(
        key: ValueKey('byline-${track.id}'),
        radius: 10,
        hint: false,
        label: '查看作者：${track.credit}',
        onTap: () => open(button, anchorRect(button)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          child: text,
        ),
      ),
    );
  }
}

String? _portrait(Map artist) => cloudImage([
  artist['img1v1Url'],
  artist['avatar'],
  artist['picUrl'],
  artist['cover'],
]);

class _ArtistTile extends StatefulWidget {
  const _ArtistTile({required this.studio, required this.artist});
  final StudioController studio;
  final ArtistCredit artist;
  @override
  State<_ArtistTile> createState() => _ArtistTileState();
}

class _ArtistTileState extends State<_ArtistTile> {
  late final portrait = load();
  Future<String?> load() async {
    final artist = widget.artist;
    if (artist.avatar != null) return artist.avatar;
    if (artist.artistId == null) {
      return (await SocialApi(widget.studio.backend.runFeature)
              .profile(artist.userId!))
          .avatar;
    }
    final reply = FeatureReply(
      await widget.studio.backend.runFeature(NeteaseEndpoint.artistDetail, {
        'id': artist.artistId,
      }),
    );
    reply.requireSuccess();
    final data = reply.body is Map ? reply.body['data'] : null;
    final record = data is Map ? data['artist'] : null;
    return record is Map ? _portrait(record) : null;
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 86,
    child: SpringTap(
      label: '查看${widget.artist.name}',
      radius: 18,
      onTap: () => Navigator.pop(context, widget.artist),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FutureBuilder(
              future: portrait,
              initialData: widget.artist.avatar,
              builder: (_, result) => SocialImage(result.data, size: 58),
            ),
            const SizedBox(height: 6),
            Text(
              widget.artist.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: type(13, weight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );
}

class ArtistPage extends StatefulWidget {
  const ArtistPage({super.key, required this.studio, required this.credit});
  final StudioController studio;
  final ArtistCredit credit;
  @override
  State<ArtistPage> createState() => _ArtistPageState();
}

class _ArtistPageState extends State<ArtistPage> {
  Future<Map> body(NeteaseEndpoint endpoint) async {
    final reply = FeatureReply(
      await widget.studio.backend.runFeature(endpoint, {
        'id': widget.credit.artistId,
      }),
    );
    reply.requireSuccess();
    return reply.body is Map ? reply.body : {};
  }

  late Future<Map> detail = body(NeteaseEndpoint.artistDetail);
  late Future<Map> songs = body(NeteaseEndpoint.artistTopSong);
  @override
  Widget build(BuildContext context) => FeatureFrame(
    name: '音乐人主页',
    player: widget.studio,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      children: [
        FutureBuilder(
          future: detail,
          builder: (context, result) {
            final raw = result.data?['data'];
            final data = raw is Map ? raw : const {};
            final artist = data['artist'] is Map
                ? data['artist'] as Map
                : const {};
            final user = data['user'] is Map ? data['user'] as Map : const {};
            final uid =
                socialId(user['userId']) ??
                socialId(artist['accountId']) ??
                widget.credit.userId;
            final name = artist['name'] is String
                ? artist['name'] as String
                : widget.credit.name;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    SocialImage(
                      _portrait(artist) ?? widget.credit.avatar,
                      size: 88,
                    ),
                    if (uid != null)
                      Align(
                        alignment: Alignment.topRight,
                        child: RoundTool(
                          key: const ValueKey('artist-account'),
                          label: '查看个人主页',
                          icon: CupertinoIcons.person_crop_circle,
                          onTap: () => openSocial(
                            context,
                            ProfilePage(
                              studio: widget.studio,
                              peer: SocialUser(
                                uid,
                                name,
                                artistId: widget.credit.artistId,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: type(26, weight: FontWeight.w700),
                ),
                if (artist['briefDesc'] is String &&
                    (artist['briefDesc'] as String).trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: Text(
                      artist['briefDesc'],
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: type(
                        14,
                        color: palette(context).muted,
                        height: 1.55,
                      ),
                    ),
                  ),
                if (result.hasError)
                  SocialNotice(
                    socialError(result.error),
                    onAction: () => setState(() {
                      detail = body(NeteaseEndpoint.artistDetail);
                    }),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        const SectionTitle('热门作品'),
        const SizedBox(height: 8),
        FutureBuilder(
          future: songs,
          builder: (context, result) {
            if (result.connectionState != ConnectionState.done) {
              return const Center(child: GlassActivity());
            }
            if (result.hasError) {
              return SocialNotice(
                socialError(result.error),
                onAction: () => setState(() {
                  songs = body(NeteaseEndpoint.artistTopSong);
                }),
              );
            }
            final raw = result.data?['songs'];
            final tracks = raw is List
                ? raw
                      .map(StudioTrack.fromCloud)
                      .whereType<StudioTrack>()
                      .toList()
                : <StudioTrack>[];
            if (tracks.isEmpty) return const SocialNotice('暂无公开作品');
            return ListenableBuilder(
              listenable: widget.studio,
              builder: (context, _) => Column(
                children: [
                  for (final (index, track) in tracks.indexed)
                    TrackRow(
                      track: track,
                      studio: widget.studio,
                      order: index,
                      playlist: tracks,
                      onlineArt: true,
                    ),
                ],
              ),
            );
          },
        ),
      ],
    ),
  );
}
