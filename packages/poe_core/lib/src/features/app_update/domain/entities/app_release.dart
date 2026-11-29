import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_release.freezed.dart';

/// A published version of the app, as its release page lists it.
@freezed
abstract class AppRelease with _$AppRelease {
  /// Creates the release.
  const factory({
    /// The version, such as `0.2.0`.
    required AppVersion version,

    /// The release page, for reading the notes or downloading by hand.
    required Uri pageUrl,

    /// The Windows installer, or null when the release has none.
    ReleaseAsset? installer,

    /// The release notes, as written on the release page.
    String? notes,
  }) = _AppRelease;
}

/// A file attached to a release.
@freezed
abstract class ReleaseAsset with _$ReleaseAsset {
  /// Creates the asset.
  const factory({
    /// The file name, such as `StashOfExile2-0.2.0-setup.exe`.
    required String name,

    /// Where the file is downloaded from.
    required Uri url,

    /// The file size, in bytes.
    required int size,

    /// The SHA-256 of the file, in lower-case hex, as the release lists it;
    /// null when it lists none.
    String? sha256,
  }) = _ReleaseAsset;
}

/// A version such as `0.2.0`, compared number by number. A pre-release such
/// as `0.2.0-beta.1` comes before `0.2.0`.
@freezed
abstract class AppVersion with _$AppVersion implements Comparable<AppVersion> {
  /// Creates the version.
  const factory({
    required int major,
    required int minor,
    required int patch,

    /// The pre-release label, such as `beta.1`; null for a release.
    String? preRelease,
  }) = _AppVersion;

  const new _();

  static final _pattern = RegExp(
    r'^v?(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?$',
  );

  /// Reads `0.2.0`, `v0.2.0` or `0.2.0-beta.1`; a build number after `+`
  /// is ignored. Returns null for anything else.
  static AppVersion? tryParse(String text) {
    final match = _pattern.firstMatch(text.trim().split('+').first);
    if (match == null) return null;
    return AppVersion(
      major: int.parse(match[1]!),
      minor: int.parse(match[2]!),
      patch: int.parse(match[3]!),
      preRelease: match[4],
    );
  }

  @override
  int compareTo(AppVersion other) {
    for (final (a, b) in [
      (major, other.major),
      (minor, other.minor),
      (patch, other.patch),
    ]) {
      if (a != b) return a.compareTo(b);
    }
    return switch ((preRelease, other.preRelease)) {
      (null, null) => 0,
      (null, _) => 1,
      (_, null) => -1,
      (final a?, final b?) => a.compareTo(b),
    };
  }

  /// Whether this version is newer than [other].
  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  @override
  String toString() =>
      '$major.$minor.$patch${preRelease == null ? '' : '-$preRelease'}';
}
