import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

// This provider will be overridden in main.dart
final isarProvider = Provider<Isar>((ref) {
  throw UnimplementedError();
});
