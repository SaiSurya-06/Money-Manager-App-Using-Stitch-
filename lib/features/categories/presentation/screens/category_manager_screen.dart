import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/providers/financial_providers.dart';
import 'package:money_manager/shared/widgets/app_card.dart';
import 'package:money_manager/shared/widgets/app_segmented_control.dart';
import 'package:money_manager/shared/widgets/app_state_views.dart';
import 'package:uuid/uuid.dart';

class CategoryManagerScreen extends ConsumerStatefulWidget {
  const CategoryManagerScreen({super.key});

  @override
  ConsumerState<CategoryManagerScreen> createState() => _CategoryManagerScreenState();
}

class _CategoryManagerScreenState extends ConsumerState<CategoryManagerScreen> {
  TransactionType _selectedType = TransactionType.expense;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Categories & Subcategories')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGold,
        foregroundColor: AppColors.onPrimaryDark,
        onPressed: () => _showCategoryDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Category'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  AppSegmentedControl<TransactionType>(
                    items: const [TransactionType.expense, TransactionType.income],
                    selectedItem: _selectedType,
                    labelBuilder: (t) => t == TransactionType.expense ? 'Expense' : 'Income',
                    onChanged: (v) => setState(() => _selectedType = v),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search categories...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
                  ),
                ],
              ),
            ),
            Expanded(
              child: categoriesAsync.when(
                loading: () => const AppLoadingView(),
                error: (e, _) => AppErrorView(errorMessage: 'Failed to load categories: $e'),
                data: (all) {
                  final filtered = all
                      .where((c) =>
                          c.type == _selectedType &&
                          (_search.isEmpty || c.name.toLowerCase().contains(_search)))
                      .toList();

                  if (filtered.isEmpty) {
                    return const AppEmptyView(
                      icon: Icons.category_outlined,
                      title: 'No Categories Found',
                      description: 'Create a custom category using the button below.',
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    itemCount: filtered.length,
                    itemBuilder: (context, idx) {
                      final cat = filtered[idx];
                      return _CategoryTile(category: cat);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCategoryDialog(BuildContext context, {CategoryEntity? existing}) async {
    final controller = TextEditingController(text: existing?.name ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'New Category' : 'Edit Category'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Category Name'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );

    if (ok == true && controller.text.trim().isNotEmpty) {
      final profileId = ref.read(activeProfileIdProvider);
      final repo = ref.read(financialRepositoryProvider);
      if (existing == null) {
        await repo.createCategory(
          CategoryEntity(
            id: const Uuid().v4(),
            profileId: profileId,
            name: controller.text.trim(),
            type: _selectedType,
            iconKey: 'label',
            colorHex: '#F5B800',
            createdAt: DateTime.now().toUtc(),
          ),
        );
      } else {
        await repo.updateCategory(existing.copyWith(name: controller.text.trim()));
      }
      ref.read(financialRefreshTickProvider.notifier).state++;
    }
  }
}

class _CategoryTile extends ConsumerWidget {
  final CategoryEntity category;
  const _CategoryTile({required this.category});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(financialRepositoryProvider);
    ref.watch(financialRefreshTickProvider);
    final color = Color(int.parse(category.colorHex.replaceFirst('#', '0xFF')));

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.2),
          child: Icon(Icons.label_outline, color: color),
        ),
        title: Text(category.name),
        subtitle: Text(category.isSystem ? 'System Default' : 'Custom'),
        children: [
          FutureBuilder<List<SubcategoryEntity>>(
            future: repo.getSubcategories(category.id),
            builder: (context, snap) {
              final subs = snap.data ?? [];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (subs.isEmpty)
                      const Text('No subcategories yet.')
                    else
                      Wrap(
                        spacing: AppSpacing.xs,
                        children: subs.map((s) => Chip(label: Text(s.name))).toList(),
                      ),
                    const SizedBox(height: AppSpacing.xs),
                    TextButton.icon(
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Subcategory'),
                      onPressed: () async {
                        final ctrl = TextEditingController();
                        final added = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text('Add Subcategory to ${category.name}'),
                            content: TextField(
                              controller: ctrl,
                              decoration: const InputDecoration(labelText: 'Subcategory Name'),
                              autofocus: true,
                            ),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                              ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
                            ],
                          ),
                        );
                        if (added == true && ctrl.text.trim().isNotEmpty) {
                          await repo.createSubcategory(
                            SubcategoryEntity(
                              id: const Uuid().v4(),
                              categoryId: category.id,
                              name: ctrl.text.trim(),
                            ),
                          );
                          ref.read(financialRefreshTickProvider.notifier).state++;
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
