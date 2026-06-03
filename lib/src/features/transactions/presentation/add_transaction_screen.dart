import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app.dart';
import '../../accounts/domain/account.dart';
import '../domain/transaction.dart';
import '../domain/category.dart';
import 'transaction_controller.dart';
import '../../dashboard/presentation/dashboard_controller.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key, required this.initialType});

  final TransactionType initialType;

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _tagsController = TextEditingController();

  late TransactionType _type;
  DateTime _date = DateTime.now();
  Category? _selectedCategory;
  Account? _selectedAccount;

  bool _isRefund = false;
  Transaction? _selectedRefundTransaction;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedAccount == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select an account')),
        );
        return;
      }

      final amount = double.parse(_amountController.text);
      final tags = _tagsController.text
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList();

      final transaction = Transaction()
        ..amount = amount
        ..type = _type
        ..date = _date
        ..note = _noteController.text
        ..tags = tags;

      transaction.account.value = _selectedAccount;

      if (_isRefund && _selectedRefundTransaction != null) {
        transaction.refundFor.value = _selectedRefundTransaction;
        transaction.category.value = _selectedRefundTransaction!.category.value;
      } else {
        if (_selectedCategory == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select a category')),
          );
          return;
        }
        transaction.category.value = _selectedCategory;
      }

      try {
        await ref
            .read(transactionControllerProvider)
            .addTransaction(transaction);
        if (mounted) {
          // Invalidate providers to refresh lists
          ref.invalidate(recentTransactionsProvider);
          ref.invalidate(recentExpensesProvider);
          context.pop();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(accountsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final isIncome = _type == TransactionType.income;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Add Transaction'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  isIncome ? 'You Got' : 'You Gave',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: isIncome
                        ? FinansilystApp.incomeColor
                        : FinansilystApp.expenseColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _amountController,
                          decoration: const InputDecoration(
                            labelText: 'Amount',
                            prefixText: '₹ ',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.]'),
                            ),
                          ],
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter amount';
                            }
                            if (double.tryParse(value) == null) {
                              return 'Invalid amount';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _date,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setState(() {
                              _date = picked;
                            });
                          }
                        },
                        icon: const Icon(Icons.calendar_month),
                        label: Text(DateFormat('dd MMM').format(_date)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: categoriesAsync.when(
                    data: (categories) {
                      final filteredCategories = categories.where((c) {
                        if (_type == TransactionType.expense) {
                          return c.isExpense;
                        }
                        return !c.isExpense;
                      }).toList();

                      final selectedCategoryId = _selectedCategory?.id;
                      final hasSelectedCategory =
                          selectedCategoryId != null &&
                          filteredCategories.any(
                            (c) => c.id == selectedCategoryId,
                          );

                      if (!hasSelectedCategory && _selectedCategory != null) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) {
                            setState(() {
                              _selectedCategory = null;
                            });
                          }
                        });
                      }

                      if (filteredCategories.isEmpty) {
                        return const Text('No categories found');
                      }

                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: filteredCategories.map((category) {
                          final isSelected =
                              _selectedCategory?.id == category.id;
                          return ChoiceChip(
                            label: Text(category.name),
                            selected: isSelected,
                            onSelected: (_) {
                              setState(() {
                                _selectedCategory = category;
                              });
                            },
                          );
                        }).toList(),
                      );
                    },
                    loading: () => const LinearProgressIndicator(),
                    error: (err, _) => Text('Error loading categories: $err'),
                  ),
                ),
              ),
              if (_selectedCategory == null && !_isRefund)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 8),
                  child: Text(
                    'Please select a category',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 6),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: accountsAsync.when(
                    data: (accounts) {
                      final accountItems = accounts
                          .map(
                            (account) => DropdownMenuItem<int>(
                              value: account.id,
                              child: Text(account.name),
                            ),
                          )
                          .toList();

                      final selectedAccountId = _selectedAccount?.id;
                      final safeAccountValue =
                          selectedAccountId != null &&
                              accounts.any((a) => a.id == selectedAccountId)
                          ? selectedAccountId
                          : null;

                      return DropdownButtonFormField<int>(
                        initialValue: safeAccountValue,
                        decoration: const InputDecoration(
                          labelText: 'Account',
                          border: OutlineInputBorder(),
                        ),
                        items: accountItems,
                        onChanged: (value) {
                          setState(() {
                            _selectedAccount = accounts
                                .cast<Account?>()
                                .firstWhere(
                                  (a) => a?.id == value,
                                  orElse: () => null,
                                );
                          });
                        },
                      );
                    },
                    loading: () => const LinearProgressIndicator(),
                    error: (err, _) => Text('Error loading accounts: $err'),
                  ),
                ),
              ),
              const SizedBox(height: 6),

              if (isIncome) ...[
                Card(
                  child: CheckboxListTile(
                    title: const Text('This is a refund'),
                    value: _isRefund,
                    onChanged: (val) {
                      setState(() {
                        _isRefund = val ?? false;
                        if (!_isRefund) {
                          _selectedRefundTransaction = null;
                        }
                      });
                    },
                  ),
                ),
                if (_isRefund) const SizedBox(height: 6),
              ],

              if (isIncome && _isRefund)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: ref
                        .watch(recentExpensesProvider)
                        .when(
                          data: (expenses) {
                            final refundId = _selectedRefundTransaction?.id;
                            final safeRefundValue =
                                refundId != null &&
                                    expenses.any((tx) => tx.id == refundId)
                                ? refundId
                                : null;

                            return DropdownButtonFormField<int>(
                              initialValue: safeRefundValue,
                              decoration: const InputDecoration(
                                labelText: 'Original Expense',
                                border: OutlineInputBorder(),
                              ),
                              items: expenses.map((tx) {
                                return DropdownMenuItem<int>(
                                  value: tx.id,
                                  child: Text(
                                    '${tx.category.value?.name ?? 'Uncategorized'} - ₹${tx.amount} (${DateFormat.MMMd().format(tx.date)})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _selectedRefundTransaction = expenses
                                      .cast<Transaction?>()
                                      .firstWhere(
                                        (tx) => tx?.id == value,
                                        orElse: () => null,
                                      );
                                });
                              },
                            );
                          },
                          loading: () => const LinearProgressIndicator(),
                          error: (err, _) =>
                              Text('Error loading expenses: $err'),
                        ),
                  ),
                ),
              if (isIncome && _isRefund) const SizedBox(height: 6),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: TextFormField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: 'Note',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                ),
              ),
              const SizedBox(height: 6),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: TextFormField(
                    controller: _tagsController,
                    decoration: const InputDecoration(
                      labelText: 'Tags (comma separated)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: isIncome
                      ? FinansilystApp.incomeColor
                      : FinansilystApp.primaryColor,
                ),
                child: Text(
                  isIncome ? 'Save Received' : 'Save Given',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
