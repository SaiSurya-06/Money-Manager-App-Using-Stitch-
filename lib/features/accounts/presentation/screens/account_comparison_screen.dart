import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/providers/financial_providers.dart';
import 'package:money_manager/shared/widgets/app_card.dart';
import 'package:money_manager/shared/widgets/app_currency_text.dart';

class AccountComparisonScreen extends ConsumerStatefulWidget {
  const AccountComparisonScreen({super.key});

  @override
  ConsumerState<AccountComparisonScreen> createState() => _AccountComparisonScreenState();
}

class _AccountComparisonScreenState extends ConsumerState<AccountComparisonScreen> {
  String? _accountAId;
  String? _accountBId;

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(accountsProvider);
    final profileId = ref.watch(activeProfileIdProvider);
    final repo = ref.watch(financialRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Compare Accounts')),
      body: accountsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (accounts) {
          if (accounts.length < 2) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Text('Create at least two accounts to compare them side by side.'),
              ),
            );
          }

          _accountAId ??= accounts[0].id;
          _accountBId ??= accounts[1].id;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _accountAId,
                      decoration: const InputDecoration(labelText: 'Account A'),
                      items: accounts
                          .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                          .toList(),
                      onChanged: (v) => setState(() => _accountAId = v),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _accountBId,
                      decoration: const InputDecoration(labelText: 'Account B'),
                      items: accounts
                          .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                          .toList(),
                      onChanged: (v) => setState(() => _accountBId = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              FutureBuilder<List<AccountComparisonStats>>(
                future: Future.wait([
                  repo.compareAccountStats(profileId, _accountAId!),
                  repo.compareAccountStats(profileId, _accountBId!),
                ]),
                builder: (context, snap) {
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final a = snap.data![0];
                  final b = snap.data![1];
                  final mixedTypes = a.account.isCreditCard != b.account.isCreditCard;

                  return Column(
                    children: [
                      if (mixedTypes)
                        AppCard(
                          margin: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Row(
                            children: const [
                              Icon(Icons.info_outline, color: AppColors.warningOrange),
                              SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Note: One selected account is a Credit Card (liability) and the other is an Asset account.',
                                ),
                              ),
                            ],
                          ),
                        ),
                      _comparisonRow(context, 'Type', a.account.type.name.toUpperCase(), b.account.type.name.toUpperCase()),
                      _comparisonMoneyRow(context, 'Current Balance / Liability', a.account.currentBalance.paise, b.account.currentBalance.paise),
                      _comparisonMoneyRow(context, 'Period Income', a.periodIncome.paise, b.periodIncome.paise),
                      _comparisonMoneyRow(context, 'Period Expenses', a.periodExpenses.paise, b.periodExpenses.paise),
                      _comparisonMoneyRow(context, 'Net Change', a.netChange.paise, b.netChange.paise),
                      _comparisonRow(context, 'Transactions', '${a.transactionCount}', '${b.transactionCount}'),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _comparisonRow(BuildContext context, String label, String valA, String valB) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(valA, style: Theme.of(context).textTheme.titleMedium),
              Text(valB, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ],
      ),
    );
  }

  Widget _comparisonMoneyRow(BuildContext context, String label, int paiseA, int paiseB) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppCurrencyText(paise: paiseA, style: Theme.of(context).textTheme.titleMedium),
              AppCurrencyText(paise: paiseB, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ],
      ),
    );
  }
}
