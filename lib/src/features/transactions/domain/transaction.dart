import 'package:isar/isar.dart';
import 'package:finansilyst/src/features/accounts/domain/account.dart';
import 'package:finansilyst/src/features/transactions/domain/category.dart';

part 'transaction.g.dart';

enum TransactionType { income, expense, transfer }

@collection
class Transaction {
  Id id = Isar.autoIncrement;

  double amount = 0.0;

  @Enumerated(EnumType.ordinal)
  late TransactionType type;

  DateTime date = DateTime.now();

  String? note;

  // Relationships
  final category = IsarLink<Category>();
  final account = IsarLink<Account>();

  /// If this transaction is a transfer, this points to the destination account
  final toAccount = IsarLink<Account>();

  /// Tagging/Linking
  /// If this is a refund, it links back to the original expense transaction
  final refundFor = IsarLink<Transaction>();

  /// Tags for this transaction
  List<String> tags = [];
}
