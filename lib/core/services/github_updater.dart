import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/enums.dart';
import '../domain/failures.dart';
import '../domain/models.dart';
import '../domain/result.dart';

enum UpdatePlatform { android, ios, other }

abstract interface class AppVersionProvider {
  Future<String> getCurrentVersion();
}

final class PackageInfoVersionProvider implements AppVersionProvider {
  @override
  Future<String> getCurrentVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }
}

abstract interface class UpdateFileStore {
  Future<File> createTempApkFile(String tagName);
}

final class TempDirectoryUpdateFileStore implements UpdateFileStore {
  @override
  Future<File> createTempApkFile(String tagName) async {
    final dir = await getTemporaryDirectory();
    final safeTag = tagName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return File('${dir.path}${Platform.pathSeparator}calendarium-$safeTag.apk');
  }
}

enum ApkInstallResult { opened, permissionDenied, failed }

abstract interface class UpdatePlatformLauncher {
  Future<ApkInstallResult> openApkInstaller(String filePath);
  Future<bool> launchExternalUri(Uri uri);
}

final class DefaultUpdatePlatformLauncher implements UpdatePlatformLauncher {
  @override
  Future<ApkInstallResult> openApkInstaller(String filePath) async {
    final result = await OpenFilex.open(
      filePath,
      type: 'application/vnd.android.package-archive',
    );
    return switch (result.type) {
      ResultType.done => ApkInstallResult.opened,
      ResultType.permissionDenied => ApkInstallResult.permissionDenied,
      _ => ApkInstallResult.failed,
    };
  }

  @override
  Future<bool> launchExternalUri(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

final class GitHubUpdater {
  GitHubUpdater({
    http.Client? httpClient,
    AppVersionProvider? versionProvider,
    UpdateFileStore? fileStore,
    UpdatePlatformLauncher? platformLauncher,
    UpdatePlatform? platformOverride,
    this.owner = 'Cl0udShifter',
    this.repo = 'Calendarium-app',
  })  : _httpClient = httpClient ?? http.Client(),
        _ownsHttpClient = httpClient == null,
        _versionProvider = versionProvider ?? PackageInfoVersionProvider(),
        _fileStore = fileStore ?? TempDirectoryUpdateFileStore(),
        _platformLauncher = platformLauncher ?? DefaultUpdatePlatformLauncher(),
        _platformOverride = platformOverride;

  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final AppVersionProvider _versionProvider;
  final UpdateFileStore _fileStore;
  final UpdatePlatformLauncher _platformLauncher;
  final UpdatePlatform? _platformOverride;
  final String owner;
  final String repo;

  final StreamController<UpdateProgress> _progressController =
      StreamController<UpdateProgress>.broadcast();
  UpdateProgress _latestProgress = UpdateProgress.idle;

  Stream<UpdateProgress> watchProgress() async* {
    yield _latestProgress;
    yield* _progressController.stream;
  }

  UpdatePlatform get _platform {
    if (_platformOverride != null) return _platformOverride;
    if (Platform.isAndroid) return UpdatePlatform.android;
    if (Platform.isIOS) return UpdatePlatform.ios;
    return UpdatePlatform.other;
  }

  Uri get latestReleaseApiUri =>
      Uri.https('api.github.com', '/repos/$owner/$repo/releases/latest');

  Uri get sideStoreSourceUri => Uri.parse(
        'sidestore://source?url='
        'https://raw.githubusercontent.com/$owner/$repo/main/docs/sidestore-source.json',
      );

  Uri get releasesWebUri => Uri.https('github.com', '/$owner/$repo/releases');

  void _emit(UpdateProgress progress) {
    _latestProgress = progress;
    if (!_progressController.isClosed) {
      _progressController.add(progress);
    }
  }

  Future<Result<ReleaseInfo?, CoreFailure>> checkForUpdate({
    String? skippedReleaseTag,
    bool ignoreSkippedTag = false,
  }) async {
    final platform = _platform;
    if (platform == UpdatePlatform.other) {
      const failure = UpdateFailure(
        code: CoreErrorCode.unsupportedPlatform,
        message: 'Atualizacoes in-app disponiveis apenas para Android e iOS.',
      );
      _emit(
          const UpdateProgress(status: UpdateStatus.failed, failure: failure));
      return const Err(failure);
    }

    _emit(const UpdateProgress(status: UpdateStatus.checking));

    final currentVersion = await _versionProvider.getCurrentVersion();
    final http.Response response;
    try {
      response = await _httpClient.get(
        latestReleaseApiUri,
        headers: <String, String>{
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'calendarium_app/$currentVersion',
        },
      );
    } on Exception {
      const failure = UpdateFailure(
        code: CoreErrorCode.networkUnavailable,
        message: 'Nao foi possivel conectar ao GitHub para verificar versoes.',
      );
      _emit(
          const UpdateProgress(status: UpdateStatus.failed, failure: failure));
      return const Err(failure);
    }

    if (response.statusCode == 403 || response.statusCode == 429) {
      const failure = UpdateFailure(
        code: CoreErrorCode.githubRateLimited,
        message: 'Limite de requisicoes do GitHub atingido. Tente mais tarde.',
      );
      _emit(
          const UpdateProgress(status: UpdateStatus.failed, failure: failure));
      return const Err(failure);
    }

    if (response.statusCode == 404) {
      _emit(const UpdateProgress(status: UpdateStatus.upToDate));
      return const Ok(null);
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final failure = UpdateFailure(
        code: CoreErrorCode.networkUnavailable,
        message: 'Resposta inesperada do GitHub (HTTP ${response.statusCode}).',
      );
      _emit(UpdateProgress(status: UpdateStatus.failed, failure: failure));
      return Err(failure);
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      const failure = UpdateFailure(
        code: CoreErrorCode.networkUnavailable,
        message: 'Resposta JSON invalida recebida do GitHub.',
      );
      _emit(
          const UpdateProgress(status: UpdateStatus.failed, failure: failure));
      return const Err(failure);
    }

    if (decoded is! Map<String, Object?>) {
      const failure = UpdateFailure(
        code: CoreErrorCode.networkUnavailable,
        message: 'Formato de release invalido recebido do GitHub.',
      );
      _emit(
          const UpdateProgress(status: UpdateStatus.failed, failure: failure));
      return const Err(failure);
    }

    final tagName = decoded['tag_name'];
    if (tagName is! String || !tagName.startsWith('v')) {
      const failure = UpdateFailure(
        code: CoreErrorCode.assetNotFound,
        message: 'Tag de release invalida no GitHub.',
      );
      _emit(
          const UpdateProgress(status: UpdateStatus.failed, failure: failure));
      return const Err(failure);
    }

    final remoteVersion = tagName.substring(1);
    final semverComparison = compareSemVer(remoteVersion, currentVersion);
    if (semverComparison == null || semverComparison <= 0) {
      _emit(const UpdateProgress(status: UpdateStatus.upToDate));
      return const Ok(null);
    }

    if (!ignoreSkippedTag && skippedReleaseTag == tagName) {
      _emit(const UpdateProgress(status: UpdateStatus.upToDate));
      return const Ok(null);
    }

    final releaseNotes = (decoded['body'] as String?)?.trim() ?? '';
    final publishedRaw = decoded['published_at'] as String?;
    final publishedAtUtc =
        (publishedRaw != null ? DateTime.tryParse(publishedRaw) : null)
                ?.toUtc() ??
            DateTime.now().toUtc();
    final htmlUrlRaw = decoded['html_url'] as String?;
    final htmlUrl =
        htmlUrlRaw != null ? Uri.tryParse(htmlUrlRaw) : releasesWebUri;

    final assetsRaw = decoded['assets'];
    final assets = <Map<String, Object?>>[];
    if (assetsRaw is List<Object?>) {
      for (final item in assetsRaw) {
        if (item is Map<String, Object?>) assets.add(item);
      }
    }

    final expectedApkName = 'calendarium-android-$tagName.apk';
    final expectedIpaName = 'calendarium-ios-$tagName-unsigned.ipa';

    final checksumsAsset = _findAsset(assets, 'checksums.sha256');
    String? sha256Value;

    if (platform == UpdatePlatform.android) {
      final apkAsset = _findAsset(assets, expectedApkName);
      if (apkAsset == null) {
        const failure = UpdateFailure(
          code: CoreErrorCode.assetNotFound,
          message: 'Arquivo APK nao encontrado na release mais recente.',
        );
        _emit(
          const UpdateProgress(status: UpdateStatus.failed, failure: failure),
        );
        return const Err(failure);
      }

      final downloadRaw = apkAsset['browser_download_url'] as String?;
      final downloadUrl =
          downloadRaw != null ? Uri.tryParse(downloadRaw) : null;
      if (downloadUrl == null) {
        const failure = UpdateFailure(
          code: CoreErrorCode.assetNotFound,
          message: 'URL de download do APK invalida.',
        );
        _emit(
          const UpdateProgress(status: UpdateStatus.failed, failure: failure),
        );
        return const Err(failure);
      }

      if (checksumsAsset != null) {
        final checksumUrlRaw =
            checksumsAsset['browser_download_url'] as String?;
        final checksumUrl =
            checksumUrlRaw != null ? Uri.tryParse(checksumUrlRaw) : null;
        if (checksumUrl != null) {
          sha256Value = await _fetchExpectedSha256(
            checksumUrl,
            expectedApkName,
            currentVersion,
          );
        }
      }

      final release = ReleaseInfo(
        tagName: tagName,
        versionName: remoteVersion,
        releaseNotes: releaseNotes,
        publishedAtUtc: publishedAtUtc,
        channel: UpdateChannel.androidApk,
        downloadUrl: downloadUrl,
        assetSizeBytes: apkAsset['size'] as int?,
        sha256: sha256Value,
      );
      _emit(
        UpdateProgress(
          status: UpdateStatus.updateAvailable,
          totalBytes: release.assetSizeBytes,
          release: release,
        ),
      );
      return Ok(release);
    }

    // iOS channel: SideStore/AltStore source JSON + fallback to Release page
    final ipaAsset = _findAsset(assets, expectedIpaName);
    final release = ReleaseInfo(
      tagName: tagName,
      versionName: remoteVersion,
      releaseNotes: releaseNotes,
      publishedAtUtc: publishedAtUtc,
      channel: UpdateChannel.iosSideStore,
      downloadUrl: htmlUrl ?? releasesWebUri,
      assetSizeBytes: ipaAsset?['size'] as int?,
      sideStoreSourceUrl: sideStoreSourceUri,
    );
    _emit(
      UpdateProgress(
        status: UpdateStatus.updateAvailable,
        totalBytes: release.assetSizeBytes,
        release: release,
      ),
    );
    return Ok(release);
  }

  Future<Result<void, CoreFailure>> startAndroidUpdate(
    ReleaseInfo release,
  ) async {
    if (_platform != UpdatePlatform.android ||
        release.channel != UpdateChannel.androidApk) {
      const failure = UpdateFailure(
        code: CoreErrorCode.unsupportedPlatform,
        message: 'Instalacao direta de APK e suportada apenas no Android.',
      );
      _emit(
          const UpdateProgress(status: UpdateStatus.failed, failure: failure));
      return const Err(failure);
    }

    final expectedSha = release.sha256?.trim().toLowerCase();
    if (expectedSha == null || expectedSha.isEmpty) {
      const failure = UpdateFailure(
        code: CoreErrorCode.checksumMismatch,
        message: 'Checksum SHA-256 obrigatorio ausente para validar o APK.',
      );
      _emit(
        UpdateProgress(
          status: UpdateStatus.failed,
          release: release,
          failure: failure,
        ),
      );
      return const Err(failure);
    }

    final file = await _fileStore.createTempApkFile(release.tagName);
    IOSink? sink;
    try {
      final request = http.Request('GET', release.downloadUrl);
      final streamed = await _httpClient.send(request);
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        final failure = UpdateFailure(
          code: CoreErrorCode.networkUnavailable,
          message: 'Falha ao baixar APK (HTTP ${streamed.statusCode}).',
        );
        _emit(
          UpdateProgress(
            status: UpdateStatus.failed,
            release: release,
            failure: failure,
          ),
        );
        return Err(failure);
      }

      final totalBytes = streamed.contentLength ?? release.assetSizeBytes;
      var bytesReceived = 0;

      sink = file.openWrite();
      final digestSink = _DigestAccumulator();
      final hashInput = sha256.startChunkedConversion(digestSink);

      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        hashInput.add(chunk);
        bytesReceived += chunk.length;
        _emit(
          UpdateProgress(
            status: UpdateStatus.downloading,
            bytesReceived: bytesReceived,
            totalBytes: totalBytes,
            release: release,
          ),
        );
      }

      await sink.flush();
      await sink.close();
      sink = null;
      hashInput.close();

      final actualSha = digestSink.digest.toString().toLowerCase();
      if (actualSha != expectedSha) {
        if (file.existsSync()) {
          await file.delete();
        }
        const failure = UpdateFailure(
          code: CoreErrorCode.checksumMismatch,
          message: 'Falha na verificacao de integridade SHA-256 do APK.',
        );
        _emit(
          UpdateProgress(
            status: UpdateStatus.failed,
            release: release,
            failure: failure,
          ),
        );
        return const Err(failure);
      }

      _emit(
        UpdateProgress(
          status: UpdateStatus.readyToInstall,
          bytesReceived: bytesReceived,
          totalBytes: totalBytes ?? bytesReceived,
          localFilePath: file.path,
          release: release,
        ),
      );

      final installResult = await _platformLauncher.openApkInstaller(file.path);
      switch (installResult) {
        case ApkInstallResult.opened:
          return const Ok(null);
        case ApkInstallResult.permissionDenied:
          const failure = UpdateFailure(
            code: CoreErrorCode.installPermissionDenied,
            message: 'Permissao para instalar pacotes desconhecidos negada.',
          );
          _emit(
            UpdateProgress(
              status: UpdateStatus.failed,
              localFilePath: file.path,
              release: release,
              failure: failure,
            ),
          );
          return const Err(failure);
        case ApkInstallResult.failed:
          const failure = UpdateFailure(
            code: CoreErrorCode.assetNotFound,
            message: 'Nao foi possivel abrir o instalador do APK.',
          );
          _emit(
            UpdateProgress(
              status: UpdateStatus.failed,
              localFilePath: file.path,
              release: release,
              failure: failure,
            ),
          );
          return const Err(failure);
      }
    } on Exception {
      await sink?.close();
      if (file.existsSync()) {
        try {
          await file.delete();
        } on FileSystemException {
          // Ignore cleanup errors on already-failed download.
        }
      }
      const failure = UpdateFailure(
        code: CoreErrorCode.networkUnavailable,
        message: 'Erro de rede durante o download da atualizacao.',
      );
      _emit(
        UpdateProgress(
          status: UpdateStatus.failed,
          release: release,
          failure: failure,
        ),
      );
      return const Err(failure);
    }
  }

  Future<Result<void, CoreFailure>> openIosSideStoreUpdate(
    ReleaseInfo release,
  ) async {
    if (_platform != UpdatePlatform.ios) {
      const failure = UpdateFailure(
        code: CoreErrorCode.unsupportedPlatform,
        message: 'Atualizacao via SideStore disponivel apenas no iOS.',
      );
      _emit(
          const UpdateProgress(status: UpdateStatus.failed, failure: failure));
      return const Err(failure);
    }

    _emit(
      UpdateProgress(
        status: UpdateStatus.requiresExternalStore,
        release: release,
      ),
    );

    final primaryUri = release.sideStoreSourceUrl ?? sideStoreSourceUri;
    final openedPrimary = await _platformLauncher.launchExternalUri(primaryUri);
    if (openedPrimary) {
      return const Ok(null);
    }

    final openedFallback =
        await _platformLauncher.launchExternalUri(release.downloadUrl);
    if (openedFallback) {
      return const Ok(null);
    }

    const failure = UpdateFailure(
      code: CoreErrorCode.networkUnavailable,
      message: 'Nao foi possivel abrir o SideStore ou a pagina da release.',
    );
    _emit(
      UpdateProgress(
        status: UpdateStatus.failed,
        release: release,
        failure: failure,
      ),
    );
    return const Err(failure);
  }

  Future<void> dispose() async {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
    await _progressController.close();
  }

  static int? compareSemVer(String a, String b) {
    final parsedA = _parseSemVer(a);
    final parsedB = _parseSemVer(b);
    if (parsedA == null || parsedB == null) return null;
    for (var i = 0; i < 3; i++) {
      final diff = parsedA[i].compareTo(parsedB[i]);
      if (diff != 0) return diff;
    }
    return 0;
  }

  static List<int>? _parseSemVer(String raw) {
    final cleaned = raw.trim().split('+').first.split('-').first;
    final parts = cleaned.split('.');
    if (parts.length != 3) return null;
    final major = int.tryParse(parts[0]);
    final minor = int.tryParse(parts[1]);
    final patch = int.tryParse(parts[2]);
    if (major == null || minor == null || patch == null) return null;
    if (major < 0 || minor < 0 || patch < 0) return null;
    return <int>[major, minor, patch];
  }

  static String? parseChecksumLine(String content, String targetFileName) {
    for (final rawLine in const LineSplitter().convert(content)) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final parts = line.split(RegExp(r'\s+'));
      if (parts.length < 2) continue;
      final hash = parts[0].toLowerCase();
      final name = parts.sublist(1).join(' ').replaceFirst(RegExp(r'^\*'), '');
      if (name == targetFileName && RegExp(r'^[a-f0-9]{64}$').hasMatch(hash)) {
        return hash;
      }
    }
    return null;
  }

  Map<String, Object?>? _findAsset(
    List<Map<String, Object?>> assets,
    String name,
  ) {
    for (final asset in assets) {
      if (asset['name'] == name) return asset;
    }
    return null;
  }

  Future<String?> _fetchExpectedSha256(
    Uri checksumUrl,
    String assetName,
    String currentVersion,
  ) async {
    try {
      final resp = await _httpClient.get(
        checksumUrl,
        headers: <String, String>{
          'User-Agent': 'calendarium_app/$currentVersion',
        },
      );
      if (resp.statusCode < 200 || resp.statusCode >= 300) return null;
      return parseChecksumLine(resp.body, assetName);
    } on Exception {
      return null;
    }
  }
}

final class _DigestAccumulator implements Sink<Digest> {
  Digest? _digest;

  Digest get digest => _digest!;

  @override
  void add(Digest data) {
    _digest = data;
  }

  @override
  void close() {}
}
