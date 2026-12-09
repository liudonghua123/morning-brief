import 'dart:convert';

import 'package:flutter/foundation.dart';

/// A downloadable file attached to a GitHub release.
@immutable
class ReleaseAsset {
  const ReleaseAsset({
    required this.name,
    required this.url,
    required this.size,
  });

  final String name;
  final String url;
  final int size;

  factory ReleaseAsset.fromJson(Map<String, dynamic> json) {
    return ReleaseAsset(
      name: json['name'] as String? ?? '',
      url: json['browser_download_url'] as String? ?? '',
      size: (json['size'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'url': url,
    'size': size,
  };
}

/// A GitHub release, reduced to what the updater needs.
@immutable
class AppRelease {
  const AppRelease({
    required this.tag,
    required this.name,
    required this.body,
    required this.htmlUrl,
    required this.publishedAt,
    required this.assets,
  });

  final String tag;
  final String name;
  final String body;
  final String htmlUrl;
  final DateTime publishedAt;
  final List<ReleaseAsset> assets;

  /// Tag without a leading `v`, e.g. `v1.2.0` -> `1.2.0`.
  String get version => tag.startsWith('v') ? tag.substring(1) : tag;

  factory AppRelease.fromJson(Map<String, dynamic> json) {
    final rawAssets = json['assets'] as List<dynamic>? ?? const <dynamic>[];
    return AppRelease(
      tag: json['tag_name'] as String? ?? '',
      name: json['name'] as String? ?? '',
      body: json['body'] as String? ?? '',
      htmlUrl: json['html_url'] as String? ?? '',
      publishedAt:
          DateTime.tryParse(json['published_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      assets: rawAssets
          .map(
            (e) => ReleaseAsset.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'tag_name': tag,
    'name': name,
    'body': body,
    'html_url': htmlUrl,
    'published_at': publishedAt.toIso8601String(),
    'assets': assets.map((e) => e.toJson()).toList(growable: false),
  };

  @override
  String toString() => jsonEncode(toJson());
}

/// Enough state to resume an interrupted download, even after a restart.
@immutable
class DownloadCheckpoint {
  const DownloadCheckpoint({
    required this.assetName,
    required this.url,
    required this.path,
    required this.received,
    required this.total,
  });

  final String assetName;
  final String url;
  final String path;
  final int received;
  final int total;

  bool matches(ReleaseAsset asset) =>
      assetName == asset.name && url == asset.url;

  factory DownloadCheckpoint.fromJson(Map<String, dynamic> json) {
    return DownloadCheckpoint(
      assetName: json['assetName'] as String? ?? '',
      url: json['url'] as String? ?? '',
      path: json['path'] as String? ?? '',
      received: (json['received'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'assetName': assetName,
    'url': url,
    'path': path,
    'received': received,
    'total': total,
  };
}
