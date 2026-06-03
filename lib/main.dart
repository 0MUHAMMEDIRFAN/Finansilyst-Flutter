import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:isar/isar.dart';
import 'src/app.dart';
import 'src/core/database/database_provider.dart';
import 'src/features/accounts/domain/account.dart';
import 'src/features/transactions/domain/category.dart';
import 'src/features/transactions/domain/transaction.dart';
import 'src/core/utils/seed_data.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final dir = await getApplicationDocumentsDirectory();
  final isar = await Isar.open([
    AccountSchema,
    CategorySchema,
    TransactionSchema,
  ], directory: dir.path);

  await seedData(isar);

  runApp(
    ProviderScope(
      overrides: [isarProvider.overrideWithValue(isar)],
      child: const FinansilystApp(),
    ),
  );
}
