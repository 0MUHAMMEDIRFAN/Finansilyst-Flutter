import 'package:isar/isar.dart';

part 'account.g.dart';

@collection
class Account {
  Id id = Isar.autoIncrement;

  @Index(unique: true, caseSensitive: false)
  late String name;

  String? description;

  /// E.g., 'primary', 'savings', 'credit_card', 'family_member'
  String type = 'primary';

  /// Current balance calculation might be derived or stored for cache
  double initialBalance = 0.0;
}
