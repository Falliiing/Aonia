import 'package:material_ui/material_ui.dart';

import '../api/netease.dart';
import '../features/catalog.dart';
import '../studio/controller.dart';
import 'design.dart';
import 'feature_account.dart';
import 'feature_form.dart';
import 'feature_layout.dart';

export 'feature_layout.dart' show featureRoute;

class FeatureCenter extends StatefulWidget {
  const FeatureCenter({super.key, required this.studio});
  final StudioController studio;
  @override
  State<FeatureCenter> createState() => _FeatureCenterState();
}

class _FeatureCenterState extends State<FeatureCenter> {
  String query = '';
  FeatureGroup? group;
  static const quick = [
    (Icons.qr_code_2_rounded, '扫码登录', null),
    (Icons.bar_chart_rounded, '排行榜', NeteaseEndpoint.toplist),
    (Icons.library_music_outlined, '我的歌单', NeteaseEndpoint.userPlaylist),
    (Icons.create_new_folder_outlined, '新建歌单', NeteaseEndpoint.playlistCreate),
    (Icons.cloud_queue_rounded, '云盘歌曲', NeteaseEndpoint.userCloud),
    (Icons.cloud_upload_outlined, '云盘上传', NeteaseEndpoint.cloud),
  ];
  void open(NeteaseEndpoint? endpoint) {
    final page = endpoint == null
        ? QrAccountPage(call: widget.studio.backend.runFeature)
        : FeatureForm(
            studio: widget.studio,
            endpoint: endpoint,
            useCurrentUser: endpoint == NeteaseEndpoint.userPlaylist,
          );
    Navigator.push(context, featureRoute(context, page));
  }

  @override
  Widget build(BuildContext context) {
    final found = MusicFeature.search(query, group);
    final side = MediaQuery.sizeOf(context).width < 600 ? 16.0 : 30.0;
    return FeatureFrame(
      name: '音乐服务',
      trailing: SmallLabel('${MusicFeature.all.length}   '),
      child: CustomScrollView(
        key: const PageStorageKey('music-features'),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, 16, side, 10),
            sliver: SliverToBoxAdapter(
              child: TextField(
                key: const ValueKey('feature-search'),
                onChanged: (value) => setState(() => query = value),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: '搜索功能或接口路径',
                  filled: true,
                  fillColor: const Color(0xffeaf0e7),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
          if (query.isEmpty && group == null)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(side, 4, side, 14),
              sliver: SliverToBoxAdapter(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final columns = box.maxWidth < 560 ? 3 : 6;
                    return Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final (icon, title, route) in quick)
                          SizedBox(
                            width: (box.maxWidth - (columns - 1) * 6) / columns,
                            child: SpringTap(
                              key: ValueKey('quick-${route?.module ?? 'qr'}'),
                              label: title,
                              hint: false,
                              onTap: () => open(route),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xffedf1e6),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  children: [
                                    Icon(icon, color: pine, size: 22),
                                    const SizedBox(height: 6),
                                    Text(
                                      title,
                                      style: type(13),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: side),
              child: Row(
                children: [
                  for (final item in <FeatureGroup?>[
                    null,
                    ...FeatureGroup.values,
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(item?.label ?? '全部'),
                        selected: group == item,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => group = item),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, 12, side, 16),
            sliver: SliverList.builder(
              itemCount: found.isEmpty ? 1 : found.length,
              itemBuilder: (context, index) {
                if (found.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: Text('没有找到功能')),
                  );
                }
                final item = found[index];
                return ListTile(
                  key: ValueKey('feature-${item.endpoint.module}'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                  title: Text(item.title),
                  subtitle: Text(item.endpoint.path, style: mono(12)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => open(item.endpoint),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
