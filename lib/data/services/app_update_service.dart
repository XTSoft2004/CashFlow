import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/data/services/app_settings_storage.dart';

class AppVersion implements Comparable<AppVersion> {
  const AppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.build,
  });

  final int major;
  final int minor;
  final int patch;
  final int? build;

  static AppVersion? tryParse(String raw) {
    var cleaned = raw.trim();
    if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
      cleaned = cleaned.substring(1);
    }
    if (cleaned.isEmpty) return null;

    int? build;
    final plusIdx = cleaned.indexOf('+');
    if (plusIdx != -1) {
      build = int.tryParse(cleaned.substring(plusIdx + 1).trim());
      cleaned = cleaned.substring(0, plusIdx).trim();
    }

    // Strip pre-release suffix like -beta.1 if present for numeric comparison.
    final dashIdx = cleaned.indexOf('-');
    if (dashIdx != -1) {
      cleaned = cleaned.substring(0, dashIdx).trim();
    }

    final parts = cleaned.split('.');
    if (parts.isEmpty) return null;
    final major = int.tryParse(parts[0]);
    if (major == null) return null;
    final minor = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    final patch = parts.length > 2 ? (int.tryParse(parts[2]) ?? 0) : 0;
    return AppVersion(major: major, minor: minor, patch: patch, build: build);
  }

  String get semanticLabel => '$major.$minor.$patch';

  String get displayLabel =>
      build != null ? 'v$major.$minor.$patch+$build' : 'v$major.$minor.$patch';

  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);
    if (build != null && other.build != null) {
      return build!.compareTo(other.build!);
    }
    return 0;
  }

  @override
  bool operator ==(Object other) =>
      other is AppVersion &&
      major == other.major &&
      minor == other.minor &&
      patch == other.patch &&
      build == other.build;

  @override
  int get hashCode => Object.hash(major, minor, patch, build);
}

class AppReleaseInfo {
  const AppReleaseInfo({
    required this.tagName,
    required this.version,
    required this.title,
    required this.releaseNotes,
    required this.htmlUrl,
    this.publishedAt,
    this.apkDownloadUrl,
    this.apkFileName,
    this.apkSizeBytes,
    this.hasSchemaWarning = false,
    this.schemaWarningDetail,
  });

  final String tagName;
  final AppVersion version;
  final String title;
  final String releaseNotes;
  final String htmlUrl;
  final DateTime? publishedAt;
  final String? apkDownloadUrl;
  final String? apkFileName;
  final int? apkSizeBytes;
  final bool hasSchemaWarning;
  final String? schemaWarningDetail;

  static AppReleaseInfo? fromGitHubJson(Map<String, dynamic> json) {
    final tagName = (json['tag_name'] as String?)?.trim() ?? '';
    final version = AppVersion.tryParse(tagName);
    if (version == null) return null;

    final title = ((json['name'] as String?)?.trim().isNotEmpty ?? false)
        ? (json['name'] as String).trim()
        : tagName;
    final body = (json['body'] as String?)?.trim() ?? '';
    final htmlUrl =
        (json['html_url'] as String?)?.trim() ??
        'https://github.com/XTSoft2004/CashFlow/releases';
    final publishedRaw = json['published_at'] as String?;
    final publishedAt = publishedRaw != null
        ? DateTime.tryParse(publishedRaw)
        : null;

    String? apkUrl;
    String? apkName;
    int? apkSize;
    final assets = json['assets'];
    if (assets is List) {
      final apkAssets = <Map<String, dynamic>>[];
      for (final item in assets) {
        if (item is Map<String, dynamic>) {
          final name = (item['name'] as String?) ?? '';
          if (name.toLowerCase().endsWith('.apk')) {
            apkAssets.add(item);
          }
        }
      }
      if (apkAssets.isNotEmpty) {
        final preferred = apkAssets.firstWhere(
          (a) {
            final n = ((a['name'] as String?) ?? '').toLowerCase();
            return n.contains('release') ||
                n.contains('universal') ||
                n.contains('arm64');
          },
          orElse: () => apkAssets.first,
        );
        apkUrl = preferred['browser_download_url'] as String?;
        apkName = preferred['name'] as String?;
        apkSize = (preferred['size'] as num?)?.toInt();
      }
    }

    final schemaMeta = _detectSchemaWarning(body);

    return AppReleaseInfo(
      tagName: tagName,
      version: version,
      title: title,
      releaseNotes: body,
      htmlUrl: htmlUrl,
      publishedAt: publishedAt,
      apkDownloadUrl: apkUrl,
      apkFileName: apkName,
      apkSizeBytes: apkSize,
      hasSchemaWarning: schemaMeta.$1,
      schemaWarningDetail: schemaMeta.$2,
    );
  }

  static (bool, String?) _detectSchemaWarning(String body) {
    // 1. Explicit machine-readable metadata comment:
    // <!-- cashflow-meta: {"breaking": true, "warning": "..."} -->
    final metaRegex = RegExp(
      r'<!--\s*cashflow-meta:\s*(\{.*?\})\s*-->',
      dotAll: true,
    );
    final match = metaRegex.firstMatch(body);
    if (match != null) {
      try {
        final parsed = jsonDecode(match.group(1)!);
        if (parsed is Map<String, dynamic>) {
          final breaking = parsed['breaking'] == true;
          final schemaVer = (parsed['schema_version'] as num?)?.toInt();
          final warning = parsed['warning'] as String?;
          if (breaking || schemaVer != null) {
            return (
              true,
              warning ??
                  'Phiên bản này có thay đổi cấu trúc dữ liệu. Ứng dụng sẽ tự động sao lưu trước khi cập nhật.',
            );
          }
        }
      } catch (_) {}
    }

    // 2. Heuristic keyword detection in release notes.
    final lower = body.toLowerCase();
    const keywords = [
      '[breaking]',
      'breaking change',
      'schema',
      'migration',
      'cơ sở dữ liệu',
      'cấu trúc dữ liệu',
    ];
    for (final kw in keywords) {
      if (lower.contains(kw)) {
        return (
          true,
          'Phiên bản này có thay đổi về dữ liệu. Bạn nên giữ bật tùy chọn sao lưu tự động trước khi cài đặt.',
        );
      }
    }
    return (false, null);
  }
}

class CurrentAppInfo {
  const CurrentAppInfo({
    required this.version,
    required this.packageName,
    this.cacheDir,
    this.filesDir,
  });

  final AppVersion version;
  final String packageName;
  final String? cacheDir;
  final String? filesDir;
}

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.currentInfo,
    required this.latestRelease,
    required this.hasUpdate,
    required this.wasSkipped,
  });

  final CurrentAppInfo currentInfo;
  final AppReleaseInfo? latestRelease;
  final bool hasUpdate;
  final bool wasSkipped;
}

class AppUpdateService {
  AppUpdateService({
    this._settingsStorage,
    HttpClient Function()? httpClientFactory,
  }) : _httpClientFactory = httpClientFactory ?? HttpClient.new;

  static const _channel = MethodChannel('com.xtsoft.cashflow/notifications');
  static const _skippedVersionKey = 'skipped_update_version';
  static const _latestReleaseUrl =
      'https://api.github.com/repos/XTSoft2004/CashFlow/releases/latest';
  static const _releasesListUrl =
      'https://api.github.com/repos/XTSoft2004/CashFlow/releases?per_page=1';

  final AppSettingsStorage? _settingsStorage;
  final HttpClient Function() _httpClientFactory;

  Future<CurrentAppInfo> getCurrentAppInfo() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final raw = await _channel.invokeMapMethod<String, dynamic>('getAppInfo');
        if (raw != null) {
          final versionName = (raw['versionName'] as String?) ?? '1.0.7';
          final versionCode = (raw['versionCode'] as num?)?.toInt();
          final parsed =
              AppVersion.tryParse(versionName) ??
              const AppVersion(major: 1, minor: 0, patch: 7);
          return CurrentAppInfo(
            version: AppVersion(
              major: parsed.major,
              minor: parsed.minor,
              patch: parsed.patch,
              build: parsed.build ?? versionCode,
            ),
            packageName:
                (raw['packageName'] as String?) ?? 'com.xtsoft.cashflow',
            cacheDir: raw['cacheDir'] as String?,
            filesDir: raw['filesDir'] as String?,
          );
        }
      } on MissingPluginException {
        // Fallback for tests / non-Android hosts.
      }
    }
    return const CurrentAppInfo(
      version: AppVersion(major: 1, minor: 0, patch: 7, build: 7),
      packageName: 'com.xtsoft.cashflow',
    );
  }

  Future<Result<UpdateCheckResult, Exception>> checkForUpdate({
    bool ignoreSkipped = false,
  }) async {
    try {
      final currentInfo = await getCurrentAppInfo();
      final release = await _fetchLatestRelease();
      if (release == null) {
        return Ok(
          UpdateCheckResult(
            currentInfo: currentInfo,
            latestRelease: null,
            hasUpdate: false,
            wasSkipped: false,
          ),
        );
      }

      final isNewer = release.version.isNewerThan(currentInfo.version);
      final skippedTag = await _settingsStorage?.loadValue(_skippedVersionKey);
      final wasSkipped =
          !ignoreSkipped &&
          skippedTag != null &&
          skippedTag.trim() == release.tagName;

      return Ok(
        UpdateCheckResult(
          currentInfo: currentInfo,
          latestRelease: release,
          hasUpdate: isNewer && !wasSkipped,
          wasSkipped: isNewer && wasSkipped,
        ),
      );
    } catch (e) {
      return Err(Exception('Không thể kiểm tra cập nhật: $e'));
    }
  }

  Future<void> skipVersion(String tagName) async {
    await _settingsStorage?.save(_skippedVersionKey, tagName.trim());
  }

  Future<void> clearSkippedVersion() async {
    await _settingsStorage?.save(_skippedVersionKey, '');
  }

  Future<Result<String, Exception>> downloadApk(
    AppReleaseInfo release, {
    void Function(int receivedBytes, int totalBytes)? onProgress,
  }) async {
    final downloadUrl = release.apkDownloadUrl;
    if (downloadUrl == null || downloadUrl.isEmpty) {
      return Err(
        Exception('Phiên bản ${release.tagName} chưa có tệp cài đặt (APK).'),
      );
    }

    final client = _httpClientFactory();
    client.connectionTimeout = const Duration(seconds: 20);
    try {
      final currentInfo = await getCurrentAppInfo();
      final baseCacheDir =
          currentInfo.cacheDir ?? Directory.systemTemp.path;
      final updatesDir = Directory(p.join(baseCacheDir, 'updates'));
      if (!await updatesDir.exists()) {
        await updatesDir.create(recursive: true);
      }

      final fileName = (release.apkFileName?.isNotEmpty ?? false)
          ? release.apkFileName!
          : 'CashFlow-${release.tagName}.apk';
      final targetPath = p.join(updatesDir.path, fileName);
      final partPath = '$targetPath.part';
      final partFile = File(partPath);
      if (await partFile.exists()) {
        await partFile.delete();
      }

      final request = await client.getUrl(Uri.parse(downloadUrl));
      request.headers.set(HttpHeaders.userAgentHeader, 'CashFlow-App');
      request.followRedirects = true;
      final response = await request.close();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return Err(
          Exception('Tải bản cập nhật thất bại (mã lỗi ${response.statusCode}).'),
        );
      }

      final totalBytes = response.contentLength > 0
          ? response.contentLength
          : (release.apkSizeBytes ?? 0);
      var receivedBytes = 0;

      final sink = partFile.openWrite();
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          receivedBytes += chunk.length;
          onProgress?.call(receivedBytes, totalBytes);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      final targetFile = File(targetPath);
      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      await partFile.rename(targetPath);
      return Ok(targetPath);
    } catch (e) {
      return Err(Exception('Lỗi khi tải bản cập nhật: $e'));
    } finally {
      client.close(force: true);
    }
  }

  Future<bool> canInstallPackages() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _channel.invokeMethod<bool>('canInstallPackages') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> openInstallPackagesSettings() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<bool>('openInstallPackagesSettings');
    } on MissingPluginException {
      // Ignore missing plugin on unsupported platforms or tests.
    }
  }

  Future<bool> installApk(String filePath) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _channel.invokeMethod<bool>('installApk', {
            'filePath': filePath,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<AppReleaseInfo?> _fetchLatestRelease() async {
    final latestJson = await _getJson(_latestReleaseUrl);
    if (latestJson is Map<String, dynamic>) {
      return AppReleaseInfo.fromGitHubJson(latestJson);
    }

    // Fallback: if no non-prerelease "latest" exists, check the newest release.
    final listJson = await _getJson(_releasesListUrl);
    if (listJson is List && listJson.isNotEmpty && listJson.first is Map) {
      return AppReleaseInfo.fromGitHubJson(
        Map<String, dynamic>.from(listJson.first as Map),
      );
    }
    return null;
  }

  Future<Object?> _getJson(String url) async {
    final client = _httpClientFactory();
    client.connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(Uri.parse(url));
      request.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      request.headers.set(HttpHeaders.userAgentHeader, 'CashFlow-App');
      final response = await request.close().timeout(const Duration(seconds: 12));
      if (response.statusCode == 404) {
        return null;
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('GitHub API HTTP ${response.statusCode}');
      }
      final body = await response.transform(utf8.decoder).join();
      return jsonDecode(body);
    } finally {
      client.close(force: true);
    }
  }
}
