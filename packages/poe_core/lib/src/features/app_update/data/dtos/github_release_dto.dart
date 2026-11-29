import 'package:json_annotation/json_annotation.dart';

part 'github_release_dto.g.dart';

/// A release from `GET /repos/{owner}/{repo}/releases/latest` on the GitHub
/// API (only the fields the app reads).
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class GitHubReleaseDto {
  /// Creates the DTO.
  const new({
    required this.tagName,
    required this.htmlUrl,
    this.body,
    this.draft = false,
    this.prerelease = false,
    this.assets = const [],
  });

  /// Parses the release JSON.
  factory fromJson(Map<String, dynamic> json) =>
      _$GitHubReleaseDtoFromJson(json);

  /// The tag, such as `v0.1.0`.
  final String tagName;

  /// The release page.
  final String htmlUrl;

  /// The release notes (Markdown).
  final String? body;

  /// Whether the release is a draft.
  final bool draft;

  /// Whether the release is marked as a pre-release.
  final bool prerelease;

  /// The attached files.
  final List<GitHubAssetDto> assets;
}

/// A file attached to a GitHub release.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class GitHubAssetDto {
  /// Creates the DTO.
  const new({
    required this.name,
    required this.size,
    required this.browserDownloadUrl,
    this.digest,
    this.state,
  });

  /// Parses the asset JSON.
  factory fromJson(Map<String, dynamic> json) => _$GitHubAssetDtoFromJson(json);

  /// The file name.
  final String name;

  /// The size in bytes.
  final int size;

  /// The download link.
  final String browserDownloadUrl;

  /// The checksum, such as `sha256:ffc1…`.
  final String? digest;

  /// `uploaded` once the file is complete.
  final String? state;
}
