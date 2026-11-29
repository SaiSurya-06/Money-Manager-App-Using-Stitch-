import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/providers/financial_providers.dart';
import 'package:money_manager/features/transactions/presentation/screens/log_transaction_screen.dart';
import 'package:money_manager/shared/widgets/app_card.dart';
import 'package:money_manager/shared/widgets/app_state_views.dart';

class TemplatesScreen extends ConsumerWidget {
  const TemplatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templatesAsync = ref.watch(templatesProvider);
    final profileId = ref.watch(activeProfileIdProvider);
    final repo = ref.watch(financialRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Transaction Templates')),
      body: templatesAsync.when(
        loading: () => const AppLoadingView(),
        error: (e, _) => AppErrorView(errorMessage: 'Failed to load templates: $e'),
        data: (templates) {
          if (templates.isEmpty) {
            return const AppEmptyView(
              icon: Icons.bookmark_border,
              title: 'No Saved Templates',
              description: 'Toggle "Save as Quick Template" when logging a transaction to reuse it here.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: templates.length,
            itemBuilder: (context, idx) {
              final tpl = templates[idx];
              return AppCard(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => LogTransactionScreen(template: tpl)),
                  );
                },
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tpl.name),
                  subtitle: Text(
                    '${tpl.type.name.toUpperCase()} • ${tpl.defaultAmount?.format() ?? 'Variable amount'}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.expenseRed),
                    onPressed: () async {
                      await repo.deleteTemplate(profileId, tpl.id);
                      ref.read(financialRefreshTickProvider.notifier).state++;
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
