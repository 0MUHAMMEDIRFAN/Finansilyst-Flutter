import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../transactions/data/transaction_repository.dart';
import '../domain/category.dart';
import '../domain/transaction.dart';

final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.getAllCategories();
});

final transactionControllerProvider = Provider((ref) {
  return ref.watch(transactionRepositoryProvider);
});

final recentExpensesProvider = FutureProvider<List<Transaction>>((ref) async {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.getRecentExpenses();
});
