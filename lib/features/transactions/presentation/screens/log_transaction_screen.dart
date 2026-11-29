import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/currency/money.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/providers/financial_providers.dart';
import 'package:money_manager/features/categories/presentation/screens/category_manager_screen.dart';
import 'package:money_manager/shared/widgets/app_button.dart';
import 'package:money_manager/shared/widgets/app_card.dart';
import 'package:money_manager/shared/widgets/app_segmented_control.dart';
import 'package:money_manager/shared/widgets/app_text_field.dart';
import 'package:uuid/uuid.dart';

class _SplitRowDraft {
  String? categoryId;
  final TextEditingController amountController = TextEditingController();
}

class LogTransactionScreen extends ConsumerStatefulWidget {
  final TransactionEntity? existing;
  final TransactionTemplateEntity? template;
  final TransactionType? initialType;
  final String? initialSourceAccountId;
  final String? initialDestinationAccountId;

  const LogTransactionScreen({
    super.key,
    this.existing,
    this.template,
    this.initialType,
    this.initialSourceAccountId,
    this.initialDestinationAccountId,
  });

  @override
  ConsumerState<LogTransactionScreen> createState() => _LogTransactionScreenState();
}

class _LogTransactionScreenState extends ConsumerState<LogTransactionScreen> {
  final _amountController = TextEditingController();
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();
  final _tagsController = TextEditingController();
  final _personTagController = TextEditingController();

  late TransactionType _type;
  String? _sourceAccountId;
  String? _destinationAccountId;
  String? _categoryId;
  String? _subcategoryId;
  DateTime _selectedDate = DateTime.now();
  bool _deductFromBudget = true;
  bool _isPrivate = false;
  bool _isSplit = false;
  bool _saveAsTemplate = false;
  final List<_SplitRowDraft> _splitRows = [];

  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final tpl = widget.template;
    if (e != null) {
      _type = e.type;
      _amountController.text = e.amount.format(includeSymbol: false);
      _sourceAccountId = e.sourceAccountId;
      _destinationAccountId = e.destinationAccountId;
      _categoryId = e.categoryId;
      _subcategoryId = e.subcategoryId;
      _selectedDate = e.transactionDate.toLocal();
      _titleController.text = e.title ?? '';
      _noteController.text = e.note ?? '';
      _tagsController.text = e.tags.join(', ');
      _personTagController.text = e.personTag ?? '';
      _deductFromBudget = e.deductFromBudget;
      _isPrivate = e.isPrivate;
      _isSplit = e.isSplit;
    } else if (tpl != null) {
      _type = tpl.type;
      _sourceAccountId = tpl.sourceAccountId;
      _destinationAccountId = tpl.destinationAccountId;
      _categoryId = tpl.categoryId;
      _subcategoryId = tpl.subcategoryId;
      if (tpl.defaultAmount != null) {
        _amountController.text = tpl.defaultAmount!.format(includeSymbol: false);
      }
      _titleController.text = tpl.name;
      _noteController.text = tpl.defaultNote ?? '';
    } else {
      _type = widget.initialType ?? TransactionType.expense;
      _sourceAccountId = widget.initialSourceAccountId;
      _destinationAccountId = widget.initialDestinationAccountId;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _noteController.dispose();
    _tagsController.dispose();
    _personTagController.dispose();
    for (final s in _splitRows) {
      s.amountController.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final amount = Money.tryParse(_amountController.text);
    if (amount == null || amount.paise <= 0) {
      setState(() => _error = 'Enter a valid positive amount (max 2 decimals)');
      return;
    }
    if (_sourceAccountId == null) {
      setState(() => _error = 'Please select a source account');
      return;
    }
    if (_type == TransactionType.transfer) {
      if (_destinationAccountId == null) {
        setState(() => _error = 'Please select a destination account');
        return;
      }
      if (_sourceAccountId == _destinationAccountId) {
        setState(() => _error = 'Source and destination accounts must differ');
        return;
      }
    }

    final now = DateTime.now().toUtc();
    final txnId = widget.existing?.id ?? const Uuid().v4();

    List<SplitAllocationEntity>? splits;
    if (_isSplit && _type == TransactionType.expense) {
      if (_splitRows.isEmpty) {
        setState(() => _error = 'Add at least one split allocation row');
        return;
      }
      splits = [];
      var sum = 0;
      for (final r in _splitRows) {
        if (r.categoryId == null) {
          setState(() => _error = 'Select a category for every split row');
          return;
        }
        final part = Money.tryParse(r.amountController.text);
        if (part == null || part.paise <= 0) {
          setState(() => _error = 'Enter valid positive amounts for all split rows');
          return;
        }
        sum += part.paise;
        splits.add(
          SplitAllocationEntity(
            id: const Uuid().v4(),
            transactionId: txnId,
            categoryId: r.categoryId!,
            amount: part,
            createdAt: now,
          ),
        );
      }
      if (sum != amount.paise) {
        setState(() => _error =
            'Split allocations (${Money.fromPaise(sum).format()}) must equal total (${amount.format()})');
        return;
      }
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final db = ref.read(databaseServiceProvider);
      if (!db.isOpen) await db.open();
      final profileId = ref.read(activeProfileIdProvider);
      final repo = ref.read(financialRepositoryProvider);

      final tags = _tagsController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      final entity = TransactionEntity(
        id: txnId,
        profileId: profileId,
        sourceAccountId: _sourceAccountId!,
        destinationAccountId: _type == TransactionType.transfer ? _destinationAccountId : null,
        categoryId: _type == TransactionType.transfer || _isSplit ? null : _categoryId,
        subcategoryId: _type == TransactionType.transfer || _isSplit ? null : _subcategoryId,
        type: _type,
        amount: amount,
        transactionDate: _selectedDate.toUtc(),
        title: _titleController.text.trim().isEmpty ? null : _titleController.text.trim(),
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
        tags: tags,
        personTag:
            _personTagController.text.trim().isEmpty ? null : _personTagController.text.trim(),
        isPrivate: _isPrivate,
        deductFromBudget: _deductFromBudget,
        isSplit: splits != null && splits.isNotEmpty,
        createdAt: widget.existing?.createdAt ?? now,
        updatedAt: now,
      );

      if (widget.existing == null) {
        await repo.recordTransaction(entity, splitAllocations: splits);
      } else {
        await repo.updateTransaction(entity, splitAllocations: splits);
      }

      if (_saveAsTemplate && widget.existing == null) {
        await repo.createTemplate(
          TransactionTemplateEntity(
            id: const Uuid().v4(),
            profileId: profileId,
            name: entity.title ?? 'Quick ${entity.type.name}',
            sourceAccountId: entity.sourceAccountId,
            destinationAccountId: entity.destinationAccountId,
            categoryId: entity.categoryId,
            subcategoryId: entity.subcategoryId,
            type: entity.type,
            defaultAmount: entity.amount,
            defaultNote: entity.note,
            createdAt: now,
          ),
        );
      }

      ref.read(financialRefreshTickProvider.notifier).state++;
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(accountsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final repo = ref.watch(financialRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Log Transaction' : 'Edit Transaction')),
      body: SafeArea(
        child: accountsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (accounts) {
            if (accounts.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Text('Please create an account first before logging a transaction.'),
                ),
              );
            }
            _sourceAccountId ??= accounts.first.id;
            final categories = (categoriesAsync.valueOrNull ?? [])
                .where((c) => c.type == _type)
                .toList();

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                AppSegmentedControl<TransactionType>(
                  items: const [
                    TransactionType.expense,
                    TransactionType.income,
                    TransactionType.transfer,
                  ],
                  selectedItem: _type,
                  labelBuilder: (t) {
                    switch (t) {
                      case TransactionType.expense:
                        return 'Expense';
                      case TransactionType.income:
                        return 'Income';
                      case TransactionType.transfer:
                        return 'Transfer';
                    }
                  },
                  onChanged: (v) {
                    setState(() {
                      _type = v;
                      _categoryId = null;
                      _subcategoryId = null;
                      if (v != TransactionType.expense) _isSplit = false;
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Amount (₹)',
                  hint: '0.00',
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  value: accounts.any((a) => a.id == _sourceAccountId) ? _sourceAccountId : null,
                  decoration: InputDecoration(
                    labelText: _type == TransactionType.transfer ? 'From Account' : 'Account',
                  ),
                  items: accounts
                      .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _sourceAccountId = v),
                ),
                if (_type == TransactionType.transfer) ...[
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    value: accounts.any((a) => a.id == _destinationAccountId)
                        ? _destinationAccountId
                        : null,
                    decoration: const InputDecoration(labelText: 'To Account'),
                    items: accounts
                        .where((a) => a.id != _sourceAccountId)
                        .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                        .toList(),
                    onChanged: (v) => setState(() => _destinationAccountId = v),
                  ),
                ],
                if (_type != TransactionType.transfer) ...[
                  if (_type == TransactionType.expense)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Split Across Categories'),
                      value: _isSplit,
                      onChanged: (val) {
                        setState(() {
                          _isSplit = val;
                          if (val && _splitRows.isEmpty) {
                            _splitRows.add(_SplitRowDraft());
                            _splitRows.add(_SplitRowDraft());
                          }
                        });
                      },
                    ),
                  if (!_isSplit) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: categories.any((c) => c.id == _categoryId) ? _categoryId : null,
                            decoration: const InputDecoration(labelText: 'Category'),
                            items: categories
                                .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                                .toList(),
                            onChanged: (v) {
                              setState(() {
                                _categoryId = v;
                                _subcategoryId = null;
                              });
                            },
                          ),
                        ),
                        IconButton(
                          tooltip: 'Manage Categories',
                          icon: const Icon(Icons.settings_outlined),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const CategoryManagerScreen()),
                            );
                          },
                        ),
                      ],
                    ),
                    if (_categoryId != null)
                      FutureBuilder<List<SubcategoryEntity>>(
                        future: repo.getSubcategories(_categoryId!),
                        builder: (context, snap) {
                          final subs = snap.data ?? [];
                          if (subs.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.md),
                            child: DropdownButtonFormField<String>(
                              value: subs.any((s) => s.id == _subcategoryId)
                                  ? _subcategoryId
                                  : null,
                              decoration: const InputDecoration(labelText: 'Subcategory (Optional)'),
                              items: subs
                                  .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                                  .toList(),
                              onChanged: (v) => setState(() => _subcategoryId = v),
                            ),
                          );
                        },
                      ),
                  ] else ...[
                    ..._splitRows.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final row = entry.value;
                      return AppCard(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<String>(
                                value: categories.any((c) => c.id == row.categoryId)
                                    ? row.categoryId
                                    : null,
                                decoration: const InputDecoration(labelText: 'Category'),
                                items: categories
                                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                                    .toList(),
                                onChanged: (v) => setState(() => row.categoryId = v),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: TextField(
                                controller: row.amountController,
                                decoration: const InputDecoration(labelText: '₹'),
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () => setState(() => _splitRows.removeAt(idx)),
                            ),
                          ],
                        ),
                      );
                    }),
                    TextButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Add Split Row'),
                      onPressed: () => setState(() => _splitRows.add(_SplitRowDraft())),
                    ),
                  ],
                ],
                const SizedBox(height: AppSpacing.md),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text(DateFormat('dd MMM yyyy, hh:mm a').format(_selectedDate)),
                  trailing: const Text('Change'),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime(2015),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setState(() {
                        _selectedDate = DateTime(
                          picked.year,
                          picked.month,
                          picked.day,
                          _selectedDate.hour,
                          _selectedDate.minute,
                        );
                      });
                    }
                  },
                ),
                AppTextField(
                  label: 'Title / Merchant',
                  hint: 'e.g. BigBasket, Salary',
                  controller: _titleController,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Notes (Optional)',
                  controller: _noteController,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Tags (comma-separated)',
                        hint: 'food, monthly',
                        controller: _tagsController,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppTextField(
                        label: 'Person Tag',
                        hint: 'e.g. Rahul',
                        controller: _personTagController,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_type == TransactionType.expense)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Deduct from Budget'),
                    value: _deductFromBudget,
                    onChanged: (v) => setState(() => _deductFromBudget = v),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mark Private (exclude from PDF exports)'),
                  value: _isPrivate,
                  onChanged: (v) => setState(() => _isPrivate = v),
                ),
                if (widget.existing == null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Save as Quick Template'),
                    value: _saveAsTemplate,
                    onChanged: (v) => setState(() => _saveAsTemplate = v),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(_error!, style: const TextStyle(color: AppColors.expenseRed)),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: widget.existing == null ? 'Save Transaction' : 'Update Transaction',
                  isLoading: _isSaving,
                  onPressed: _save,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
