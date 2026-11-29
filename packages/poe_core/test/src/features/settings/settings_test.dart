import 'package:poe_core/poe_core.dart';
import 'package:poe_core/src/features/settings/data/dtos/app_settings_dto.dart';
import 'package:poe_core/src/features/settings/data/settings_mapper.dart';
import 'package:test/test.dart';

/// A [SettingsRepository] that keeps the settings in memory, or throws
/// [error] when set.
class _MemoryRepository implements SettingsRepository {
  AppSettings? saved;
  SettingsStorageException? error;

  @override
  Future<AppSettings> load() async {
    if (error case final error?) throw error;
    return saved ?? const AppSettings();
  }

  @override
  Future<void> save(AppSettings settings) async {
    if (error case final error?) throw error;
    saved = settings;
  }
}

/// A data source whose database fails.
class _BrokenDataSource implements SettingsLocalDataSource {
  const new();

  @override
  Future<String?> read(String key) async =>
      throw Exception('database is locked');

  @override
  Future<void> write(String key, String value) async =>
      throw Exception('database is locked');
}

void main() {
  group(AppSettings, () {
    test('defaults', () {
      const settings = AppSettings();

      expect(settings.league, isNull);
      expect(settings.listingStatus, ListingStatus.securable);
      expect(settings.rollFraction, 0.9);
      expect(settings.autoHideSeconds, 10);
      expect(settings.checkForUpdates, isTrue);
    });

    test('clamped keeps values inside their ranges', () {
      const wild = AppSettings(rollFraction: 3, autoHideSeconds: 0);
      expect(wild.clamped().rollFraction, AppSettings.maxRollFraction);
      expect(wild.clamped().autoHideSeconds, AppSettings.minAutoHideSeconds);

      const low = AppSettings(rollFraction: 0.1, autoHideSeconds: 900);
      expect(low.clamped().rollFraction, AppSettings.minRollFraction);
      expect(low.clamped().autoHideSeconds, AppSettings.maxAutoHideSeconds);

      const nan = AppSettings(rollFraction: double.nan);
      expect(nan.clamped().rollFraction, AppSettings.defaultRollFraction);
    });

    test('searchOptions carries the roll share and listing status', () {
      const settings = AppSettings(
        rollFraction: 0.8,
        listingStatus: ListingStatus.online,
      );

      expect(
        settings.searchOptions,
        const SearchOptions(
          rollFraction: 0.8,
          listingStatus: ListingStatus.online,
        ),
      );
    });
  });

  group('settings mapper', () {
    test('round-trips every field', () {
      const settings = AppSettings(
        league: 'Runes of Aldur',
        listingStatus: ListingStatus.available,
        rollFraction: 0.75,
        autoHideSeconds: 20,
        checkForUpdates: false,
      );

      expect(settingsFromDto(settingsToDto(settings)), settings);
    });

    test('missing and unknown values take their defaults', () {
      final settings = settingsFromDto(
        AppSettingsDto.fromJson(const {'listingStatus': 'teleported'}),
      );

      expect(settings, const AppSettings());
    });
  });

  group(SettingsRepositoryImpl, () {
    late CacheDatabase db;
    late SettingsRepositoryImpl repository;

    setUp(() {
      db = CacheDatabase.inMemory();
      repository = SettingsRepositoryImpl(SettingsLocalDataSource(db));
    });

    tearDown(() => db.close());

    test('loads the defaults when nothing is saved', () async {
      expect(await repository.load(), const AppSettings());
    });

    test('saves and loads the settings, replacing older ones', () async {
      await repository.save(const AppSettings(league: 'Standard'));
      const settings = AppSettings(
        league: 'Forbidden Rites',
        listingStatus: ListingStatus.any,
        rollFraction: 0.8,
        autoHideSeconds: 15,
      );
      await repository.save(settings);

      expect(await repository.load(), settings);
    });

    test('a damaged document loads as the defaults', () async {
      await SettingsLocalDataSource(db).write('app', '{not json');
      expect(await repository.load(), const AppSettings());

      await SettingsLocalDataSource(db).write('app', '[1, 2]');
      expect(await repository.load(), const AppSettings());

      await SettingsLocalDataSource(db).write('app', '{"rollFraction": "x"}');
      expect(await repository.load(), const AppSettings());
    });

    test('a storage failure is a SettingsStorageException', () async {
      const repository = SettingsRepositoryImpl(_BrokenDataSource());

      await expectLater(
        repository.load(),
        throwsA(isA<SettingsStorageException>()),
      );
      await expectLater(
        repository.save(const AppSettings()),
        throwsA(isA<SettingsStorageException>()),
      );
    });
  });

  group('use cases', () {
    late _MemoryRepository repository;

    setUp(() => repository = _MemoryRepository());

    test('LoadSettings returns clamped settings', () async {
      repository.saved = const AppSettings(autoHideSeconds: 1000);

      final settings = await LoadSettings(repository)();

      expect(settings.autoHideSeconds, AppSettings.maxAutoHideSeconds);
    });

    test('SaveSettings saves and returns the clamped settings', () async {
      final saved = await SaveSettings(repository)(
        const AppSettings(rollFraction: 2),
      );

      expect(saved.rollFraction, AppSettings.maxRollFraction);
      expect(repository.saved, saved);
    });

    test('storage failures reach the caller', () async {
      repository.error = const SettingsStorageException('disk full');

      await expectLater(
        LoadSettings(repository)(),
        throwsA(isA<SettingsStorageException>()),
      );
      await expectLater(
        SaveSettings(repository)(const AppSettings()),
        throwsA(isA<SettingsStorageException>()),
      );
    });
  });
}
