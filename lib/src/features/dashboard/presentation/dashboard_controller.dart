import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../accounts/data/account_repository.dart';
import '../../transactions/domain/transaction.dart';
import '../../accounts/domain/account.dart';

final recentTransactionsProvider = StreamProvider<List<Transaction>>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.watchRecentTransactions();
});

final allTransactionsProvider = StreamProvider<List<Transaction>>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.watchAllTransactions();
});

final accountsProvider = StreamProvider<List<Account>>((ref) {
  final repo = ref.watch(accountRepositoryProvider);
  return repo.watchAllAccounts();
});

class MonthlySummary {
  final double income;
  final double expense;

  const MonthlySummary({required this.income, required this.expense});

  double get net => income - expense;
}

class CategoryTotal {
  final String categoryName;
  final TransactionType type;
  final double total;

  const CategoryTotal({
    required this.categoryName,
    required this.type,
    required this.total,
  });
}

final monthlySummaryProvider = Provider<AsyncValue<MonthlySummary>>((ref) {
  final allTransactionsAsync = ref.watch(allTransactionsProvider);

  return allTransactionsAsync.whenData((transactions) {
    final now = DateTime.now();
    var income = 0.0;
    var expense = 0.0;

    for (final tx in transactions) {
      if (tx.date.year != now.year || tx.date.month != now.month) {
        continue;
      }
      if (tx.type == TransactionType.income) {
        income += tx.amount;
      } else if (tx.type == TransactionType.expense) {
        expense += tx.amount;
      }
    }

    return MonthlySummary(income: income, expense: expense);
  });
});

final categoryTotalsProvider = Provider<AsyncValue<List<CategoryTotal>>>((ref) {
  final allTransactionsAsync = ref.watch(allTransactionsProvider);

  return allTransactionsAsync.whenData((transactions) {
    final totals = <String, CategoryTotal>{};

    for (final tx in transactions) {
      if (tx.type == TransactionType.transfer) {
        continue;
      }

      final categoryName = tx.category.value?.name ?? 'Uncategorized';
      final key = '${tx.type.name}::$categoryName';
      final existing = totals[key];

      totals[key] = CategoryTotal(
        categoryName: categoryName,
        type: tx.type,
        total: (existing?.total ?? 0) + tx.amount,
      );
    }

    final list = totals.values.toList();
    list.sort((a, b) => a.categoryName.compareTo(b.categoryName));
    return list;
  });
});

final accountBalanceProvider = Provider<AsyncValue<Map<int, double>>>((ref) {
  final accountsAsync = ref.watch(accountsProvider);
  final allTransactionsAsync = ref.watch(allTransactionsProvider);

  return switch ((accountsAsync, allTransactionsAsync)) {
    (AsyncData(value: final accounts), AsyncData(value: final transactions)) =>
      AsyncValue.data(_computeBalances(accounts, transactions)),
    (AsyncError(:final error, :final stackTrace), _) => AsyncValue.error(
      error,
      stackTrace,
    ),
    (_, AsyncError(:final error, :final stackTrace)) => AsyncValue.error(
      error,
      stackTrace,
    ),
    _ => const AsyncValue.loading(),
  };
});

Map<int, double> _computeBalances(
  List<Account> accounts,
  List<Transaction> transactions,
) {
  final balances = <int, double>{
    for (final account in accounts) account.id: account.initialBalance,
  };

  for (final tx in transactions) {
    final accountId = tx.account.value?.id;
    if (accountId == null) {
      continue;
    }

    final current = balances[accountId] ?? 0.0;

    if (tx.type == TransactionType.income) {
      balances[accountId] = current + tx.amount;
      continue;
    }

    if (tx.type == TransactionType.expense) {
      balances[accountId] = current - tx.amount;
      continue;
    }

    balances[accountId] = current - tx.amount;
    final toAccountId = tx.toAccount.value?.id;
    if (toAccountId != null) {
      final toCurrent = balances[toAccountId] ?? 0.0;
      balances[toAccountId] = toCurrent + tx.amount;
    }
  }

  return balances;
}
