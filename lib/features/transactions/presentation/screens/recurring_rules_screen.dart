import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/currency/money.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/providers/financial_providers.dart';
import 'package:money_manager/shared/widgets/app_button.dart';
import 'package:money_manager/shared/widgets/app_card.dart';
import 'package:money_manager/shared/widgets/app_state_views.dart';
import 'package:uuid/uuid.dart';

class RecurringRulesScreen extends ConsumerWidget {
  const RecurringRulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rulesAsync = ref.watch(recurringRulesProvider);
    final profileId = ref.watch(activeProfileIdProvider);
    final repo = ref.watch(financialRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recurring Transactions'),
        actions: [
          IconButton(
            tooltip: 'Process Due Occurrences',
            icon: const Icon(Icons.play_circle_outline),
            onPressed: () async {
              final count = await repo.processDueRecurrences(profileId);
              ref.read(financialRefreshTickProvider.notifier).state++;
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Posted $count due recurring transaction(s).')),
                );
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGold,
        foregroundColor: AppColors.onPrimaryDark,
        onPressed: () => _showCreateRuleDialog(context, ref),
        icon: const Icon(Icons.repeat),
        label: const Text('New Rule'),
      ),
      body: rulesAsync.when(
        loading: () => const AppLoadingView(),
        error: (e, _) => AppErrorView(errorMessage: 'Failed to load recurring rules: $e'),
        data: (rules) {
          if (rules.isEmpty) {
            return const AppEmptyView(
              icon: Icons.repeat_rounded,
              title: 'No Recurring Rules',
              description: 'Set up recurring bills, rent, or salary with duplicate-proof posting.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: rules.length,
            itemBuilder: (context, idx) {
              final r = rules[idx];
              return AppCard(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(r.note ?? '${r.type.name.toUpperCase()} (${r.frequency.name})'),
                  subtitle: Text(
                    '${r.amount.format()} • Next due: ${DateFormat('dd MMM yyyy').format(r.nextDueDate)}',
                  ),
                  value: r.isActive,
                  onChanged: (val) async {
                    await repo.setRecurringRuleActive(profileId, r.id, val);
                    ref.read(financialRefreshTickProvider.notifier).state++;
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showCreateRuleDialog(BuildContext context, WidgetRef ref) async {
    final accounts = ref.read(accountsProvider).valueOrNull ?? [];
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create an account first.')),
      );
      return;
    }

    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    var freq = RecurrenceFrequency.monthly;
    var type = TransactionType.expense;
    var accountId = accounts.first.id;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('New Recurring Rule'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<TransactionType>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: [TransactionType.expense, TransactionType.income]
                      .map((t) => DropdownMenuItem(value: t, child: Text(t.name.toUpperCase())))
                      .toList(),
                  onChanged: (v) => setState(() => type = v ?? TransactionType.expense),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  value: accountId,
                  decoration: const InputDecoration(labelText: 'Account'),
                  items: accounts
                      .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                      .toList(),
                  onChanged: (v) => setState(() => accountId = v ?? accountId),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: amountCtrl,
                  decoration: const InputDecoration(labelText: 'Amount (₹)'),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<RecurrenceFrequency>(
                  value: freq,
                  decoration: const InputDecoration(labelText: 'Frequency'),
                  items: RecurrenceFrequency.values
                      .map((f) => DropdownMenuItem(value: f, child: Text(f.name.toUpperCase())))
                      .toList(),
                  onChanged: (v) => setState(() => freq = v ?? RecurrenceFrequency.monthly),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'Description / Note'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            AppButton(
              label: 'Save',
              isFullWidth: false,
              onPressed: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final money = Money.tryParse(amountCtrl.text);
      if (money != null && money.paise > 0) {
        final profileId = ref.read(activeProfileIdProvider);
        final repo = ref.read(financialRepositoryProvider);
        final now = DateTime.now();
        await repo.createRecurringRule(
          RecurringRuleEntity(
            id: const Uuid().v4(),
            profileId: profileId,
            sourceAccountId: accountId,
            type: type,
            amount: money,
            frequency: freq,
            startDate: now,
            nextDueDate: now,
            note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
            createdAt: now.toUtc(),
          ),
        );
        ref.read(financialRefreshTickProvider.notifier).state++;
      }
    }
  }
}
