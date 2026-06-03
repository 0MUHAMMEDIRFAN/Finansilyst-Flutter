import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app.dart';
import 'dashboard_controller.dart';
import '../../transactions/domain/transaction.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsAsync = ref.watch(accountsProvider);
    final accountBalancesAsync = ref.watch(accountBalanceProvider);
    final monthlySummaryAsync = ref.watch(monthlySummaryProvider);
    final categoryTotalsAsync = ref.watch(categoryTotalsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Finansilyst'),
        actions: [
          IconButton(
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: FinansilystApp.expenseColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () =>
                          context.push('/add-transaction?type=expense'),
                      child: const Text('You Gave'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: FinansilystApp.incomeColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () =>
                          context.push('/add-transaction?type=income'),
                      child: const Text('You Got'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                'Accounts',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 120,
              child: switch ((accountsAsync, accountBalancesAsync)) {
                (
                  AsyncData(value: final accounts),
                  AsyncData(value: final balances),
                ) =>
                  accounts.isEmpty
                      ? const Card(
                          margin: EdgeInsets.symmetric(horizontal: 16),
                          child: Center(child: Text('No accounts yet')),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: accounts.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final account = accounts[index];
                            final balance =
                                balances[account.id] ?? account.initialBalance;
                            return Card(
                              child: Container(
                                width: 170,
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      account.name,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '₹${balance.toStringAsFixed(2)}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                            color: FinansilystApp.primaryColor,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                (AsyncError(:final error), _) => Center(
                  child: Text('Error: $error'),
                ),
                (_, AsyncError(:final error)) => Center(
                  child: Text('Error: $error'),
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Text(
                'Monthly Summary (${DateFormat.MMM().format(DateTime.now())})',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: monthlySummaryAsync.when(
                data: (summary) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _SummaryRow(
                          label: 'Income',
                          amount: summary.income,
                          color: FinansilystApp.incomeColor,
                        ),
                        const SizedBox(height: 8),
                        _SummaryRow(
                          label: 'Expense',
                          amount: summary.expense,
                          color: FinansilystApp.expenseColor,
                        ),
                        const Divider(height: 24),
                        _SummaryRow(
                          label: 'Net',
                          amount: summary.net,
                          color: FinansilystApp.primaryColor,
                        ),
                      ],
                    ),
                  ),
                ),
                loading: () => const LinearProgressIndicator(),
                error: (err, stack) => Text('Error: $err'),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Text(
                'Category-wise Totals',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          categoryTotalsAsync.when(
            data: (totals) {
              if (totals.isEmpty) {
                return const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.receipt_long,
                            size: 48,
                            color: FinansilystApp.primaryColor,
                          ),
                          SizedBox(height: 16),
                          Text('No category totals yet'),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final item = totals[index];
                  final isIncome = item.type == TransactionType.income;
                  final color = isIncome
                      ? FinansilystApp.incomeColor
                      : FinansilystApp.expenseColor;
                  final indicator = isIncome ? '+' : '-';

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.15),
                      child: Icon(
                        isIncome ? Icons.trending_up : Icons.trending_down,
                        color: color,
                      ),
                    ),
                    title: Text(item.categoryName),
                    subtitle: Text(isIncome ? 'Total income' : 'Total expense'),
                    trailing: Text(
                      '$indicator₹${item.total.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                }, childCount: totals.length),
              );
            },
            loading: () => const SliverToBoxAdapter(
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, stack) => SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text('Error: $err'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        Text(
          '₹${amount.toStringAsFixed(2)}',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
