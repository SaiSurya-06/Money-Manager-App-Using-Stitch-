/// Typed database exceptions for controlled error handling and recovery.
sealed class DatabaseExceptionBase implements Exception {
  final String message;
  final Object? cause;
  const DatabaseExceptionBase(this.message, [this.cause]);

  @override
  String toString() => '$runtimeType: $message${cause != null ? ' ($cause)' : ''}';
}

/// Thrown when an existing encrypted database is found on disk,
/// but its encryption key is missing from secure storage.
/// Never silently deletes the database.
class DatabaseKeyMissingException extends DatabaseExceptionBase {
  const DatabaseKeyMissingException(super.message, [super.cause]);
}

/// Thrown when the database fails to decrypt with the provided key.
class DatabaseDecryptionException extends DatabaseExceptionBase {
  const DatabaseDecryptionException(super.message, [super.cause]);
}

/// Thrown when the database schema version is newer than supported (downgrade).
class UnsupportedSchemaVersionException extends DatabaseExceptionBase {
  final int foundVersion;
  final int maxSupportedVersion;
  const UnsupportedSchemaVersionException(
    this.foundVersion,
    this.maxSupportedVersion,
  ) : super('Unsupported schema version $foundVersion (max supported: $maxSupportedVersion)');
}

/// Thrown when a database integrity or foreign key check fails.
class DatabaseIntegrityException extends DatabaseExceptionBase {
  const DatabaseIntegrityException(super.message, [super.cause]);
}
