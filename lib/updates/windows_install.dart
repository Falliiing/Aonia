import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:flutter/services.dart';

const _rootFiles = {
  'aonia.exe',
  'aonia_updater.exe',
  'audioplayers_windows_plugin.dll',
  'file_selector_windows_plugin.dll',
  'flutter_windows.dll',
  'license',
  'third_party_notices.md',
  'msvcp140.dll',
  'vcruntime140.dll',
  'vcruntime140_1.dll',
  'native_assets.json',
};

void extractWindowsBundle(String zip, String directory) {
  final input = InputFileStream(zip);
  final seen = <String>{};
  final invalid = FormatException('Windows 安装包结构无效');
  try {
    final archive = ZipDecoder().decodeStream(input);
    if (archive.length > 4096) throw invalid;
    var expanded = 0;
    for (final entry in archive) {
      final name = entry.name.endsWith('/')
          ? entry.name.substring(0, entry.name.length - 1)
          : entry.name;
      final segments = name.split('/'), lower = name.toLowerCase();
      if (entry.isSymbolicLink ||
          !seen.add(lower) ||
          segments.any(
            (segment) =>
                !RegExp(r'^[A-Za-z0-9_. -]{1,160}$').hasMatch(segment) ||
                segment.endsWith('.') ||
                segment.endsWith(' ') ||
                RegExp(
                  r'^(con|prn|aux|nul|com[0-9]|lpt[0-9])(?:\.|$)',
                  caseSensitive: false,
                ).hasMatch(segment),
          ) ||
          !(_rootFiles.contains(lower) ||
              lower.startsWith('data/') ||
              lower == 'data' && entry.isDirectory)) {
        throw invalid;
      }
      if (!entry.isFile) continue;
      expanded += entry.size;
      if (entry.size < 0 || expanded > 512 * 1024 * 1024) throw invalid;
      final out = File([directory, ...segments].join(Platform.pathSeparator));
      out.parent.createSync(recursive: true);
      final stream = OutputFileStream(out.path);
      try {
        entry.writeContent(stream);
      } finally {
        stream.closeSync();
      }
      if (out.lengthSync() != entry.size) throw invalid;
    }
    if (!seen.containsAll({
      'aonia.exe',
      'aonia_updater.exe',
      'flutter_windows.dll',
      'data/app.so',
      'data/flutter_assets/assetmanifest.bin',
    })) {
      throw invalid;
    }
  } finally {
    input.closeSync();
  }
}

Future<void> applyWindowsUpdate(File zip, String version) async {
  final root = File(Platform.resolvedExecutable).parent;
  final stage = await root.createTemp('.aonia-update-');
  var handedOff = false;
  try {
    final payload = Directory.fromUri(stage.uri.resolve('payload/'));
    await Isolate.run(() => extractWindowsBundle(zip.path, payload.path));
    final helper = await File.fromUri(root.uri.resolve('aonia_updater.exe'))
        .copy(File.fromUri(stage.uri.resolve('bootstrap.exe')).path);
    await Process.start(
      helper.path,
      ['$pid', version],
      workingDirectory: stage.path,
      mode: ProcessStartMode.detached,
    );
    final ready = File.fromUri(stage.uri.resolve('ready'));
    for (var attempt = 0; attempt < 100 && !await ready.exists(); attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (!await ready.exists()) {
      throw const FileSystemException(
        'Updater could not verify the installation',
      );
    }
    await const MethodChannel('aonia/window').invokeMethod<void>('close');
    handedOff = true;
  } finally {
    if (!handedOff && stage.parent.path == root.path) {
      try {
        await stage.delete(recursive: true);
      } on FileSystemException {
        // The helper may still hold its executable; preserve the installation error.
      }
    }
  }
}
