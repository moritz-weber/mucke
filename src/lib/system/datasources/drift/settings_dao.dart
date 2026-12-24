import 'package:drift/drift.dart';

import '../../../constants.dart';
import '../drift_database.dart';
import '../settings_data_source.dart';

part 'settings_dao.g.dart';

const SETTINGS_KEYS = [
  LISTENED_PERCENTAGE,
  SETTING_ALLOWED_EXTENSIONS,
  SETTING_PLAY_ALBUMS_IN_ORDER,
  SETTING_SWIPE_LEFT_TO_REMOVE,
  SETTING_SWIPE_RIGHT_TO_REMOVE,
];

@DriftAccessor(tables: [LibraryFolders, KeyValueEntries, BlockedFiles])
class SettingsDao extends DatabaseAccessor<MainDatabase>
    with _$SettingsDaoMixin
    implements SettingsDataSource {
  SettingsDao(MainDatabase attachedDatabase) : super(attachedDatabase);

  @override
  Stream<List<String>> get libraryFoldersStream =>
      select(libraryFolders).watch().map((value) => value.map((e) => e.path).toList());

  @override
  Future<void> removeLibraryFolder(String path) async {
    await (delete(libraryFolders)..where((tbl) => tbl.path.equals(path))).go();
  }

  @override
  Future<void> addLibraryFolder(String path) async {
    await into(libraryFolders).insert(LibraryFoldersCompanion(path: Value(path)));
  }

  @override
  Stream<String> get fileExtensionsStream =>
      (select(keyValueEntries)..where((tbl) => tbl.key.equals(SETTING_ALLOWED_EXTENSIONS)))
          .watchSingle()
          .map((event) => event.value);

  @override
  Future<void> setFileExtension(String extensions) async {
    print(extensions);
    await (update(keyValueEntries)..where((tbl) => tbl.key.equals(SETTING_ALLOWED_EXTENSIONS)))
        .write(KeyValueEntriesCompanion(value: Value(extensions)));
  }

  @override
  Stream<bool> get playAlbumsInOrderStream =>
      (select(keyValueEntries)..where((tbl) => tbl.key.equals(SETTING_PLAY_ALBUMS_IN_ORDER)))
          .watchSingle()
          .map((event) => event.value == 'true');

  @override
  Future<void> setPlayAlbumsInOrder(bool playInOrder) async {
    await (update(keyValueEntries)..where((tbl) => tbl.key.equals(SETTING_PLAY_ALBUMS_IN_ORDER)))
        .write(KeyValueEntriesCompanion(value: Value(playInOrder ? 'true' : 'false')));
  }

  @override
  Stream<int> get listenedPercentageStream =>
      (select(keyValueEntries)..where((tbl) => tbl.key.equals(LISTENED_PERCENTAGE)))
          .watchSingle()
          .map((event) => int.parse(event.value));

  @override
  Future<void> setListenedPercentage(int percentage) async {
    await (update(keyValueEntries)..where((tbl) => tbl.key.equals(LISTENED_PERCENTAGE)))
        .write(KeyValueEntriesCompanion(value: Value(percentage.toString())));
  }

  @override
  Stream<bool> get swipeLeftToRemoveStream => _watchEnabled(SETTING_SWIPE_LEFT_TO_REMOVE);

  @override
  Future<void> setSwipeLeftToRemove(bool enabled) =>
      _setEnabled(SETTING_SWIPE_LEFT_TO_REMOVE, enabled);

  @override
  Stream<bool> get swipeRightToRemoveStream => _watchEnabled(SETTING_SWIPE_RIGHT_TO_REMOVE);

  @override
  Future<void> setSwipeRightToRemove(bool enabled) =>
      _setEnabled(SETTING_SWIPE_RIGHT_TO_REMOVE, enabled);

  /// The setting is enabled until it is changed for the first time, so no migration is necessary.
  Stream<bool> _watchEnabled(String key) =>
      (select(keyValueEntries)..where((tbl) => tbl.key.equals(key)))
          .watchSingleOrNull()
          .map((event) => event?.value != 'false');

  Future<void> _setEnabled(String key, bool enabled) async {
    await into(keyValueEntries).insertOnConflictUpdate(
      KeyValueEntriesCompanion(key: Value(key), value: Value(enabled ? 'true' : 'false')),
    );
  }

  @override
  Future<Map<String, String>> getKeyValueSettings() async {
    final keyValEntries = await select(keyValueEntries).get();

    final result = <String, String>{};
    for (final kv in keyValEntries) {
      if (SETTINGS_KEYS.contains(kv.key)) {
        result[kv.key] = kv.value;
      }
    }

    return result;
  }

  @override
  Future<void> loadKeyValueSettings(Map<String, String> settings) async {
    for (final kv in settings.entries) {
      await (update(keyValueEntries)..where((tbl) => tbl.key.equals(kv.key)))
          .write(KeyValueEntriesCompanion(value: Value(kv.value)));
    }
  }

  @override
  Future<List<String>> getLibraryFolders() async {
    return select(libraryFolders).get().then((value) => value.map((e) => e.path).toList());
  }
}
