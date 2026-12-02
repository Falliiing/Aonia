import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../studio/track.dart';
import 'design.dart';

class AlbumBackdrop extends StatefulWidget {
  const AlbumBackdrop({
    super.key,
    required this.art,
    this.path,
    this.panel = false,
  });

  final String? art, path;
  final bool panel;

  @override
  State<AlbumBackdrop> createState() => _AlbumBackdropState();
}

class _AlbumBackdropState extends State<AlbumBackdrop> {
  ImageStream? stream;
  ImageStreamListener? listener;
  (Color, Color)? light;
  int revision = 0;

  void resolve() {
    if (listener case final active?) {
      stream?.removeListener(active);
    }
    final request = ++revision;
    final thumbnail = cloudImageCandidates(cloudThumbnail(widget.art, 96))
        .firstOrNull;
    final ImageProvider<Object>? provider = widget.path != null
        ? FileImage(File(widget.path!))
        : thumbnail == null
        ? null
        : NetworkImage(thumbnail, headers: cloudImageHeaders);
    listener = null;
    stream = null;
    if (provider == null) {
      light = null;
      return;
    }
    stream = ResizeImage(
      provider,
      width: 48,
      height: 48,
      policy: ResizeImagePolicy.fit,
    ).resolve(createLocalImageConfiguration(context));
    listener = ImageStreamListener(
      (info, _) async {
        try {
          final image = info.image;
          final bytes = await image.toByteData(
            format: ui.ImageByteFormat.rawStraightRgba,
          );
          if (!mounted || request != revision || bytes == null) return;
          final pixels = bytes.buffer.asUint8List(
            bytes.offsetInBytes,
            bytes.lengthInBytes,
          );
          Color sample({required bool left}) {
            double red = 0, green = 0, blue = 0, total = 0;
            for (var y = 0; y < image.height; y += 2) {
              for (var x = 0; x < image.width; x += 2) {
                if ((x < image.width / 2) != left) continue;
                final index = (x + y * image.width) * 4;
                final color = Color.fromARGB(
                  255,
                  pixels[index],
                  pixels[index + 1],
                  pixels[index + 2],
                );
                final hsl = HSLColor.fromColor(color);
                final weight =
                    (pixels[index + 3] / 255) *
                    (.15 + hsl.saturation) *
                    (1 - (hsl.lightness - .51).abs());
                red += color.r * weight;
                green += color.g * weight;
                blue += color.b * weight;
                total += weight;
              }
            }
            if (total == 0) return const Color(0xff85828a);
            return Color.from(
              alpha: 1,
              red: red / total,
              green: green / total,
              blue: blue / total,
            );
          }

          setState(() => light = (sample(left: true), sample(left: false)));
        } finally {
          info.dispose();
        }
      },
      onError: (Object _, StackTrace? _) {
        if (mounted && request == revision && light != null) {
          setState(() => light = null);
        }
      },
    );
    stream!.addListener(listener!);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (stream == null) resolve();
  }

  @override
  void didUpdateWidget(AlbumBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.art != widget.art || oldWidget.path != widget.path) resolve();
  }

  @override
  void dispose() {
    if (listener case final active?) stream?.removeListener(active);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    if (colors.high) {
      return ColoredBox(color: widget.panel ? clear : colors.paper);
    }
    final first = light?.$1 ?? colors.accent;
    final second = light?.$2 ?? const Color(0xff8c9ca2);
    return RepaintBoundary(
      child: AnimatedContainer(
        duration: motionTime(context, 400),
        curve: stateEase,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(
                colors.paper,
                first,
                colors.dark ? .23 : .19,
              )!.withValues(alpha: widget.panel ? .70 : 1),
              Color.lerp(
                colors.paper,
                second,
                colors.dark ? .085 : .075,
              )!.withValues(alpha: widget.panel ? .21 : 1),
              Color.lerp(
                colors.paper,
                second,
                colors.dark ? .17 : .14,
              )!.withValues(alpha: widget.panel ? .53 : 1),
            ],
            stops: const [0, .61, 1],
          ),
        ),
      ),
    );
  }
}
