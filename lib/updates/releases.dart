import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../studio/storage.dart';

const appVersion = String.fromEnvironment(
  'FLUTTER_BUILD_NAME',
  defaultValue: '1.4.0',
);
const releasesPage = 'https://github.com/coferkim/Aonia/releases/latest';
final _latest = Uri.https(
  'api.github.com',
  '/repos/coferkim/Aonia/releases/latest',
);

class StableVersion implements Comparable<StableVersion> {
  const StableVersion(this.major, this.minor, this.patch);
  final int major, minor, patch;
  static StableVersion? parse(String value) {
    final match = RegExp(
      r'^v?(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})$',
    ).firstMatch(value);
    return match == null
        ? null
        : StableVersion(
            int.parse(match[1]!),
            int.parse(match[2]!),
            int.parse(match[3]!),
          );
  }

  @override
  int compareTo(StableVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    return minor != other.minor
        ? minor.compareTo(other.minor)
        : patch.compareTo(other.patch);
  }

  @override
  String toString() => '$major.$minor.$patch';
}

enum UpdateStatus { idle, checking, current, available, limited, unavailable }

class ReleaseSource {
  ReleaseSource(this.client);
  final http.Client client;
  Future<StableVersion> latest() async {
    final request = http.Request('GET', _latest)
      ..followRedirects = false
      ..headers['Accept'] = 'application/vnd.github+json'
      ..headers['User-Agent'] = 'Aonia/$appVersion';
    final response = await client
        .send(request)
        .timeout(const Duration(seconds: 8));
    final bytes = await response.stream.toBytes().timeout(
      const Duration(seconds: 8),
    );
    if (response.statusCode == 429 ||
        response.statusCode == 403 &&
            (response.headers['x-ratelimit-remaining'] == '0' ||
                response.headers.containsKey('retry-after'))) {
      return _publicTag();
    }
    if (response.statusCode != 200 || bytes.length > 1024 * 1024) {
      throw UpdateStatus.unavailable;
    }
    final body = jsonDecode(utf8.decode(bytes));
    if (body is! Map ||
        body['prerelease'] != false ||
        body['draft'] != false ||
        body['tag_name'] is! String) {
      throw UpdateStatus.unavailable;
    }
    return StableVersion.parse(body['tag_name']) ??
        (throw UpdateStatus.unavailable);
  }

  Future<StableVersion> _publicTag() async {
    final page = Uri.parse(releasesPage);
    final request = http.Request('HEAD', page)
      ..followRedirects = false
      ..headers['User-Agent'] = 'Aonia/$appVersion';
    final response = await client
        .send(request)
        .timeout(const Duration(seconds: 8));
    await response.stream.drain<void>().timeout(const Duration(seconds: 8));
    if (response.statusCode == 429 || response.statusCode == 403) {
      throw UpdateStatus.limited;
    }
    final location = response.headers['location'];
    if (location == null ||
        ![301, 302, 303, 307, 308].contains(response.statusCode)) {
      throw UpdateStatus.unavailable;
    }
    final target = page.resolve(location).toString();
    final prefix = page.resolve('tag/').toString();
    if (!target.startsWith(prefix)) throw UpdateStatus.unavailable;
    return StableVersion.parse(target.substring(prefix.length)) ??
        (throw UpdateStatus.unavailable);
  }
}

abstract interface class UpdatePreferences {
  Future<DateTime?> mutedUntil();
  Future<void> muteUntil(DateTime? value);
}

class DeviceUpdatePreferences implements UpdatePreferences {
  DeviceUpdatePreferences({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;
  final Future<Directory> Function() _directory;
  Future<void>? _migration;

  Future<void> _discardOldReleaseFiles(Directory directory) async {
    for (final name in ['release-access.sealed', 'release-access.sealed.new']) {
      final file = File.fromUri(directory.uri.resolve(name));
      try {
        if (await file.exists()) await file.delete();
      } on FileSystemException {
        continue;
      }
    }
  }

  @override
  Future<DateTime?> mutedUntil() async {
    final directory = await _directory();
    await (_migration ??= _discardOldReleaseFiles(directory));
    final file = File.fromUri(directory.uri.resolve('update-reminders.txt'));
    return await file.exists()
        ? DateTime.tryParse((await file.readAsString()).trim())?.toUtc()
        : null;
  }

  @override
  Future<void> muteUntil(DateTime? value) async => AtomicStore(
    File.fromUri((await _directory()).uri.resolve('update-reminders.txt')),
  ).write(value == null ? null : utf8.encode(value.toUtc().toIso8601String()));
}

class ReleaseUpdates extends ChangeNotifier {
  ReleaseUpdates({
    http.Client? client,
    UpdatePreferences? preferences,
    DateTime Function()? now,
    String version = appVersion,
  }) : source = ReleaseSource(client ?? http.Client()),
       preferences = preferences ?? DeviceUpdatePreferences(),
       now = now ?? DateTime.now,
       installed = StableVersion.parse(version)!;
  final ReleaseSource source;
  final UpdatePreferences preferences;
  final DateTime Function() now;
  final StableVersion installed;
  StableVersion? latest;
  DateTime? muteDeadline;
  UpdateStatus status = UpdateStatus.idle;
  bool _closed = false, manualRequested = false;
  bool get muted => muteDeadline?.isAfter(now().toUtc()) == true;
  Future<UpdateStatus>? _checking;
  Future<UpdateStatus> check({bool manual = false}) {
    if (manual) manualRequested = true;
    return _checking ??= _check().whenComplete(() => _checking = null);
  }

  Future<UpdateStatus> _check() async {
    status = UpdateStatus.checking;
    if (!_closed) notifyListeners();
    try {
      muteDeadline = await preferences.mutedUntil();
      latest = await source.latest();
      status = latest!.compareTo(installed) > 0
          ? UpdateStatus.available
          : UpdateStatus.current;
    } on UpdateStatus catch (failure) {
      status = failure;
    } catch (_) {
      status = UpdateStatus.unavailable;
    }
    if (!_closed) notifyListeners();
    return status;
  }

  Future<void> mute(bool value) async {
    final deadline = value ? now().toUtc().add(const Duration(days: 30)) : null;
    await preferences.muteUntil(deadline);
    muteDeadline = deadline;
    if (!_closed) notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    source.client.close();
    super.dispose();
  }
}
