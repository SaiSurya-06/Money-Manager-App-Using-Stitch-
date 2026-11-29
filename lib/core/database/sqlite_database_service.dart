import 'dart:async';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;
import 'package:sqflite_sqlcipher/sqflite.dart' as sqlcipher;
import 'package:money_manager/core/database/database_exceptions.dart';
import 'package:money_manager/core/database/database_service.dart';
import 'package:money_manager/core/database/schema_v1.dart';
import 'package:money_manager/core/security/database_key_service.dart';

/// Real persistent SQLite / SQLCipher implementation of [AppDatabaseService].
///
/// - On Android/iOS: uses `sqflite_sqlcipher` with AES-256 encryption key managed by [DatabaseKeyService].
/// - On Desktop/Test (`useFfiForTesting == true`): uses `sqflite_common_ffi` for real SQLite execution,
///   constraint enforcement (`PRAGMA foreign_keys = ON`), and file persistence tests.
class SqliteDatabaseService implements AppDatabaseService {
  SqliteDatabaseService({
    DatabaseKeyService? keyService,
    this.databasePathOverride,
    this.useFfi = false,
  }) : _keyService = keyService;

  final DatabaseKeyService? _keyService;
  final String? databasePathOverride;
  final bool useFfi;

  sqlcipher.Database? _db;
  Completer<void>? _openingCompleter;

  @override
  bool get isOpen => _db != null && _db!.isOpen;

  @override
  int get version => SchemaV1.version;

  Future<String> _resolveDbPath() async {
    if (databasePathOverride != null) return databasePathOverride!;
    final dir = await getApplicationDocumentsDirectory();
    return p.join(dir.path, 'money_manager_v2_encrypted.db');
  }

  @override
  Future<void> open({String? password}) async {
    if (isOpen) return;
    if (_openingCompleter != null) {
      return _openingCompleter!.future;
    }

    _openingCompleter = Completer<void>();
    try {
      final dbPath = await _resolveDbPath();
      final isInMemory = dbPath == ':memory:';
      final fileExists = !isInMemory && File(dbPath).existsSync();

      if (useFfi) {
        ffi.sqfliteFfiInit();
        final factory = ffi.databaseFactoryFfi;
        final db = await factory.openDatabase(
          dbPath,
          options: ffi.OpenDatabaseOptions(
            version: SchemaV1.version,
            onConfigure: (db) async {
              await db.execute('PRAGMA foreign_keys = ON;');
            },
            onCreate: (db, version) async {
              for (final sql in SchemaV1.createTablesSql) {
                await db.execute(sql);
              }
              for (final idx in SchemaV1.createIndexesSql) {
                await db.execute(idx);
              }
            },
            onDowngrade: (db, oldVersion, newVersion) async {
              throw UnsupportedSchemaVersionException(oldVersion, newVersion);
            },
          ),
        );
        _db = _FfiDatabaseWrapper(db);
      } else {
        final effectiveKey = password ??
            await _keyService!.getOrCreateDatabaseKey(databaseFileExists: fileExists);

        try {
          _db = await sqlcipher.openDatabase(
            dbPath,
            password: effectiveKey,
            version: SchemaV1.version,
            onConfigure: (db) async {
              await db.execute('PRAGMA foreign_keys = ON;');
            },
            onCreate: (db, version) async {
              for (final sql in SchemaV1.createTablesSql) {
                await db.execute(sql);
              }
              for (final idx in SchemaV1.createIndexesSql) {
                await db.execute(idx);
              }
            },
            onDowngrade: (db, oldVersion, newVersion) async {
              throw UnsupportedSchemaVersionException(oldVersion, newVersion);
            },
          );
        } catch (e) {
          if (e is UnsupportedSchemaVersionException) rethrow;
          throw DatabaseDecryptionException(
            'Failed to open encrypted SQLite database. Verify key or file integrity.',
            e,
          );
        }
      }

      // Verify foreign keys and basic integrity
      final fkRows = await _db!.rawQuery('PRAGMA foreign_keys;');
      if (fkRows.isEmpty || fkRows.first.values.first != 1) {
        throw const DatabaseIntegrityException('PRAGMA foreign_keys failed to enable');
      }

      _openingCompleter!.complete();
    } catch (e) {
      _openingCompleter!.completeError(e);
      rethrow;
    } finally {
      _openingCompleter = null;
    }
  }

  @override
  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
  }

  sqlcipher.Database get _requireDb {
    if (!isOpen) throw StateError('Database is not open. Call open() first.');
    return _db!;
  }

  @override
  Future<T> transaction<T>(DatabaseTransactionCallback<T> action) {
    return _requireDb.transaction((txn) => action(_SqfliteTxnExecutor(txn)));
  }

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) =>
      _requireDb.execute(sql, arguments);

  @override
  Future<int> rawInsert(String sql, [List<Object?>? arguments]) =>
      _requireDb.rawInsert(sql, arguments);

  @override
  Future<int> rawUpdate(String sql, [List<Object?>? arguments]) =>
      _requireDb.rawUpdate(sql, arguments);

  @override
  Future<int> rawDelete(String sql, [List<Object?>? arguments]) =>
      _requireDb.rawDelete(sql, arguments);

  @override
  Future<List<Map<String, Object?>>> rawQuery(String sql, [List<Object?>? arguments]) =>
      _requireDb.rawQuery(sql, arguments);
}

class _SqfliteTxnExecutor implements DatabaseExecutor {
  final sqlcipher.Transaction _txn;
  _SqfliteTxnExecutor(this._txn);

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) =>
      _txn.execute(sql, arguments);

  @override
  Future<int> rawDelete(String sql, [List<Object?>? arguments]) =>
      _txn.rawDelete(sql, arguments);

  @override
  Future<int> rawInsert(String sql, [List<Object?>? arguments]) =>
      _txn.rawInsert(sql, arguments);

  @override
  Future<List<Map<String, Object?>>> rawQuery(String sql, [List<Object?>? arguments]) =>
      _txn.rawQuery(sql, arguments);

  @override
  Future<int> rawUpdate(String sql, [List<Object?>? arguments]) =>
      _txn.rawUpdate(sql, arguments);
}

/// Adapts `sqflite_common_ffi` Database to `sqlcipher.Database` interface for unified usage.
class _FfiDatabaseWrapper implements sqlcipher.Database {
  final ffi.Database _inner;
  _FfiDatabaseWrapper(this._inner);

  @override
  bool get isOpen => _inner.isOpen;

  @override
  String get path => _inner.path;

  @override
  Future<void> close() => _inner.close();

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) =>
      _inner.execute(sql, arguments);

  @override
  Future<int> rawInsert(String sql, [List<Object?>? arguments]) =>
      _inner.rawInsert(sql, arguments);

  @override
  Future<int> rawUpdate(String sql, [List<Object?>? arguments]) =>
      _inner.rawUpdate(sql, arguments);

  @override
  Future<int> rawDelete(String sql, [List<Object?>? arguments]) =>
      _inner.rawDelete(sql, arguments);

  @override
  Future<List<Map<String, Object?>>> rawQuery(String sql, [List<Object?>? arguments]) =>
      _inner.rawQuery(sql, arguments);

  @override
  Future<T> transaction<T>(Future<T> Function(sqlcipher.Transaction txn) action, {bool? exclusive}) {
    return _inner.transaction((ffiTxn) => action(_FfiTxnWrapper(ffiTxn)), exclusive: exclusive);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FfiTxnWrapper implements sqlcipher.Transaction {
  final ffi.Transaction _inner;
  _FfiTxnWrapper(this._inner);

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) =>
      _inner.execute(sql, arguments);

  @override
  Future<int> rawInsert(String sql, [List<Object?>? arguments]) =>
      _inner.rawInsert(sql, arguments);

  @override
  Future<int> rawUpdate(String sql, [List<Object?>? arguments]) =>
      _inner.rawUpdate(sql, arguments);

  @override
  Future<int> rawDelete(String sql, [List<Object?>? arguments]) =>
      _inner.rawDelete(sql, arguments);

  @override
  Future<List<Map<String, Object?>>> rawQuery(String sql, [List<Object?>? arguments]) =>
      _inner.rawQuery(sql, arguments);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
