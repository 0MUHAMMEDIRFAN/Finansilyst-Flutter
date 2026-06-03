import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../../core/database/database_provider.dart';
import '../domain/transaction.dart';
import '../../accounts/domain/account.dart';
import '../domain/category.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final isar = ref.watch(isarProvider);
  return TransactionRepository(isar);
});

class TransactionRepository {
  final Isar _isar;

  TransactionRepository(this._isar);

  // Categories
  Future<void> addCategory(Category category) async {
    await _isar.writeTxn(() async {
      await _isar.categorys.put(category);
    });
  }

  Future<List<Category>> getAllCategories() async {
    return _isar.categorys.where().findAll();
  }

  // Create Transaction
  Future<void> addTransaction(Transaction transaction) async {
    await _isar.writeTxn(() async {
      await _isar.transactions.put(transaction);
    });

    await _saveTransactionLinks(transaction);
  }

  // Read
  Future<List<Transaction>> getRecentTransactions({int limit = 20}) async {
    return _isar.transactions.where().sortByDateDesc().limit(limit).findAll();
  }

  Future<List<Transaction>> getTransactionsByAccount(Id accountId) async {
    return _isar.transactions
        .filter()
        .account((q) => q.idEqualTo(accountId))
        .sortByDateDesc()
        .findAll();
  }

  Future<List<Transaction>> getRecentExpenses({int limit = 20}) async {
    return _isar.transactions
        .filter()
        .typeEqualTo(TransactionType.expense)
        .sortByDateDesc()
        .limit(limit)
        .findAll();
  }

  Stream<List<Transaction>> watchRecentTransactions({int limit = 20}) {
    return _isar.transactions
        .where()
        .sortByDateDesc()
        .limit(limit)
        .watch(fireImmediately: true);
  }

  Stream<List<Transaction>> watchAllTransactions() {
    return _isar.transactions.where().sortByDateDesc().watch(
      fireImmediately: true,
    );
  }

  // Update
  Future<void> updateTransaction(Transaction transaction) async {
    await _isar.writeTxn(() async {
      await _isar.transactions.put(transaction);
    });

    await _saveTransactionLinks(transaction);
  }

  Future<void> _saveTransactionLinks(Transaction transaction) async {
    if (transaction.account.value != null) {
      await _isar.writeTxn(() async {
        await transaction.account.save();
      });
    }

    if (transaction.category.value != null) {
      await _isar.writeTxn(() async {
        await transaction.category.save();
      });
    }

    if (transaction.type == TransactionType.transfer &&
        transaction.toAccount.value != null) {
      await _isar.writeTxn(() async {
        await transaction.toAccount.save();
      });
    }

    if (transaction.refundFor.value != null) {
      await _isar.writeTxn(() async {
        await transaction.refundFor.save();
      });
    }
  }

  // Delete
  Future<void> deleteTransaction(Id id) async {
    await _isar.writeTxn(() async {
      await _isar.transactions.delete(id);
    });
  }
}
