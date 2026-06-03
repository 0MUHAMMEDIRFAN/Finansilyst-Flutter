import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/transactions/domain/transaction.dart';

import 'features/transactions/presentation/add_transaction_screen.dart';

class FinansilystApp extends ConsumerWidget {
  const FinansilystApp({super.key});

  static const Color primaryColor = Color(0xFF515739);
  static const Color incomeColor = Color(0xFFFD6F2F);
  static const Color expenseColor = Color(0xFF2E7D32);
  static const Color surfaceTintColor = Color(0xFFFFEAD1);
  static const Color secondarySurfaceColor = Color(0xFFDCE4B8);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/add-transaction',
          builder: (context, state) {
            final rawType = state.uri.queryParameters['type'];
            final initialType = rawType == 'income'
                ? TransactionType.income
                : TransactionType.expense;
            return AddTransactionScreen(initialType: initialType);
          },
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    );

    return MaterialApp.router(
      title: 'Finansilyst',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: primaryColor,
          secondary: secondarySurfaceColor,
          tertiary: incomeColor,
          surface: surfaceTintColor,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: surfaceTintColor,
        textTheme: GoogleFonts.interTextTheme(),
        appBarTheme: const AppBarTheme(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD5DCC0)),
          ),
        ),
        chipTheme: ChipThemeData(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          side: const BorderSide(color: Color(0xFFD5DCC0)),
          selectedColor: secondarySurfaceColor,
          backgroundColor: Colors.white,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        useMaterial3: true,
      ),
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
