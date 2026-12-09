import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/constants.dart';
import '../core/platform_capabilities.dart';
import '../models/app_release.dart';
import 'storage_service.dart';

/// State of the update checker / downloader.
enum UpdateStatus {
  idle,
  checking,
  available,
  upToDate,
  downloading,
  paused,
  downloaded,
  error,
}

class UpdateException implements Exception {
  const UpdateException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Checks GitHub releases and downloads the asset for the current platform.
///
/// Downloads use HTTP Range requests and persist a checkpoint, so an
/// interrupted download can be resumed (even after an app restart).
class UpdateService {
  UpdateService(
    this._storage,
    this._capabilities, {
    http.Client? client,
    String? platformKey,
    this.onChanged,
  }) : _client = client ?? http.Client(),
       _platformKey = (platformKey ?? _capabilities.label).toLowerCase();

  final StorageService _storage;
  final PlatformCapabilities _capabilities;
  final String _platformKey;
  final http.Client _client;
  VoidCallback? onChanged;

  http.Client? _downloadClient;
  AppRelease? _latest;
  UpdateStatus _status = UpdateStatus.idle;
  String _error = '';
  DownloadCheckpoint? _checkpoint;
  int _received = 0;
  int _total = 0;
  bool _cancelled = false;

  AppRelease? get latest => _latest;
  UpdateStatus get status => _status;
  String get error => _error;
  DownloadCheckpoint? get checkpoint => _checkpoint;
  int get received => _received;
  int get total => _total;

  bool get isBusy =>
      _status == UpdateStatus.checking || _status == UpdateStatus.downloading;

  /// Whether a newer release was found.
  bool get hasUpdate =>
      _latest != null && compareVersions(_latest!.version, kAppVersion) > 0;

  void initialize() {
    _checkpoint = _storage.loadUpdateCheckpoint();
    if (_checkpoint != null) {
      _received = _checkpoint!.received;
      _total = _checkpoint!.total;
      _status = _total > 0 && _received >= _total
          ? UpdateStatus.downloaded
          : UpdateStatus.paused;
    }
    _emit();
  }

  void _emit() => onChanged?.call();

  void _set(UpdateStatus status, [String error = '']) {
    _status = status;
    _error = error;
    _emit();
  }

  /// Compare two dotted numeric versions. Missing segments count as zero.
  static int compareVersions(String a, String b) {
    final left = _numbers(a);
    final right = _numbers(b);
    final length = left.length > right.length ? left.length : right.length;
    for (var i = 0; i < length; i++) {
      final l = i < left.length ? left[i] : 0;
      final r = i < right.length ? right[i] : 0;
      if (l != r) return l < r ? -1 : 1;
    }
    return 0;
  }

  static List<int> _numbers(String version) {
    // Ignore build metadata and pre-release suffixes: `1.0.0+1` and
    // `1.0.0-beta.2` both compare on their 1.0.0 core.
    final core = version.split(RegExp(r'[+-]')).first;
    return RegExp(r'\d+')
        .allMatches(core)
        .map((m) => int.tryParse(m.group(0) ?? '') ?? 0)
        .toList(growable: false);
  }

  /// Pick the release asset matching the current platform.
  ReleaseAsset? selectAsset(AppRelease release) {
    final name = _platformKey;
    final rules = <String, List<String>>{
      'android': const <String>['.apk'],
      'ios': const <String>['ios-unsigned.zip'],
      'macos': const <String>['macos.zip'],
      'windows': const <String>['windows-x64.zip'],
      'linux': const <String>['linux-x64.tar.gz', 'linux.zip'],
      'web': const <String>['web.zip'],
    };
    final suffixes = rules[name];
    if (suffixes == null) return null;
    for (final suffix in suffixes) {
      for (final asset in release.assets) {
        if (asset.name.toLowerCase().endsWith(suffix)) return asset;
      }
    }
    // Fall back to the first asset that at least mentions the platform.
    for (final asset in release.assets) {
      if (asset.name.toLowerCase().contains(name)) return asset;
    }
    return null;
  }

  Future<AppRelease?> checkLatest() async {
    if (_status == UpdateStatus.checking) return _latest;
    _set(UpdateStatus.checking);
    try {
      final response = await _client.get(
        Uri.parse(kGitHubReleasesApi),
        headers: const <String, String>{
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'morning-brief-updater',
        },
      );
      if (response.statusCode != 200) {
        throw UpdateException('GitHub API ${response.statusCode}');
      }
      _latest = AppRelease.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
      await _storage.saveLastUpdateCheck(DateTime.now());
      final exists = selectAsset(_latest!) != null;
      if (!exists) {
        _set(UpdateStatus.error, 'noAssetForPlatform');
      } else {
        _set(hasUpdate ? UpdateStatus.available : UpdateStatus.upToDate);
      }
      return _latest;
    } on UpdateException catch (e) {
      _set(UpdateStatus.error, e.message);
      return null;
    } catch (e) {
      _set(UpdateStatus.error, '$e');
      return null;
    }
  }

  /// Start (or resume) the download for the current platform asset.
  Future<bool> download() async {
    final release = _latest;
    if (release == null) return false;
    final asset = selectAsset(release);
    if (asset == null) {
      _set(UpdateStatus.error, 'noAssetForPlatform');
      return false;
    }
    if (kIsWeb) {
      // Browsers cannot write to arbitrary paths; hand over to the browser.
      await openReleasePage();
      return false;
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final safeName = asset.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final file = File('${directory.path}${Platform.pathSeparator}$safeName');
      await _ensureParent(file);

      var offset = 0;
      final checkpoint = _checkpoint;
      if (checkpoint != null && checkpoint.matches(asset)) {
        final onDisk = file.existsSync() ? file.lengthSync() : 0;
        offset = onDisk < checkpoint.received ? onDisk : checkpoint.received;
      }
      final total = asset.size > 0 ? asset.size : offset;

      if (total > 0 && offset >= total) {
        _received = offset;
        _total = total;
        await _saveCheckpoint(asset, file.path, offset, total);
        _set(UpdateStatus.downloaded);
        return true;
      }

      _received = offset;
      _total = total;
      _cancelled = false;
      _set(UpdateStatus.downloading);

      final request = http.Request('GET', Uri.parse(asset.url))
        ..headers.addAll(<String, String>{
          'User-Agent': 'morning-brief-updater',
          if (offset > 0) 'Range': 'bytes=$offset-',
        });
      final client = http.Client();
      _downloadClient = client;
      final response = await client.send(request);
      if (response.statusCode != 200 &&
          response.statusCode != 206 &&
          response.statusCode != 416) {
        throw UpdateException('HTTP ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        // Server ignored Range: restart from scratch.
        offset = 0;
      }

      final remaining = response.contentLength ?? 0;
      final effectiveTotal = total > 0
          ? total
          : (response.statusCode == 206 ? offset + remaining : remaining);
      final sink = await file.open(mode: FileMode.writeOnly);
      await sink.setPosition(offset);
      var written = offset;
      try {
        await for (final chunk in response.stream) {
          await sink.writeFrom(chunk);
          written += chunk.length;
          _received = written;
          _total = effectiveTotal;
          _emit();
        }
      } finally {
        await sink.close();
      }

      client.close();
      if (identical(_downloadClient, client)) _downloadClient = null;
      await _saveCheckpoint(asset, file.path, written, effectiveTotal);
      if (_cancelled) {
        _set(UpdateStatus.paused);
        return false;
      }
      _received = written;
      _total = effectiveTotal;
      _set(UpdateStatus.downloaded);
      return true;
    } catch (e) {
      _downloadClient?.close();
      _downloadClient = null;
      if (_cancelled ||
          (_status == UpdateStatus.downloading && _received > 0)) {
        _set(UpdateStatus.paused, _cancelled ? '' : '$e');
      } else {
        _set(UpdateStatus.error, '$e');
      }
      return false;
    }
  }

  Future<void> _saveCheckpoint(
    ReleaseAsset asset,
    String path,
    int received,
    int total,
  ) async {
    _checkpoint = DownloadCheckpoint(
      assetName: asset.name,
      url: asset.url,
      path: path,
      received: received,
      total: total,
    );
    await _storage.saveUpdateCheckpoint(_checkpoint);
  }

  /// Stop an in-flight download but keep its checkpoint for later.
  void cancelDownload() {
    _cancelled = true;
    _downloadClient?.close();
    _downloadClient = null;
    if (_status == UpdateStatus.downloading) _set(UpdateStatus.paused);
  }

  /// Discard the partial file and start over on the next download.
  Future<void> resetDownload() async {
    cancelDownload();
    final checkpoint = _checkpoint;
    if (checkpoint != null) {
      try {
        final file = File(checkpoint.path);
        if (file.existsSync()) await file.delete();
      } catch (_) {
        // Ignore: the checkpoint is dropped either way.
      }
    }
    await _storage.saveUpdateCheckpoint(null);
    _checkpoint = null;
    _received = 0;
    _total = 0;
    _set(UpdateStatus.idle);
  }

  /// Open the downloaded archive / APK, or fall back to the release page.
  Future<void> openDownloaded() async {
    final checkpoint = _checkpoint;
    if (checkpoint == null) {
      await openReleasePage();
      return;
    }
    if (_capabilities.supportsInAppInstall) {
      await OpenFile.open(
        checkpoint.path,
        type: 'application/vnd.android.package-archive',
      );
      return;
    }
    if (_capabilities.isMobile || _capabilities.isWeb) {
      await openReleasePage();
      return;
    }
    await OpenFile.open(checkpoint.path);
  }

  Future<void> openReleasePage() async {
    final url =
        _latest?.htmlUrl ??
        'https://github.com/$kGitHubOwner/$kGitHubRepo/releases';
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  void dispose() {
    _downloadClient?.close();
    _downloadClient = null;
    _client.close();
  }
}

Future<void> _ensureParent(File file) async {
  final parent = file.parent;
  if (!parent.existsSync()) await parent.create(recursive: true);
}
