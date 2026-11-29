import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/providers/financial_providers.dart';
import 'package:money_manager/features/accounts/presentation/screens/account_comparison_screen.dart';
import 'package:money_manager/features/accounts/presentation/screens/account_detail_screen.dart';
import 'package:money_manager/features/accounts/presentation/screens/account_form_screen.dart';
import 'package:money_manager/shared/widgets/app_card.dart';
import 'package:money_manager/shared/widgets/app_currency_text.dart';
import 'package:money_manager/shared/widgets/app_state_views.dart';

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accountsAsync = _showArchived
        ? ref.watch(archivedAccountsProvider)
        : ref.watch(accountsProvider);
    final summaryAsync = ref.watch(financialSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Accounts'),
        actions: [
          IconButton(
            tooltip: 'Compare Accounts',
            icon: const Icon(Icons.compare_arrows_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AccountComparisonScreen()),
              );
            },
          ),
          IconButton(
            tooltip: _showArchived ? 'Show Active' : 'Show Archived',
            icon: Icon(_showArchived ? Icons.inventory_2 : Icons.inventory_2_outlined),
            onPressed: () => setState(() => _showArchived = !_showArchived),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGold,
        foregroundColor: AppColors.onPrimaryDark,
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AccountFormScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Account'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            summaryAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (summary) => AppCard(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total Assets', style: theme.textTheme.labelSmall),
                        AppCurrencyText(
                          paise: summary.totalAssets.paise,
                          style: theme.textTheme.titleLarge,
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Card Liabilities', style: theme.textTheme.labelSmall),
                        AppCurrencyText(
                          paise: summary.totalLiabilities.paise,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: summary.totalLiabilities.isPositive
                                ? AppColors.expenseRed
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_showArchived)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text(
                  'Archived Accounts',
                  style: theme.textTheme.titleSmall,
                ),
              ),
            accountsAsync.when(
              loading: () => const AppLoadingView(message: 'Loading accounts...'),
              error: (e, _) => AppErrorView(
                errorMessage: 'Failed to load accounts: $e',
                onRetry: () => ref.read(financialRefreshTickProvider.notifier).state++,
              ),
              data: (accounts) {
                if (accounts.isEmpty) {
                  return AppEmptyView(
                    icon: Icons.account_balance_wallet_outlined,
                    title: _showArchived ? 'No Archived Accounts' : 'No Accounts Yet',
                    description: _showArchived
                        ? 'Archived accounts will appear here with their full history preserved.'
                        : 'Add your first bank, cash, or credit card account to start tracking.',
                    actionLabel: _showArchived ? null : 'Create Account',
                    onAction: _showArchived
                        ? null
                        : () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const AccountFormScreen()),
                            );
                          },
                  );
                }

                return Column(
                  children: accounts.map((acc) => _buildAccountCard(context, acc)).toList(),
                );
              },
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountCard(BuildContext context, AccountEntity acc) {
    final theme = Theme.of(context);
    final accent = Color(int.parse(acc.colorHex.replaceFirst('#', '0xFF')));
    final util = acc.creditUtilizationRatio;

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => AccountDetailScreen(accountId: acc.id)),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: accent.withValues(alpha: 0.18),
                child: Icon(
                  acc.isCreditCard ? Icons.credit_card : Icons.account_balance_outlined,
                  color: accent,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(acc.name, style: theme.textTheme.titleMedium),
                    Text(
                      acc.type.name.toUpperCase(),
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              AppCurrencyText(
                paise: acc.currentBalance.paise,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (acc.isCreditCard && acc.creditLimit != null) ...[
            const SizedBox(height: AppSpacing.sm),
            LinearProgressIndicator(
              value: (util ?? 0).clamp(0.0, 1.0),
              backgroundColor: AppColors.lightOutline,
              color: (util ?? 0) >= 0.8 ? AppColors.expenseRed : AppColors.primaryGold,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Available: ${acc.availableCredit?.format() ?? '₹0.00'}',
                  style: theme.textTheme.labelSmall,
                ),
                Text(
                  '${((util ?? 0) * 100).toStringAsFixed(1)}% used',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
