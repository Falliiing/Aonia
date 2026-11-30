import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import 'feature_layout.dart';
import 'song_tools.dart';

RowRemoval recentRemoval(
  BuildContext context,
  StudioController studio,
  String uid,
  HeardTrack row,
  VoidCallback refresh,
) {
  final revision = studio.accountRevision;
  return (
    label: '删除播放记录',
    run: () async {
      if (!context.mounted || studio.accountRevision != revision) return;
      final confirmed = await confirmFeature(
        context,
        '删除《${row.track.title}》的播放记录',
        detail: '仅从此设备上该账号的最近播放和听歌足迹中移除，不影响网易云上的记录。',
        submit: '删除记录',
      );
      if (!confirmed ||
          !context.mounted ||
          studio.accountRevision != revision ||
          (await studio.viewer)?.id != uid) {
        return;
      }
      await studio.recentHistory.remove(uid, row);
      if (context.mounted && studio.accountRevision == revision) refresh();
    },
  );
}
