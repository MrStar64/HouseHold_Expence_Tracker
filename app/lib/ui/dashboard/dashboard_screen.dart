import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/categories.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/local/app_database.dart';
import '../../providers/cycle_providers.dart';
import '../../providers/database_provider.dart';
import '../../providers/expense_providers.dart';
import '../expenses/expense_tile.dart';
import '../expenses/quick_expense_sheet.dart';
import 'cycle_summary_card.dart';
import 'new_cycle_dialog.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(activeCycleSummaryProvider);
    final expensesAsync = ref.watch(activeCycleExpensesProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 800;

    return summaryAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading cycle: $err')),
      data: (summary) {
        if (summary == null) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 56,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No Active Allowance Cycle',
                          style: Theme.of(context).textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Start your first lump-sum cycle to track daily household expenses in ₹.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: () => showNewCycleDialog(context, ref),
                          icon: const Icon(Icons.add),
                          label: const Text('Start First Cycle'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        final expenses = expensesAsync.valueOrNull ?? const <Expense>[];
        final summaryCard = CycleSummaryCard(
          summary: summary,
          onNewCycle: () => showNewCycleDialog(context, ref),
        );
        final topCategoriesCard = _TopCategoriesCard(expenses: expenses);
        final recentListCard = _RecentExpensesCard(
          cycleId: summary.cycle.id,
          expenses: expenses,
        );

        if (isWide) {
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        summaryCard,
                        const SizedBox(height: 16),
                        topCategoriesCard,
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 6,
                  child: recentListCard,
                ),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
          children: [
            summaryCard,
            const SizedBox(height: 12),
            topCategoriesCard,
            const SizedBox(height: 12),
            recentListCard,
          ],
        );
      },
    );
  }
}

class _TopCategoriesCard extends StatelessWidget {
  const _TopCategoriesCard({required this.expenses});

  final List<Expense> expenses;

  @override
  Widget build(BuildContext context) {
    final totals = <String, double>{};
    for (final e in expenses) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Category Breakdown',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            if (sorted.isEmpty)
              const Text('No expenses recorded in this cycle yet.')
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: sorted.take(6).map((entry) {
                  final cat = ExpenseCategories.byName(entry.key);
                  return Chip(
                    avatar: Icon(cat.icon, size: 16, color: cat.color),
                    label: Text(
                      '${entry.key}: ${CurrencyFormatter.format(entry.value)}',
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class _RecentExpensesCard extends ConsumerWidget {
  const _RecentExpensesCard({
    required this.cycleId,
    required this.expenses,
  });

  final String cycleId;
  final List<Expense> expenses;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Text(
                    'Recent Expenses (${expenses.length})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => showQuickExpenseSheet(
                      context: context,
                      cycleId: cycleId,
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (expenses.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text('Tap + to add your first expense.'),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: expenses.take(15).length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final expense = expenses[index];
                  return ExpenseTile(
                    expense: expense,
                    onTap: () => showQuickExpenseSheet(
                      context: context,
                      cycleId: cycleId,
                      existing: expense,
                    ),
                    onDelete: () => ref
                        .read(expenseRepositoryProvider)
                        .softDeleteExpense(expense),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
