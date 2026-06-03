import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../../core/database/database_provider.dart';
import '../domain/account.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  final isar = ref.watch(isarProvider);
  return AccountRepository(isar);
});

class AccountRepository {
  final Isar _isar;

  AccountRepository(this._isar);

  // Create
  Future<void> addAccount(Account account) async {
    await _isar.writeTxn(() async {
      await _isar.accounts.put(account);
    });
  }

  // Read
  Future<List<Account>> getAllAccounts() async {
    return _isar.accounts.where().findAll();
  }

  Stream<List<Account>> watchAllAccounts() {
    return _isar.accounts.where().watch(fireImmediately: true);
  }

  Future<Account?> getAccountById(Id id) async {
    return _isar.accounts.get(id);
  }

  // Update
  Future<void> updateAccount(Account account) async {
    await _isar.writeTxn(() async {
      await _isar.accounts.put(account);
    });
  }

  // Delete
  Future<void> deleteAccount(Id id) async {
    await _isar.writeTxn(() async {
      await _isar.accounts.delete(id);
    });
  }
}
