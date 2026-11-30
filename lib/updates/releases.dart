import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../studio/storage.dart';

const appVersion = String.fromEnvironment(
  'FLUTTER_BUILD_NAME',
  defaultValue: '1.3.2',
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

enum UpdateStatus {
  idle,
  checking,
  current,
  available,
  access,
  limited,
  unavailable,
}

class ReleaseSource {
  ReleaseSource(this.client);
  final http.Client client;
  Future<StableVersion> latest([String? token]) async {
    final request = http.Request('GET', _latest)..followRedirects = false;
    request.headers.addAll({
      'Accept': 'application/vnd.github+json',
      'User-Agent': 'Aonia/$appVersion',
      if (token != null) 'Authorization': 'Bearer $token',
    });
    final response = await client
        .send(request)
        .timeout(const Duration(seconds: 8));
    final bytes = await response.stream.toBytes().timeout(
      const Duration(seconds: 8),
    );
    if (response.statusCode == 429 ||
        response.statusCode == 403 &&
            response.headers['x-ratelimit-remaining'] == '0') {
      throw UpdateStatus.limited;
    }
    if ([401, 403, 404].contains(response.statusCode)) {
      throw UpdateStatus.access;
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
}

abstract interface class UpdatePreferences {
  Future<DateTime?> mutedUntil();
  Future<void> muteUntil(DateTime? value);
  Future<String?> readAccess();
  Future<void> writeAccess(String? value);
}

class DeviceUpdatePreferences implements UpdatePreferences {
  DeviceUpdatePreferences({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;
  final Future<Directory> Function() _directory;
  Future<File> _file(String name) async =>
      File.fromUri((await _directory()).uri.resolve(name));
  @override
  Future<DateTime?> mutedUntil() async {
    final file = await _file('update-reminders.txt');
    return await file.exists()
        ? DateTime.tryParse((await file.readAsString()).trim())?.toUtc()
        : null;
  }

  @override
  Future<void> muteUntil(DateTime? value) async => AtomicStore(
    await _file('update-reminders.txt'),
  ).write(value == null ? null : utf8.encode(value.toUtc().toIso8601String()));
  @override
  Future<String?> readAccess() async {
    final file = await _file('release-access.sealed');
    if (!await file.exists()) return null;
    final clear = await SessionVault.channel.invokeMethod<Uint8List>(
      'open',
      await file.readAsBytes(),
    );
    if (clear == null) throw UpdateStatus.access;
    return utf8.decode(clear);
  }

  @override
  Future<void> writeAccess(String? value) async {
    final file = AtomicStore(await _file('release-access.sealed'));
    if (value == null) return file.write(null);
    final bytes = await SessionVault.channel.invokeMethod<Uint8List>(
      'seal',
      utf8.encode(value),
    );
    if (bytes == null) throw StateError('Secure storage unavailable');
    await file.write(bytes);
  }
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
  bool authorized = false, _closed = false, manualRequested = false;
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
      final token = await preferences.readAccess();
      authorized = token != null;
      latest = await source.latest(token);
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

  Future<void> setAccess(String? value) async {
    await _checking;
    await preferences.writeAccess(value);
    if (!_closed) await check();
  }

  @override
  void dispose() {
    _closed = true;
    source.client.close();
    super.dispose();
  }
}
