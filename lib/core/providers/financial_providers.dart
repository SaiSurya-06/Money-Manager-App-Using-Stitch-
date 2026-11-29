import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_manager/core/data/repositories/sqlite_financial_repository.dart';
import 'package:money_manager/core/database/database_service.dart';
import 'package:money_manager/core/database/sqlite_database_service.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/financial_engine/financial_engine.dart';
import 'package:money_manager/core/security/database_key_service.dart';
import 'package:money_manager/features/authentication/application/auth_notifier.dart';

/// Authoritative database service provider.
///
/// In production on Android/iOS, uses [SqliteDatabaseService] with SQLCipher AES-256
/// and Android Keystore-backed [DatabaseKeyService].
final databaseServiceProvider = Provider<AppDatabaseService>((ref) {
  final keyService = DatabaseKeyService(FlutterSecureStorageAdapter());
  return SqliteDatabaseService(keyService: keyService);
});

/// Authoritative persistent financial repository provider.
final financialRepositoryProvider = Provider<SqliteFinancialRepository>((ref) {
  final db = ref.watch(databaseServiceProvider);
  return SqliteFinancialRepository(db);
});

/// Active authorized profile ID.
final activeProfileIdProvider = Provider<String>((ref) {
  final auth = ref.watch(authStateProvider);
  return auth.activeProfile?.id ?? 'profile_primary';
});

/// Incremented after any committed database write to trigger reactive refreshes.
final financialRefreshTickProvider = StateProvider<int>((ref) => 0);

/// Active accounts for the authorized profile.
final accountsProvider = FutureProvider<List<AccountEntity>>((ref) async {
  ref.watch(financialRefreshTickProvider);
  final db = ref.watch(databaseServiceProvider);
  if (!db.isOpen) await db.open();
  final profileId = ref.watch(activeProfileIdProvider);
  final repo = ref.watch(financialRepositoryProvider);
  await repo.seedDefaultCategories(profileId);
  return repo.getAccounts(profileId, includeArchived: false);
});

/// Archived accounts for the authorized profile.
final archivedAccountsProvider = FutureProvider<List<AccountEntity>>((ref) async {
  ref.watch(financialRefreshTickProvider);
  final db = ref.watch(databaseServiceProvider);
  if (!db.isOpen) await db.open();
  final profileId = ref.watch(activeProfileIdProvider);
  final repo = ref.watch(financialRepositoryProvider);
  final all = await repo.getAccounts(profileId, includeArchived: true);
  return all.where((a) => a.isArchived).toList();
});

/// Categories for the authorized profile.
final categoriesProvider = FutureProvider<List<CategoryEntity>>((ref) async {
  ref.watch(financialRefreshTickProvider);
  final db = ref.watch(databaseServiceProvider);
  if (!db.isOpen) await db.open();
  final profileId = ref.watch(activeProfileIdProvider);
  final repo = ref.watch(financialRepositoryProvider);
  await repo.seedDefaultCategories(profileId);
  return repo.getCategories(profileId);
});

/// Active Ledger filter state.
final ledgerFilterProvider = StateProvider<LedgerFilter>((ref) {
  return const LedgerFilter();
});

/// Filtered Ledger transactions from SQLite.
final ledgerTransactionsProvider = FutureProvider<List<TransactionEntity>>((ref) async {
  ref.watch(financialRefreshTickProvider);
  final db = ref.watch(databaseServiceProvider);
  if (!db.isOpen) await db.open();
  final profileId = ref.watch(activeProfileIdProvider);
  final filter = ref.watch(ledgerFilterProvider);
  final repo = ref.watch(financialRepositoryProvider);
  return repo.queryTransactions(profileId, filter: filter);
});

/// Authoritative Financial Summary (Assets, Liabilities, Net Worth, Cash Flow).
final financialSummaryProvider = FutureProvider<FinancialSummary>((ref) async {
  ref.watch(financialRefreshTickProvider);
  final db = ref.watch(databaseServiceProvider);
  if (!db.isOpen) await db.open();
  final profileId = ref.watch(activeProfileIdProvider);
  final repo = ref.watch(financialRepositoryProvider);
  return repo.computeSummary(profileId);
});

/// Saved transaction templates.
final templatesProvider = FutureProvider<List<TransactionTemplateEntity>>((ref) async {
  ref.watch(financialRefreshTickProvider);
  final db = ref.watch(databaseServiceProvider);
  if (!db.isOpen) await db.open();
  final profileId = ref.watch(activeProfileIdProvider);
  final repo = ref.watch(financialRepositoryProvider);
  return repo.getTemplates(profileId);
});

/// Recurring transaction rules.
final recurringRulesProvider = FutureProvider<List<RecurringRuleEntity>>((ref) async {
  ref.watch(financialRefreshTickProvider);
  final db = ref.watch(databaseServiceProvider);
  if (!db.isOpen) await db.open();
  final profileId = ref.watch(activeProfileIdProvider);
  final repo = ref.watch(financialRepositoryProvider);
  return repo.getRecurringRules(profileId);
});
