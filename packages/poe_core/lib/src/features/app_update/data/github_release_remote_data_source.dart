import 'dart:io';

import 'package:dio/dio.dart';
import 'package:poe_core/src/features/app_update/data/dtos/github_release_dto.dart';
import 'package:poe_core/src/features/app_update/domain/update_exception.dart';
import 'package:poe_core/src/features/app_update/domain/update_repository.dart';

/// Creates the [Dio] client for the GitHub API. [userAgent] is required:
/// GitHub refuses requests without one.
Dio createGitHubDio({required String userAgent}) => Dio(
  BaseOptions(
    baseUrl: 'https://api.github.com',
    headers: {
      'User-Agent': userAgent,
      'Accept': 'application/vnd.github+json',
      'X-GitHub-Api-Version': '2022-11-28',
    },
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 30),
  ),
);

/// Reads the app's releases from GitHub and downloads their files.
///
/// Anonymous GitHub API requests are limited to 60 an hour per address; the
/// app makes one per start and per "Check now".
class GitHubReleaseRemoteDataSource {
  /// Creates the data source for the repository [repository], such as
  /// `pseudo-cop/StashOfExile2`.
  const new(this._dio, {required this.repository});

  /// The GitHub repository, as `owner/name`.
  final String repository;

  final Dio _dio;

  /// The latest release that is neither a draft nor a pre-release, or null
  /// when there is none (GitHub answers 404).
  Future<GitHubReleaseDto?> latestRelease() async {
    final Response<Map<String, dynamic>> response;
    try {
      response = await _dio.get<Map<String, dynamic>>(
        '/repos/$repository/releases/latest',
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      final status = error.response?.statusCode;
      throw UpdateCheckException(
        status == null
            ? 'GitHub unreachable: ${error.message}'
            : 'GitHub answered $status',
      );
    }
    final json = response.data;
    if (json == null) {
      throw const UpdateCheckException('GitHub sent an empty release');
    }
    try {
      return GitHubReleaseDto.fromJson(json);
    } on Object catch (error) {
      throw UpdateCheckException('Unexpected release JSON: $error');
    }
  }

  /// Downloads [url] to [path], reporting progress.
  ///
  /// Throws an [UpdateDownloadException] (`network` or `storage`).
  Future<void> download(
    Uri url,
    String path, {
    DownloadProgress? onProgress,
  }) async {
    try {
      await _dio.downloadUri(
        url,
        path,
        onReceiveProgress: onProgress,
        options: Options(receiveTimeout: const Duration(minutes: 5)),
      );
    } on DioException catch (error) {
      if (error.error case final FileSystemException fileError) {
        throw UpdateDownloadException(.storage, fileError.toString());
      }
      throw UpdateDownloadException(
        .network,
        'Download failed: ${error.response?.statusCode ?? error.message}',
      );
    } on FileSystemException catch (error) {
      throw UpdateDownloadException(.storage, error.toString());
    }
  }
}
