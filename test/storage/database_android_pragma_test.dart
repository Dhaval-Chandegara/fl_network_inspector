import 'package:fl_network_inspector/src/storage/database_manager.dart';
import 'package:flutter_test/flutter_test.dart';
// Needed at the lowest dependency bounds, where sqflite_ffi exports less.
// ignore: unnecessary_import
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Reproduces Android 12 and older, where `execute` rejects any statement that
/// returns a row. FFI accepts such statements, so it cannot catch this alone.
class _Android12Database implements Database {
  _Android12Database(this._inner);

  final Database _inner;

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) {
    if (RegExp(r'PRAGMA\s+journal_mode', caseSensitive: false).hasMatch(sql)) {
      throw StateError(
        'Queries can be performed using SQLiteDatabase query or rawQuery '
        'methods only.',
      );
    }
    return _inner.execute(sql, arguments);
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(String sql,
          [List<Object?>? arguments]) =>
      _inner.rawQuery(sql, arguments);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Android12Factory implements DatabaseFactory {
  @override
  Future<Database> openDatabase(String path, {OpenDatabaseOptions? options}) {
    return databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: options?.version,
        onConfigure: (db) async =>
            options?.onConfigure?.call(_Android12Database(db)),
        onCreate: options?.onCreate,
        onUpgrade: options?.onUpgrade,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(sqfliteFfiInit);

  test('opens on Android 12 and older, where PRAGMA rows break execute',
      () async {
    final manager = DatabaseManager(
      factory: _Android12Factory(),
      customPath: inMemoryDatabasePath,
    );

    final db = await manager.database;

    expect(db.isOpen, isTrue);
    await manager.close();
  });
}
