import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/providers/financial_providers.dart';
import 'package:money_manager/features/accounts/presentation/screens/account_form_screen.dart';
import 'package:money_manager/features/transactions/presentation/screens/log_transaction_screen.dart';
import 'package:money_manager/shared/widgets/app_button.dart';
import 'package:money_manager/shared/widgets/app_card.dart';
import 'package:money_manager/shared/widgets/app_confirmation_dialog.dart';
import 'package:money_manager/shared/widgets/app_currency_text.dart';

class AccountDetailScreen extends ConsumerWidget {
  final String accountId;

  const AccountDetailScreen({super.key, required this.accountId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profileId = ref.watch(activeProfileIdProvider);
    final repo = ref.watch(financialRepositoryProvider);
    ref.watch(financialRefreshTickProvider);

    return FutureBuilder<AccountEntity?>(
      future: repo.getAccount(profileId, accountId),
      builder: (context, accSnap) {
        if (!accSnap.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final account = accSnap.data!;
        final util = account.creditUtilizationRatio;

        return Scaffold(
          appBar: AppBar(
            title: Text(account.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AccountFormScreen(existing: account),
                    ),
                  );
                },
              ),
              IconButton(
                icon: Icon(account.isArchived ? Icons.unarchive_outlined : Icons.archive_outlined),
                onPressed: () async {
                  final confirmed = await AppConfirmationDialog.show(
                    context: context,
                    title: account.isArchived ? 'Restore Account?' : 'Archive Account?',
                    message: account.isArchived
                        ? 'This account will appear in your active accounts list again.'
                        : 'Archived accounts preserve all historical ledger entries but cannot receive new transactions.',
                    confirmLabel: account.isArchived ? 'Restore' : 'Archive',
                  );
                  if (confirmed) {
                    await repo.setAccountArchived(
                      profileId: profileId,
                      accountId: account.id,
                      isArchived: !account.isArchived,
                    );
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
                    Text(
                      account.isCreditCard ? 'Outstanding Liability' : 'Current Balance',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppCurrencyText(
                      paise: account.currentBalance.paise,
                      style: theme.textTheme.displayLarge,
                    ),
                    if (account.isCreditCard && account.creditLimit != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      LinearProgressIndicator(
                        value: (util ?? 0).clamp(0.0, 1.0),
                        backgroundColor: AppColors.lightOutline,
                        color: (util ?? 0) >= 0.8 ? AppColors.expenseRed : AppColors.primaryGold,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Available: ${account.availableCredit?.format() ?? '₹0.00'}',
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            'Utilization: ${((util ?? 0) * 100).toStringAsFixed(1)}%',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Billing Day: ${account.billingDay ?? 1} • Due Day: ${account.paymentDueDay ?? 15}',
                        style: theme.textTheme.labelSmall,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: 'Pay Credit Card Bill',
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => LogTransactionScreen(
                                initialType: TransactionType.transfer,
                                initialDestinationAccountId: account.id,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (!account.isArchived)
                AppButton(
                  label: 'Add Transaction for ${account.name}',
                  variant: AppButtonVariant.secondary,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LogTransactionScreen(
                          initialSourceAccountId: account.id,
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: AppSpacing.lg),
              Text('Account History', style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              FutureBuilder<List<TransactionEntity>>(
                future: repo.queryTransactions(
                  profileId,
                  filter: LedgerFilter(accountId: account.id),
                ),
                builder: (context, txSnap) {
                  final txns = txSnap.data ?? [];
                  if (txns.isEmpty) {
                    return const AppCard(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.md),
                        child: Text('No transactions recorded for this account yet.'),
                      ),
                    );
                  }
                  return Column(
                    children: txns.map((t) {
                      return AppCard(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(t.title ?? t.note ?? t.type.name.toUpperCase()),
                          subtitle: Text(t.transactionDate.toLocal().toString().split('.').first),
                          trailing: AppCurrencyText(
                            paise: t.type == TransactionType.expense
                                ? -t.amount.paise
                                : t.amount.paise,
                            showSign: true,
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
