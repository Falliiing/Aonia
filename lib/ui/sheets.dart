import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../studio/backend.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'frosted.dart';
import 'record_widgets.dart';
import 'song_comments.dart';
import 'social_widgets.dart';

Future<void> openMusicSheet(BuildContext context, Widget panel) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      barrierColor: ink.withValues(alpha: .38),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      clipBehavior: Clip.antiAlias,
      constraints: const BoxConstraints(maxWidth: 560),
      sheetAnimationStyle: quiet(context)
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: Duration(milliseconds: 260),
              reverseDuration: Duration(milliseconds: 180),
            ),
      builder: (context) {
        final height = MediaQuery.sizeOf(context).height;
        final keyboard = MediaQuery.viewInsetsOf(context).bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: FrostedSurface(
            radius: const BorderRadius.vertical(top: Radius.circular(30)),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: math.min(
                  math.min(660.0, height * .88),
                  math.max(150.0, height - keyboard - 48),
                ),
                child: panel,
              ),
            ),
          ),
        );
      },
    );

class _SheetHeader extends StatelessWidget {
  const _SheetHeader(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SizedBox(height: 8),
      Container(
        height: 4,
        width: 34,
        decoration: BoxDecoration(
          color: line,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 3, 9, 3),
        child: Row(
          children: [
            Expanded(
              child: Text(title, style: type(21, weight: FontWeight.w700)),
            ),
            RoundTool(
              key: const ValueKey('close-sheet'),
              label: '关闭',
              icon: Icons.close_rounded,
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    ],
  );
}

class _ModeTabs extends StatelessWidget {
  const _ModeTabs(this.labels, this.index, this.onSelect);
  final List<String> labels;
  final int index;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Wrap(
      spacing: 5,
      children: [
        for (final (number, name) in labels.indexed)
          SpringTap(
            label: name,
            selected: index == number,
            onTap: () => onSelect(number),
            hint: false,
            child: AnimatedContainer(
              duration: motionTime(context, 145),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              decoration: BoxDecoration(
                color: index == number
                    ? const Color(0xffe3ecd8)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Text(
                name,
                style: type(
                  13,
                  color: index == number ? ink : muted,
                  weight: index == number ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class SearchSheet extends StatefulWidget {
  const SearchSheet({super.key, required this.studio});
  final StudioController studio;
  @override
  State<SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<SearchSheet> {
  final _text = TextEditingController();
  bool _busy = false, _searched = false;
  int _request = 0;
  List<StudioTrack> _results = [];
  String? _error;
  void _reset() {
    _request++;
    _busy = false;
    _searched = false;
    _error = null;
    _results = [];
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final term = _text.text.trim();
    if (term.isEmpty) return;
    final serial = ++_request;
    setState(() {
      _busy = true;
      _error = null;
      _searched = true;
    });
    try {
      final hits = await widget.studio.backend.searchCloud(term);
      if (mounted && serial == _request) setState(() => _results = hits);
    } catch (error) {
      if (mounted && serial == _request) {
        setState(
          () => _error = error is StudioError ? error.message : '搜索失败，请重试',
        );
      }
    } finally {
      if (mounted && serial == _request) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.studio,
    builder: (context, child) {
      final records = _results;
      final state = _busy
          ? 'loading'
          : _error != null
          ? 'error'
          : !_searched
          ? 'idle'
          : records.isEmpty
          ? 'empty'
          : 'list';
      return Column(
        children: [
          const _SheetHeader('搜索'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              key: const ValueKey('search-input'),
              controller: _text,
              onChanged: (_) => setState(_reset),
              onSubmitted: (_) => _submit(),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: '搜索网易云歌曲',
                isDense: true,
                filled: true,
                fillColor: const Color(0xffebeee8),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                        tooltip: '提交搜索',
                        icon: const Icon(Icons.arrow_forward_rounded),
                        onPressed: _text.text.trim().isEmpty ? null : _submit,
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: softSwap(
              context,
              child: KeyedSubtree(
                key: ValueKey(state),
                child: switch (state) {
                  'loading' => const Center(child: CircularProgressIndicator()),
                  'error' => Center(
                    child: EmptyShelf(
                      icon: Icons.cloud_off_outlined,
                      text: _error!,
                      action: '重试',
                      onTap: _submit,
                    ),
                  ),
                  'idle' => const Center(
                    child: Icon(
                      Icons.manage_search_rounded,
                      color: muted,
                      size: 36,
                    ),
                  ),
                  'empty' => const Center(
                    child: EmptyShelf(
                      icon: Icons.search_off_rounded,
                      text: '没有找到歌曲',
                    ),
                  ),
                  _ => ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: records.length,
                    itemBuilder: (context, index) => TrackRow(
                      track: records[index],
                      onlineArt: true,
                      order: index,
                      studio: widget.studio,
                      playlist: records,
                    ),
                  ),
                },
              ),
            ),
          ),
        ],
      );
    },
  );
}

class PlayerSheet extends StatefulWidget {
  const PlayerSheet({super.key, required this.studio});
  final StudioController studio;
  @override
  State<PlayerSheet> createState() => _PlayerSheetState();
}

class _PlayerSheetState extends State<PlayerSheet> {
  int _mode = 0;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.studio,
    builder: (context, child) {
      final studio = widget.studio, track = studio.current;
      if (track == null) return const SizedBox.shrink();
      final liked = studio.liked(track);
      return LayoutBuilder(
        builder: (context, box) {
          final content = Column(
            children: [
              const _SheetHeader('正在播放'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _ModeTabs(
                  const ['唱片', '歌词', '队列'],
                  _mode,
                  (value) => setState(() => _mode = value),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 7),
                  child: softSwap(
                    context,
                    child: KeyedSubtree(
                      key: ValueKey(
                        '$_mode-${_mode == 2 ? 'queue' : track.id}',
                      ),
                      child: switch (_mode) {
                        1 => _Lyrics(studio: studio, track: track),
                        2 => ListView.builder(
                          itemCount: studio.queue.length,
                          itemBuilder: (context, index) => TrackRow(
                            track: studio.queue[index],
                            order: index,
                            studio: studio,
                            playlist: studio.queue,
                          ),
                        ),
                        _ => LayoutBuilder(
                          builder: (context, space) => Center(
                            child: RecordArt(
                              track,
                              backend: studio.backend,
                              online: true,
                              size: math.min(
                                space.maxHeight,
                                math.min(320.0, space.maxWidth),
                              ),
                              radius: 25,
                            ),
                          ),
                        ),
                      },
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: softSwap(
                        context,
                        alignment: Alignment.centerLeft,
                        child: Column(
                          key: ValueKey(track.id),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              style: type(22, weight: FontWeight.w700),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              track.credit,
                              style: type(13, color: muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (track.origin == TrackOrigin.cloud)
                      RoundTool(
                        key: const ValueKey('player-comments'),
                        label: '歌曲评论',
                        icon: Icons.chat_bubble_outline_rounded,
                        color: pine,
                        onTap: () => openSocial(
                          context,
                          SongCommentsPage(studio: studio, song: track),
                        ),
                      ),
                    RoundTool(
                      label: liked ? '取消喜欢' : '喜欢这首歌',
                      icon: liked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      onTap: () => studio.toggleFavorite(track),
                      color: pine,
                    ),
                  ],
                ),
              ),
              _Progress(key: ValueKey(track.id), studio: studio),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RoundTool(
                    label: '上一首',
                    icon: Icons.skip_previous_rounded,
                    iconSize: 28,
                    onTap: studio.queue.length < 2
                        ? null
                        : () => studio.skip(-1),
                  ),
                  const SizedBox(width: 20),
                  RoundTool(
                    key: const ValueKey('sheet-play'),
                    label: studio.playing ? '暂停播放' : '继续播放',
                    icon: studio.playing
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    fill: ink,
                    color: acid,
                    size: 54,
                    iconSize: 32,
                    onTap: () => studio.toggle(track, studio.queue),
                  ),
                  const SizedBox(width: 20),
                  RoundTool(
                    label: '下一首',
                    icon: Icons.skip_next_rounded,
                    iconSize: 28,
                    onTap: studio.queue.length < 2
                        ? null
                        : () => studio.skip(1),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
          );
          final needed = MediaQuery.textScalerOf(context).scale(1) > 1.5
              ? 480.0
              : 380.0;
          return box.maxHeight >= needed
              ? content
              : SingleChildScrollView(
                  child: SizedBox(height: needed, child: content),
                );
        },
      );
    },
  );
}

class _Progress extends StatefulWidget {
  const _Progress({super.key, required this.studio});
  final StudioController studio;
  @override
  State<_Progress> createState() => _ProgressState();
}

class _ProgressState extends State<_Progress> {
  double? _drag;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.studio.timeline,
    builder: (context, value, child) {
      final max = math.max(1, value.total.inMilliseconds).toDouble();
      final position = (_drag ?? value.position.inMilliseconds.toDouble())
          .clamp(0.0, max);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 3),
        child: Column(
          children: [
            SizedBox(
              height: 34,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 13,
                  ),
                ),
                child: Semantics(
                  label: '播放进度',
                  child: Slider(
                    value: position,
                    max: max,
                    padding: EdgeInsets.zero,
                    activeColor: pine,
                    inactiveColor: line,
                    semanticFormatterCallback: (value) =>
                        clockText(Duration(milliseconds: value.round())),
                    onChanged: value.total <= Duration.zero
                        ? null
                        : (value) => setState(() => _drag = value),
                    onChangeEnd: (value) async {
                      await widget.studio.seek(
                        Duration(milliseconds: value.round()),
                      );
                      if (mounted) setState(() => _drag = null);
                    },
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  clockText(Duration(milliseconds: position.round())),
                  style: mono(11),
                ),
                Text(clockText(value.total), style: mono(11)),
              ],
            ),
          ],
        ),
      );
    },
  );
}

class _Lyrics extends StatefulWidget {
  const _Lyrics({required this.studio, required this.track});
  final StudioController studio;
  final StudioTrack track;
  @override
  State<_Lyrics> createState() => _LyricsState();
}

class _LyricsState extends State<_Lyrics> {
  late Future<String> _text = widget.studio.backend.lyrics(widget.track);
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _text,
    builder: (context, result) {
      if (result.connectionState != ConnectionState.done) {
        return softSwap(
          context,
          child: const Center(
            key: ValueKey('lyrics-loading'),
            child: CircularProgressIndicator(),
          ),
        );
      }
      if (result.hasError) {
        return softSwap(
          context,
          child: Center(
            key: const ValueKey('lyrics-error'),
            child: EmptyShelf(
              icon: Icons.lyrics_outlined,
              text: '歌词读取失败',
              action: '重试',
              onTap: () {
                final retry = widget.studio.backend.lyrics(widget.track);
                setState(() {
                  _text = retry;
                });
              },
            ),
          ),
        );
      }
      final lines = (result.data ?? '')
          .replaceAll(RegExp(r'\[\d{1,3}:\d\d(?:[.:]\d+)?\]'), '')
          .split('\n')
          .map((row) => row.trim())
          .where(
            (row) =>
                row.isNotEmpty &&
                !row.startsWith(
                  RegExp(r'^\[(?:ar|al|ti|by|offset):', caseSensitive: false),
                ),
          )
          .join('\n\n');
      if (lines.isEmpty) {
        return softSwap(
          context,
          child: Center(
            key: const ValueKey('lyrics-empty'),
            child: Text(
              widget.track.origin == TrackOrigin.session ? '纯音乐' : '暂无歌词',
              style: type(17, color: muted),
            ),
          ),
        );
      }
      return softSwap(
        context,
        child: ListView(
          key: const ValueKey('lyrics-lines'),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          children: [SelectableText(lines, style: type(18, height: 1.45))],
        ),
      );
    },
  );
}
