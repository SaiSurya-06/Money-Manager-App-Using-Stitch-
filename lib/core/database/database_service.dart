import 'dart:async';

/// Central database interface for Money Manager V2.
///
/// Provides abstract transactional and query operations across all 18 tables
/// defined in the approved SQLite Schema v1.
abstract class DatabaseExecutor {
  Future<List<Map<String, Object?>>> rawQuery(String sql, [List<Object?>? arguments]);
  Future<int> rawInsert(String sql, [List<Object?>? arguments]);
  Future<int> rawUpdate(String sql, [List<Object?>? arguments]);
  Future<int> rawDelete(String sql, [List<Object?>? arguments]);
  Future<void> execute(String sql, [List<Object?>? arguments]);
}

/// Transaction callback contract.
typedef DatabaseTransactionCallback<T> = Future<T> Function(DatabaseExecutor txn);

/// Central database service abstraction.
abstract class AppDatabaseService implements DatabaseExecutor {
  bool get isOpen;
  int get version;
  Future<void> open({String? password});
  Future<void> close();
  Future<T> transaction<T>(DatabaseTransactionCallback<T> action);
}
