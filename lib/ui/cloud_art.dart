import 'package:cupertino_ui/cupertino_ui.dart';

import '../studio/track.dart';
import 'design.dart';

class CloudArt extends StatelessWidget {
  const CloudArt(
    this.url, {
    super.key,
    required this.placeholder,
    required this.pixels,
    this.fit = BoxFit.cover,
    this.alternatives = const [],
  });
  final String? url;
  final Widget placeholder;
  final int pixels;
  final BoxFit fit;
  final List<String?> alternatives;

  @override
  Widget build(BuildContext context) {
    final urls = [
      url,
      ...alternatives,
    ].expand(cloudImageCandidates).toSet().toList();
    Widget attempt(int index) => index >= urls.length
        ? placeholder
        : Image.network(
            urls[index],
            headers: cloudImageHeaders,
            cacheWidth: pixels,
            fit: fit,
            excludeFromSemantics: true,
            errorBuilder: (_, error, stack) => attempt(index + 1),
            frameBuilder: (context, child, frame, sync) =>
                artworkFrame(context, child, frame, sync, placeholder),
          );
    return attempt(0);
  }
}
