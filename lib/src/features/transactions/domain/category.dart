import 'package:isar/isar.dart';

part 'category.g.dart';

@collection
class Category {
  Id id = Isar.autoIncrement;

  @Index(unique: true, caseSensitive: false)
  late String name;

  String? icon; // Unicode or asset path
  int? color; // ARGB int

  bool isExpense = true; // true for Expense, false for Income
}
