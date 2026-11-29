import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/export/ledger_pdf_exporter.dart';
import 'package:money_manager/core/providers/financial_providers.dart';
import 'package:money_manager/features/authentication/application/auth_notifier.dart';
import 'package:money_manager/features/transactions/presentation/screens/log_transaction_screen.dart';
import 'package:money_manager/features/transactions/presentation/screens/recurring_rules_screen.dart';
import 'package:money_manager/features/transactions/presentation/screens/templates_screen.dart';
import 'package:money_manager/features/transactions/presentation/screens/transaction_detail_screen.dart';
import 'package:money_manager/shared/widgets/app_card.dart';
import 'package:money_manager/shared/widgets/app_category_chip.dart';
import 'package:money_manager/shared/widgets/app_confirmation_dialog.dart';
import 'package:money_manager/shared/widgets/app_currency_text.dart';
import 'package:money_manager/shared/widgets/app_state_views.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class LedgerScreen extends ConsumerStatefulWidget {
  const LedgerScreen({super.key});

  @override
  ConsumerState<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends ConsumerState<LedgerScreen> {
  final Set<String> _selectedIds = {};
  bool get _bulkMode => _selectedIds.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filter = ref.watch(ledgerFilterProvider);
    final txnsAsync = ref.watch(ledgerTransactionsProvider);
    final summaryAsync = ref.watch(financialSummaryProvider);
    final accounts = ref.watch(accountsProvider).valueOrNull ?? [];
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];

    final accountNames = {for (final a in accounts) a.id: a.name};
    final categoryNames = {for (final c in categories) c.id: c.name};

    return Scaffold(
      appBar: AppBar(
        title: Text(_bulkMode ? '${_selectedIds.length} Selected' : 'Ledger'),
        actions: _bulkMode
            ? [
                IconButton(
                  tooltip: 'Bulk Delete',
                  icon: const Icon(Icons.delete_outline, color: AppColors.expenseRed),
                  onPressed: () async {
                    final confirmed = await AppConfirmationDialog.show(
                      context: context,
                      title: 'Delete ${_selectedIds.length} Transactions?',
                      message: 'All selected entries will be atomically reversed and deleted.',
                      confirmLabel: 'Delete All',
                      isDestructive: true,
                    );
                    if (confirmed) {
                      final profileId = ref.read(activeProfileIdProvider);
                      final repo = ref.read(financialRepositoryProvider);
                      await repo.bulkDeleteTransactions(profileId, _selectedIds.toList());
                      setState(() => _selectedIds.clear());
                      ref.read(financialRefreshTickProvider.notifier).state++;
                    }
                  },
                ),
                IconButton(
                  tooltip: 'Clear Selection',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _selectedIds.clear()),
                ),
              ]
            : [
                IconButton(
                  tooltip: 'Templates',
                  icon: const Icon(Icons.bookmark_border),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TemplatesScreen()),
                  ),
                ),
                IconButton(
                  tooltip: 'Recurring',
                  icon: const Icon(Icons.repeat_rounded),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RecurringRulesScreen()),
                  ),
                ),
                IconButton(
                  tooltip: 'Export PDF',
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  onPressed: () => _exportPdf(
                    context,
                    txnsAsync.valueOrNull ?? [],
                    accountNames,
                    categoryNames,
                    filter,
                  ),
                ),
              ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGold,
        foregroundColor: AppColors.onPrimaryDark,
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const LogTransactionScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Transaction'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
              child: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Search transactions...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: filter.hasActiveFilters
                          ? IconButton(
                              icon: const Icon(Icons.filter_alt_off),
                              onPressed: () => ref.read(ledgerFilterProvider.notifier).state =
                                  const LedgerFilter(),
                            )
                          : IconButton(
                              icon: const Icon(Icons.tune),
                              onPressed: () => _showFilterSheet(context, accounts, categories),
                            ),
                    ),
                    onChanged: (q) {
                      ref.read(ledgerFilterProvider.notifier).state =
                          filter.copyWith(searchQuery: q);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        AppCategoryChip(
                          label: 'All',
                          isSelected: filter.type == null,
                          onTap: () => ref.read(ledgerFilterProvider.notifier).state =
                              filter.copyWith(clearType: true),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        AppCategoryChip(
                          label: 'Income',
                          isSelected: filter.type == TransactionType.income,
                          onTap: () => ref.read(ledgerFilterProvider.notifier).state =
                              filter.copyWith(type: TransactionType.income),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        AppCategoryChip(
                          label: 'Expense',
                          isSelected: filter.type == TransactionType.expense,
                          onTap: () => ref.read(ledgerFilterProvider.notifier).state =
                              filter.copyWith(type: TransactionType.expense),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        AppCategoryChip(
                          label: 'Transfer',
                          isSelected: filter.type == TransactionType.transfer,
                          onTap: () => ref.read(ledgerFilterProvider.notifier).state =
                              filter.copyWith(type: TransactionType.transfer),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  summaryAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                    data: (summary) => AppCard(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Income', style: theme.textTheme.labelSmall),
                              AppCurrencyText(
                                paise: summary.totalIncome.paise,
                                style: theme.textTheme.titleMedium?.copyWith(color: AppColors.incomeGreen),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Expenses', style: theme.textTheme.labelSmall),
                              AppCurrencyText(
                                paise: summary.totalExpenses.paise,
                                style: theme.textTheme.titleMedium?.copyWith(color: AppColors.expenseRed),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: txnsAsync.when(
                loading: () => const AppLoadingView(message: 'Loading ledger...'),
                error: (e, _) => AppErrorView(
                  errorMessage: 'Failed to load ledger: $e',
                  onRetry: () => ref.read(financialRefreshTickProvider.notifier).state++,
                ),
                data: (txns) {
                  if (txns.isEmpty) {
                    return AppEmptyView(
                      icon: Icons.receipt_long_outlined,
                      title: 'No Transactions Found',
                      description: filter.hasActiveFilters
                          ? 'Try clearing your active filters or search query.'
                          : 'Tap + Add Transaction to record your first income, expense, or transfer.',
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.read(financialRefreshTickProvider.notifier).state++;
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, 88),
                      itemCount: txns.length,
                      itemBuilder: (context, idx) {
                        final t = txns[idx];
                        final showHeader = idx == 0 ||
                            !_isSameDay(txns[idx - 1].transactionDate.toLocal(), t.transactionDate.toLocal());
                        final isSelected = _selectedIds.contains(t.id);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (showHeader)
                              Padding(
                                padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xs),
                                child: Text(
                                  _formatDateHeader(t.transactionDate.toLocal()),
                                  style: theme.textTheme.labelLarge,
                                ),
                              ),
                            AppCard(
                              margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                              onTap: () {
                                if (_bulkMode) {
                                  setState(() {
                                    isSelected ? _selectedIds.remove(t.id) : _selectedIds.add(t.id);
                                  });
                                } else {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => TransactionDetailScreen(
                                        transaction: t,
                                        accountNames: accountNames,
                                        categoryNames: categoryNames,
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: GestureDetector(
                                onLongPress: () {
                                  setState(() => _selectedIds.add(t.id));
                                },
                                child: ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: CircleAvatar(
                                    backgroundColor: isSelected
                                        ? AppColors.primaryGold
                                        : _typeColor(t.type).withValues(alpha: 0.16),
                                    child: Icon(
                                      isSelected ? Icons.check : _typeIcon(t.type),
                                      color: isSelected ? AppColors.onPrimaryDark : _typeColor(t.type),
                                    ),
                                  ),
                                  title: Text(
                                    t.title ??
                                        (t.type == TransactionType.transfer
                                            ? 'Transfer'
                                            : (categoryNames[t.categoryId] ?? t.type.name.toUpperCase())),
                                  ),
                                  subtitle: Text(
                                    t.type == TransactionType.transfer
                                        ? '${accountNames[t.sourceAccountId] ?? ''} → ${accountNames[t.destinationAccountId] ?? ''}'
                                        : '${categoryNames[t.categoryId] ?? (t.isSplit ? 'Split' : 'Uncategorized')} • ${accountNames[t.sourceAccountId] ?? ''}',
                                  ),
                                  trailing: AppCurrencyText(
                                    paise: t.type == TransactionType.expense
                                        ? -t.amount.paise
                                        : t.amount.paise,
                                    showSign: t.type != TransactionType.transfer,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: _typeColor(t.type),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportPdf(
    BuildContext context,
    List<TransactionEntity> txns,
    Map<String, String> accountNames,
    Map<String, String> categoryNames,
    LedgerFilter filter,
  ) async {
    final profileName = ref.read(authStateProvider).activeProfile?.name ?? 'Primary User';
    final bytes = await LedgerPdfExporter.generateLedgerPdf(
      profileName: profileName,
      transactions: txns,
      accountNames: accountNames,
      categoryNames: categoryNames,
      filter: filter,
    );
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'money_manager_ledger_${DateTime.now().millisecondsSinceEpoch}.pdf'));
    await file.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(file.path)], text: 'Money Manager V2 Ledger Statement');
  }

  void _showFilterSheet(
    BuildContext context,
    List<AccountEntity> accounts,
    List<CategoryEntity> categories,
  ) {
    final current = ref.read(ledgerFilterProvider);
    String? accountId = current.accountId;
    String? categoryId = current.categoryId;

    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Filter Ledger', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String?>(
                value: accountId,
                decoration: const InputDecoration(labelText: 'Account'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All Accounts')),
                  ...accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))),
                ],
                onChanged: (v) => setState(() => accountId = v),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String?>(
                value: categoryId,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All Categories')),
                  ...categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))),
                ],
                onChanged: (v) => setState(() => categoryId = v),
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                onPressed: () {
                  ref.read(ledgerFilterProvider.notifier).state = current.copyWith(
                    accountId: accountId,
                    categoryId: categoryId,
                    clearAccount: accountId == null,
                    clearCategory: categoryId == null,
                  );
                  Navigator.pop(ctx);
                },
                child: const Text('Apply Filters'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _formatDateHeader(DateTime dt) {
    final now = DateTime.now();
    if (_isSameDay(dt, now)) return 'Today';
    if (_isSameDay(dt, now.subtract(const Duration(days: 1)))) return 'Yesterday';
    return DateFormat('dd MMM yyyy').format(dt);
  }

  static Color _typeColor(TransactionType t) {
    switch (t) {
      case TransactionType.income:
        return AppColors.incomeGreen;
      case TransactionType.expense:
        return AppColors.expenseRed;
      case TransactionType.transfer:
        return AppColors.transferBlue;
    }
  }

  static IconData _typeIcon(TransactionType t) {
    switch (t) {
      case TransactionType.income:
        return Icons.arrow_downward_rounded;
      case TransactionType.expense:
        return Icons.arrow_upward_rounded;
      case TransactionType.transfer:
        return Icons.swap_horiz_rounded;
    }
  }
}
