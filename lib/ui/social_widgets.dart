import 'package:material_ui/material_ui.dart';

import '../features/service.dart';
import '../features/social.dart';
import 'design.dart';
import 'feature_layout.dart';

Future<void> openSocial(BuildContext context, Widget page) =>
    Navigator.of(context).push(featureRoute(context, page));

class SocialImage extends StatelessWidget {
  const SocialImage(this.url, {super.key, this.size = 46, this.person = true});
  final String? url;
  final double size;
  final bool person;
  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: const Color(0xffdce8dd),
      child: Center(
        child: Icon(
          person ? Icons.person_outline_rounded : Icons.library_music_outlined,
          color: pine,
          size: size * .48,
        ),
      ),
    );
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(person ? size : 13),
        child: SizedBox.square(
          dimension: size,
          child: url == null
              ? fallback
              : Image.network(
                  url!,
                  fit: BoxFit.cover,
                  cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                      .ceil(),
                  errorBuilder: (_, error, stack) => fallback,
                  frameBuilder: (context, child, frame, sync) =>
                      frame == null ? fallback : child,
                ),
        ),
      ),
    );
  }
}

class SocialNotice extends StatelessWidget {
  const SocialNotice(
    this.message, {
    super.key,
    this.onAction,
    this.label = '重试',
    this.icon = Icons.forum_outlined,
  });
  final String message, label;
  final VoidCallback? onAction;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: muted, size: 30),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: type(15, color: muted),
        ),
        if (onAction != null)
          TextButton(onPressed: onAction, child: Text(label)),
      ],
    ),
  );
}

String socialError(Object? error) =>
    error is FeatureFailure ? error.message : '暂时无法连接网易云';

class SocialFeed<T> extends StatefulWidget {
  const SocialFeed({
    super.key,
    required this.load,
    required this.identity,
    required this.row,
    required this.empty,
    this.header,
    this.start = 0,
    this.bottom = 28,
  });
  final Future<SocialPage<T>> Function(int page, String cursor) load;
  final String Function(T item) identity;
  final Widget Function(T item, List<T> items) row;
  final int start;
  final double bottom;
  final String empty;
  final Widget? header;
  @override
  State<SocialFeed<T>> createState() => _SocialFeedState<T>();
}

class _SocialFeedState<T> extends State<SocialFeed<T>> {
  final _items = <T>[], _known = <String>{};
  late int? _next = widget.start;
  String _cursor = '';
  Object? _error;
  bool _busy = false, _retryReset = false;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read({bool reset = false}) async {
    if (!reset && (_busy || _next == null)) return;
    final generation = ++_generation,
        page = reset ? widget.start : _next!,
        cursor = reset ? '' : _cursor;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final chunk = await widget.load(page, cursor);
      if (!mounted || generation != _generation) return;
      setState(() {
        if (reset) {
          _items.clear();
          _known.clear();
        }
        _items.addAll(
          chunk.items.where((entry) => _known.add(widget.identity(entry))),
        );
        _next = chunk.next == page && chunk.cursor == cursor
            ? null
            : chunk.next;
        _cursor = chunk.cursor;
      });
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() {
          _retryReset = reset;
          _error = error;
        });
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: () => _read(reset: true),
    child: ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18, 12, 18, widget.bottom),
      itemCount: _items.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) return widget.header ?? const SizedBox.shrink();
        if (index <= _items.length) {
          return widget.row(_items[index - 1], _items);
        }
        if (_busy) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (_error != null) {
          return SocialNotice(
            socialError(_error),
            onAction: () => _read(reset: _retryReset),
          );
        }
        if (_items.isEmpty) return SocialNotice(widget.empty);
        return _next == null
            ? const SizedBox.shrink()
            : TextButton(onPressed: _read, child: const Text('加载更多'));
      },
    ),
  );
}
