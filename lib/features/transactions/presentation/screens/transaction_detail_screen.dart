import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/providers/financial_providers.dart';
import 'package:money_manager/features/transactions/presentation/screens/log_transaction_screen.dart';
import 'package:money_manager/shared/widgets/app_card.dart';
import 'package:money_manager/shared/widgets/app_confirmation_dialog.dart';
import 'package:money_manager/shared/widgets/app_currency_text.dart';

class TransactionDetailScreen extends ConsumerWidget {
  final TransactionEntity transaction;
  final Map<String, String> accountNames;
  final Map<String, String> categoryNames;

  const TransactionDetailScreen({
    super.key,
    required this.transaction,
    required this.accountNames,
    required this.categoryNames,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profileId = ref.watch(activeProfileIdProvider);
    final repo = ref.watch(financialRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              final changed = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => LogTransactionScreen(existing: transaction),
                ),
              );
              if (changed == true && context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.expenseRed),
            onPressed: () async {
              final confirmed = await AppConfirmationDialog.show(
                context: context,
                title: 'Delete Transaction?',
                message:
                    'Deleting this transaction will atomically reverse its effect on account balances and totals.',
                confirmLabel: 'Delete',
                isDestructive: true,
              );
              if (confirmed) {
                await repo.deleteTransaction(profileId, transaction.id);
                ref.read(financialRefreshTickProvider.notifier).state++;
                if (context.mounted) Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(transaction.type.name.toUpperCase(), style: theme.textTheme.labelSmall),
                const SizedBox(height: AppSpacing.xs),
                AppCurrencyText(
                  paise: transaction.type == TransactionType.expense
                      ? -transaction.amount.paise
                      : transaction.amount.paise,
                  showSign: true,
                  style: theme.textTheme.displayLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (transaction.title != null)
                  Text(transaction.title!, style: theme.textTheme.titleMedium),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              children: [
                _detailRow('Date', DateFormat('dd MMM yyyy, hh:mm a').format(transaction.transactionDate.toLocal())),
                _detailRow('Account', accountNames[transaction.sourceAccountId] ?? transaction.sourceAccountId),
                if (transaction.destinationAccountId != null)
                  _detailRow('To Account', accountNames[transaction.destinationAccountId] ?? transaction.destinationAccountId!),
                if (transaction.categoryId != null)
                  _detailRow('Category', categoryNames[transaction.categoryId] ?? transaction.categoryId!),
                if (transaction.note != null && transaction.note!.isNotEmpty)
                  _detailRow('Notes', transaction.note!),
                if (transaction.tags.isNotEmpty)
                  _detailRow('Tags', transaction.tags.join(', ')),
                if (transaction.personTag != null)
                  _detailRow('Person', transaction.personTag!),
                _detailRow('Budget Included', transaction.deductFromBudget ? 'Yes' : 'Excluded'),
                _detailRow('Private', transaction.isPrivate ? 'Yes' : 'No'),
              ],
            ),
          ),
          if (transaction.isSplit) ...[
            const SizedBox(height: AppSpacing.md),
            Text('Split Allocations', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            FutureBuilder<List<SplitAllocationEntity>>(
              future: repo.getSplitAllocations(transaction.id),
              builder: (context, snap) {
                final splits = snap.data ?? [];
                return Column(
                  children: splits.map((s) {
                    return AppCard(
                      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(categoryNames[s.categoryId] ?? s.categoryId),
                          AppCurrencyText(paise: s.amount.paise),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Flexible(child: Text(value, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
