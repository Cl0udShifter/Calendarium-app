import 'dart:convert';
import 'dart:io';

import 'package:calendarium_app/core/calendarium_core.dart';
import 'package:calendarium_app/core/services/github_updater.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final class FakeVersionProvider implements AppVersionProvider {
  FakeVersionProvider(this.version);
  String version;

  @override
  Future<String> getCurrentVersion() async => version;
}

final class TempTestFileStore implements UpdateFileStore {
  TempTestFileStore(this.dir);
  final Directory dir;

  @override
  Future<File> createTempApkFile(String tagName) async {
    return File('${dir.path}${Platform.pathSeparator}test-$tagName.apk');
  }
}

final class FakeUpdateLauncher implements UpdatePlatformLauncher {
  ApkInstallResult nextInstallResult = ApkInstallResult.opened;
  final List<String> installedPaths = <String>[];
  final List<Uri> launchedUris = <Uri>[];
  final Map<String, bool> launchResultsByScheme = <String, bool>{};

  @override
  Future<ApkInstallResult> openApkInstaller(String filePath) async {
    installedPaths.add(filePath);
    return nextInstallResult;
  }

  @override
  Future<bool> launchExternalUri(Uri uri) async {
    launchedUris.add(uri);
    return launchResultsByScheme[uri.scheme] ?? true;
  }
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('calendarium_updater_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('compareSemVer compares major, minor and patch accurately', () {
    expect(GitHubUpdater.compareSemVer('0.2.0', '0.1.0'), greaterThan(0));
    expect(GitHubUpdater.compareSemVer('1.0.0', '0.9.9'), greaterThan(0));
    expect(GitHubUpdater.compareSemVer('0.1.0', '0.1.0+5'), 0);
    expect(GitHubUpdater.compareSemVer('0.1.0', '0.2.0'), lessThan(0));
    expect(GitHubUpdater.compareSemVer('invalid', '0.1.0'), isNull);
  });

  test('Android checkForUpdate, download, SHA-256 verify and install flow',
      () async {
    final fakeApkBytes = utf8.encode('fake-apk-binary-payload-v0.2.0');
    final expectedSha = sha256.convert(fakeApkBytes).toString();

    final mockClient = MockClient((http.Request req) async {
      if (req.url.path.endsWith('/releases/latest')) {
        return http.Response(
          jsonEncode(<String, Object?>{
            'tag_name': 'v0.2.0',
            'body': 'Correcoes e melhorias',
            'published_at': '2026-12-01T10:00:00Z',
            'html_url':
                'https://github.com/Cl0udShifter/Calendarium-app/releases/tag/v0.2.0',
            'assets': <Map<String, Object?>>[
              <String, Object?>{
                'name': 'calendarium-android-v0.2.0.apk',
                'size': fakeApkBytes.length,
                'browser_download_url':
                    'https://downloads.example.com/calendarium-android-v0.2.0.apk',
              },
              <String, Object?>{
                'name': 'checksums.sha256',
                'browser_download_url':
                    'https://downloads.example.com/checksums.sha256',
              },
            ],
          }),
          200,
        );
      }
      if (req.url.path.endsWith('/checksums.sha256')) {
        return http.Response(
          '$expectedSha  calendarium-android-v0.2.0.apk\n',
          200,
        );
      }
      if (req.url.path.endsWith('.apk')) {
        return http.Response.bytes(fakeApkBytes, 200);
      }
      return http.Response('not found', 404);
    });

    final launcher = FakeUpdateLauncher();
    final updater = GitHubUpdater(
      httpClient: mockClient,
      versionProvider: FakeVersionProvider('0.1.0'),
      fileStore: TempTestFileStore(tempDir),
      platformLauncher: launcher,
      platformOverride: UpdatePlatform.android,
    );
    addTearDown(updater.dispose);

    // Skipped tag returns Ok(null)
    final skipped = await updater.checkForUpdate(skippedReleaseTag: 'v0.2.0');
    expect(skipped.isOk, isTrue);
    expect(skipped.valueOrNull, isNull);

    // Ignoring skipped tag finds release
    final found = await updater.checkForUpdate(
      skippedReleaseTag: 'v0.2.0',
      ignoreSkippedTag: true,
    );
    expect(found.isOk, isTrue);
    final release = found.valueOrNull!;
    expect(release.tagName, 'v0.2.0');
    expect(release.channel, UpdateChannel.androidApk);
    expect(release.sha256, expectedSha);

    final installRes = await updater.startAndroidUpdate(release);
    expect(installRes.isOk, isTrue);
    expect(launcher.installedPaths.length, 1);
  });

  test('Android rejects corrupted APK with CHECKSUM_MISMATCH and deletes file',
      () async {
    final mockClient = MockClient((http.Request req) async {
      return http.Response.bytes(utf8.encode('tampered-bytes'), 200);
    });

    final launcher = FakeUpdateLauncher();
    final updater = GitHubUpdater(
      httpClient: mockClient,
      versionProvider: FakeVersionProvider('0.1.0'),
      fileStore: TempTestFileStore(tempDir),
      platformLauncher: launcher,
      platformOverride: UpdatePlatform.android,
    );
    addTearDown(updater.dispose);

    final release = ReleaseInfo(
      tagName: 'v0.2.0',
      versionName: '0.2.0',
      releaseNotes: '',
      publishedAtUtc: DateTime.utc(2026, 12, 1),
      channel: UpdateChannel.androidApk,
      downloadUrl: Uri.parse('https://downloads.example.com/app.apk'),
      sha256: '0' * 64,
    );

    final res = await updater.startAndroidUpdate(release);
    expect(res.failureOrNull?.code, CoreErrorCode.checksumMismatch);
    expect(launcher.installedPaths, isEmpty);
    expect(tempDir.listSync(), isEmpty);
  });

  test('handles GitHub rate limit 403 and iOS SideStore fallback', () async {
    final rateLimitedClient = MockClient(
      (_) async => http.Response('rate limit exceeded', 403),
    );
    final androidUpdater = GitHubUpdater(
      httpClient: rateLimitedClient,
      versionProvider: FakeVersionProvider('0.1.0'),
      platformOverride: UpdatePlatform.android,
    );
    addTearDown(androidUpdater.dispose);

    final rateRes = await androidUpdater.checkForUpdate();
    expect(rateRes.failureOrNull?.code, CoreErrorCode.githubRateLimited);

    final iosLauncher = FakeUpdateLauncher()
      ..launchResultsByScheme['sidestore'] = false
      ..launchResultsByScheme['https'] = true;
    final iosUpdater = GitHubUpdater(
      httpClient: MockClient((_) async => http.Response('{}', 200)),
      versionProvider: FakeVersionProvider('0.1.0'),
      platformLauncher: iosLauncher,
      platformOverride: UpdatePlatform.ios,
    );
    addTearDown(iosUpdater.dispose);

    final iosRelease = ReleaseInfo(
      tagName: 'v0.2.0',
      versionName: '0.2.0',
      releaseNotes: 'iOS build',
      publishedAtUtc: DateTime.utc(2026, 12, 1),
      channel: UpdateChannel.iosSideStore,
      downloadUrl: Uri.parse(
        'https://github.com/Cl0udShifter/Calendarium-app/releases/tag/v0.2.0',
      ),
      sideStoreSourceUrl: iosUpdater.sideStoreSourceUri,
    );

    final openRes = await iosUpdater.openIosSideStoreUpdate(iosRelease);
    expect(openRes.isOk, isTrue);
    expect(iosLauncher.launchedUris.length, 2);
    expect(iosLauncher.launchedUris[0].scheme, 'sidestore');
    expect(iosLauncher.launchedUris[1].scheme, 'https');
  });
}
