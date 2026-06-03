import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app.dart';
import '../../accounts/data/account_repository.dart';
import '../../accounts/domain/account.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/domain/transaction.dart';
import '../../dashboard/presentation/dashboard_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _openImportDialog(BuildContext context, WidgetRef ref) async {
    final csvController = TextEditingController();

    final shouldImport = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Import Transactions'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paste CSV in format:\n'
                  'date,amount,type,category,account,note,tags\n'
                  '2026-02-28,300,gave,Food,Self,Lunch,meal daily',
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: csvController,
                  minLines: 8,
                  maxLines: 14,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Paste CSV rows here',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Import'),
            ),
          ],
        );
      },
    );

    if (shouldImport != true) {
      return;
    }

    final text = csvController.text.trim();
    if (text.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No CSV content to import')),
        );
      }
      return;
    }

    final transactionRepo = ref.read(transactionRepositoryProvider);
    final accountRepo = ref.read(accountRepositoryProvider);

    final categoryCache = {
      for (final category in await transactionRepo.getAllCategories())
        category.name.trim().toLowerCase(): category,
    };
    final accountCache = {
      for (final account in await accountRepo.getAllAccounts())
        account.name.trim().toLowerCase(): account,
    };

    final lines = text
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    if (lines.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No rows found in CSV content')),
        );
      }
      return;
    }

    var startIndex = 0;
    if (lines.first.toLowerCase().contains('date') &&
        lines.first.toLowerCase().contains('amount')) {
      startIndex = 1;
    }

    var imported = 0;
    var failed = 0;

    for (var i = startIndex; i < lines.length; i++) {
      final row = lines[i];
      final parts = row.split(',').map((e) => e.trim()).toList();
      if (parts.length < 5) {
        failed++;
        continue;
      }

      final parsedDate = _parseDate(parts[0]);
      final amount = double.tryParse(parts[1]);
      final type = _parseType(parts[2]);
      final categoryName = parts[3];
      final accountName = parts[4];
      final note = parts.length > 5 ? parts[5] : '';
      final tags = parts.length > 6
          ? parts[6].split(' ').where((e) => e.isNotEmpty).toList()
          : <String>[];

      if (parsedDate == null || amount == null || type == null) {
        failed++;
        continue;
      }

      final accountKey = accountName.toLowerCase();
      var account = accountCache[accountKey];
      if (account == null) {
        account = Account()
          ..name = accountName
          ..type = 'imported'
          ..initialBalance = 0;
        await accountRepo.addAccount(account);
        accountCache[accountKey] = account;
      }

      final categoryKey = categoryName.toLowerCase();
      var category = categoryCache[categoryKey];
      if (category == null) {
        category = Category()
          ..name = categoryName
          ..isExpense = type == TransactionType.expense;
        await transactionRepo.addCategory(category);
        categoryCache[categoryKey] = category;
      }

      final transaction = Transaction()
        ..amount = amount
        ..type = type
        ..date = parsedDate
        ..note = note
        ..tags = tags;

      transaction.account.value = account;
      transaction.category.value = category;

      try {
        await transactionRepo.addTransaction(transaction);
        imported++;
      } catch (_) {
        failed++;
      }
    }

    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(allTransactionsProvider);
    ref.invalidate(accountsProvider);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Import complete: $imported success, $failed failed'),
        ),
      );
    }
  }

  static DateTime? _parseDate(String raw) {
    final trimmed = raw.trim();
    final iso = DateTime.tryParse(trimmed);
    if (iso != null) {
      return iso;
    }

    try {
      return DateFormat('dd/MM/yyyy').parseStrict(trimmed);
    } catch (_) {
      return null;
    }
  }

  static TransactionType? _parseType(String raw) {
    final value = raw.trim().toLowerCase();
    if (value == 'income' || value == 'got' || value == 'you got') {
      return TransactionType.income;
    }
    if (value == 'expense' || value == 'gave' || value == 'you gave') {
      return TransactionType.expense;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: FinansilystApp.secondarySurfaceColor,
                child: Icon(Icons.file_upload_outlined),
              ),
              title: const Text('Import Tool'),
              subtitle: const Text('Import transactions from pasted CSV rows'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openImportDialog(context, ref),
            ),
          ),
        ],
      ),
    );
  }
}
