import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/currency/money.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/providers/financial_providers.dart';
import 'package:money_manager/shared/widgets/app_button.dart';
import 'package:money_manager/shared/widgets/app_text_field.dart';
import 'package:uuid/uuid.dart';

class AccountFormScreen extends ConsumerStatefulWidget {
  final AccountEntity? existing;

  const AccountFormScreen({super.key, this.existing});

  @override
  ConsumerState<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends ConsumerState<AccountFormScreen> {
  final _nameController = TextEditingController();
  final _openingBalanceController = TextEditingController();
  final _creditLimitController = TextEditingController();
  final _billingDayController = TextEditingController(text: '1');
  final _dueDayController = TextEditingController(text: '15');

  late AccountType _selectedType;
  String _selectedColor = '#F5B800';
  String _selectedIcon = 'account_balance';
  bool _isSaving = false;
  String? _error;

  static const _colorOptions = [
    '#F5B800',
    '#1E88E5',
    '#00C853',
    '#FF7043',
    '#AB47BC',
    '#26A69A',
  ];

  static const _iconOptions = [
    'account_balance',
    'credit_card',
    'payments',
    'savings',
    'trending_up',
    'wallet',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _nameController.text = e.name;
      _openingBalanceController.text = e.openingBalance.format(includeSymbol: false);
      _selectedType = e.type;
      _selectedColor = e.colorHex;
      _selectedIcon = e.iconKey;
      if (e.creditLimit != null) {
        _creditLimitController.text = e.creditLimit!.format(includeSymbol: false);
      }
      if (e.billingDay != null) _billingDayController.text = '${e.billingDay}';
      if (e.paymentDueDay != null) _dueDayController.text = '${e.paymentDueDay}';
    } else {
      _selectedType = AccountType.bank;
      _openingBalanceController.text = '0.00';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _openingBalanceController.dispose();
    _creditLimitController.dispose();
    _billingDayController.dispose();
    _dueDayController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Account name is required');
      return;
    }

    final opening = Money.tryParse(_openingBalanceController.text);
    if (opening == null) {
      setState(() => _error = 'Enter a valid opening balance (max 2 decimals)');
      return;
    }

    Money? creditLimit;
    int? billingDay;
    int? dueDay;
    if (_selectedType == AccountType.creditCard) {
      creditLimit = Money.tryParse(_creditLimitController.text);
      if (creditLimit == null || creditLimit.isNegative) {
        setState(() => _error = 'Enter a valid credit limit');
        return;
      }
      billingDay = int.tryParse(_billingDayController.text) ?? 1;
      dueDay = int.tryParse(_dueDayController.text) ?? 15;
      if (billingDay < 1 || billingDay > 31 || dueDay < 1 || dueDay > 31) {
        setState(() => _error = 'Billing and due days must be between 1 and 31');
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
      final now = DateTime.now().toUtc();

      // Ensure profile exists in SQLite
      final existingProfile = await repo.getProfile(profileId);
      if (existingProfile == null) {
        await repo.upsertProfile(
          ProfileEntity(
            id: profileId,
            name: 'Primary User',
            type: ProfileType.personal,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      if (widget.existing == null) {
        final account = AccountEntity(
          id: const Uuid().v4(),
          profileId: profileId,
          name: name,
          type: _selectedType,
          openingBalance: opening,
          currentBalance: opening,
          creditLimit: creditLimit,
          billingDay: billingDay,
          paymentDueDay: dueDay,
          colorHex: _selectedColor,
          iconKey: _selectedIcon,
          createdAt: now,
          updatedAt: now,
        );
        await repo.createAccount(account);
      } else {
        final updated = widget.existing!.copyWith(
          name: name,
          creditLimit: creditLimit,
          billingDay: billingDay,
          paymentDueDay: dueDay,
          colorHex: _selectedColor,
          iconKey: _selectedIcon,
          updatedAt: now,
        );
        await repo.updateAccount(updated);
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
    final theme = Theme.of(context);
    final isEditing = widget.existing != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Account' : 'New Account')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            AppTextField(
              label: 'Account Name',
              hint: 'e.g. HDFC Savings, SBI Credit Card',
              controller: _nameController,
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Account Type', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              children: AccountType.values.map((t) {
                return ChoiceChip(
                  label: Text(_accountTypeLabel(t)),
                  selected: _selectedType == t,
                  selectedColor: AppColors.primaryGold,
                  onSelected: isEditing
                      ? null
                      : (sel) {
                          if (sel) setState(() => _selectedType = t);
                        },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            if (!isEditing) ...[
              AppTextField(
                label: _selectedType == AccountType.creditCard
                    ? 'Opening Outstanding Liability (₹)'
                    : 'Opening Balance (₹)',
                hint: '0.00',
                controller: _openingBalanceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_selectedType == AccountType.creditCard) ...[
              AppTextField(
                label: 'Credit Limit (₹)',
                hint: '50000.00',
                controller: _creditLimitController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Billing Day (1-31)',
                      controller: _billingDayController,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppTextField(
                      label: 'Payment Due Day (1-31)',
                      controller: _dueDayController,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Text('Color', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              children: _colorOptions.map((hex) {
                final color = Color(int.parse(hex.replaceFirst('#', '0xFF')));
                final isSel = _selectedColor == hex;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = hex),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: isSel ? Border.all(color: Colors.white, width: 3) : null,
                    ),
                    child: isSel ? const Icon(Icons.check, size: 18, color: Colors.black) : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Icon', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              children: _iconOptions.map((ic) {
                final isSel = _selectedIcon == ic;
                return ChoiceChip(
                  label: Icon(_iconData(ic), size: 20),
                  selected: isSel,
                  selectedColor: AppColors.primaryGold,
                  onSelected: (_) => setState(() => _selectedIcon = ic),
                );
              }).toList(),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(_error!, style: const TextStyle(color: AppColors.expenseRed)),
            ],
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: isEditing ? 'Save Changes' : 'Create Account',
              isLoading: _isSaving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }

  static String _accountTypeLabel(AccountType t) {
    switch (t) {
      case AccountType.bank:
        return 'Bank';
      case AccountType.cash:
        return 'Cash';
      case AccountType.creditCard:
        return 'Credit Card';
      case AccountType.savings:
        return 'Savings';
      case AccountType.investment:
        return 'Investment';
    }
  }

  static IconData _iconData(String key) {
    switch (key) {
      case 'credit_card':
        return Icons.credit_card;
      case 'payments':
        return Icons.payments_outlined;
      case 'savings':
        return Icons.savings_outlined;
      case 'trending_up':
        return Icons.trending_up;
      case 'wallet':
        return Icons.account_balance_wallet_outlined;
      default:
        return Icons.account_balance_outlined;
    }
  }
}
