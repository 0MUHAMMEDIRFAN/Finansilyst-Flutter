import 'package:isar/isar.dart';
import '../../features/accounts/domain/account.dart';
import '../../features/transactions/domain/category.dart';

Future<void> seedData(Isar isar) async {
  final categoryCount = await isar.categorys.count();
  if (categoryCount == 0) {
    final categories = [
      Category()
        ..name = 'Salary'
        ..isExpense = false,
      Category()
        ..name = 'Food'
        ..isExpense = true,
      Category()
        ..name = 'Transport'
        ..isExpense = true,
      Category()
        ..name = 'Shopping'
        ..isExpense = true,
      Category()
        ..name = 'Entertainment'
        ..isExpense = true,
      Category()
        ..name = 'Utilities'
        ..isExpense = true,
      Category()
        ..name = 'Charity'
        ..isExpense = true,
      Category()
        ..name = 'Health'
        ..isExpense = true,
      Category()
        ..name = 'Other'
        ..isExpense = true,
    ];

    final accounts = [
      Account()
        ..name = 'Self'
        ..type = 'primary'
        ..initialBalance = 0,
      Account()
        ..name = 'Mother'
        ..type = 'family_member'
        ..initialBalance = 1000,
      Account()
        ..name = 'Brother'
        ..type = 'family_member'
        ..initialBalance = 0,
    ];

    await isar.writeTxn(() async {
      await isar.categorys.putAll(categories);
      await isar.accounts.putAll(accounts);
    });
  }
}
