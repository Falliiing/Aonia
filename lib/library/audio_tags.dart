import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';

typedef AudioTags = ({
  String title,
  String artist,
  String album,
  String lyrics,
  Duration duration,
  Uint8List? cover,
});

const emptyTags = (
  title: '',
  artist: '',
  album: '',
  lyrics: '',
  duration: Duration.zero,
  cover: null,
);

Future<AudioTags> tagsFromFile(File file, {bool withCover = false}) {
  final path = file.path;
  return Isolate.run(() {
    try {
      final tags = readMetadata(File(path), getImage: withCover);
      final duration = tags.duration ?? Duration.zero;
      final images = tags.pictures.where(
        (picture) =>
            picture.bytes.isNotEmpty &&
            picture.bytes.length <= 8 * 1024 * 1024 &&
            picture.mimetype.toLowerCase().startsWith('image/'),
      );
      return (
        title: tags.title?.trim() ?? '',
        artist: tags.artist?.trim() ?? '',
        album: tags.album?.trim() ?? '',
        lyrics: tags.lyrics ?? '',
        duration: duration.isNegative ? Duration.zero : duration,
        cover:
            (images
                        .where(
                          (picture) =>
                              picture.pictureType == PictureType.coverFront,
                        )
                        .firstOrNull ??
                    images.firstOrNull)
                ?.bytes,
      );
    } on MetadataParserException {
      return emptyTags;
    } on NoMetadataParserException {
      return emptyTags;
    }
  });
}

Future<AudioTags> tagsFromBytes(Uint8List bytes) async {
  final root = await Directory.systemTemp.createTemp('aonia-tags-');
  try {
    final input = await File.fromUri(root.uri.resolve('audio'))
        .writeAsBytes(bytes);
    return await tagsFromFile(input);
  } finally {
    await root.delete(recursive: true);
  }
}
