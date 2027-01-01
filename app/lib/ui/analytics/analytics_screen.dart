import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/categories.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/local/app_database.dart';
import '../../providers/cycle_providers.dart';
import '../../providers/expense_providers.dart';
import 'cycle_archive_card.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeCycle = ref.watch(activeCycleProvider).valueOrNull;
    final activeExpenses =
        ref.watch(activeCycleExpensesProvider).valueOrNull ?? const [];
    final pastCycles = ref.watch(pastCyclesProvider).valueOrNull ?? const [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      children: [
        if (activeCycle != null) ...[
          _CategoryChartCard(
            title: 'Current Cycle: ${activeCycle.title}',
            expenses: activeExpenses,
          ),
          const SizedBox(height: 12),
          CycleArchiveCard(cycle: activeCycle),
          const SizedBox(height: 20),
        ],
        Text(
          'Past Cycles Archive',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        if (pastCycles.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No closed cycles yet.'),
            ),
          )
        else
          ...pastCycles.map(
            (cycle) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: CycleArchiveCard(cycle: cycle),
            ),
          ),
      ],
    );
  }
}

class _CategoryChartCard extends StatelessWidget {
  const _CategoryChartCard({
    required this.title,
    required this.expenses,
  });

  final String title;
  final List<Expense> expenses;

  @override
  Widget build(BuildContext context) {
    final byCat = <String, double>{};
    double total = 0;
    for (final e in expenses) {
      byCat[e.category] = (byCat[e.category] ?? 0) + e.amount;
      total += e.amount;
    }

    final entries = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            if (entries.isEmpty || total <= 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('No spending data to chart yet.')),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final chart = SizedBox(
                    height: 220,
                    child: PieChart(
                      PieChartData(
                        centerSpaceRadius: 42,
                        sectionsSpace: 2,
                        sections: entries.map((entry) {
                          final cat = ExpenseCategories.byName(entry.key);
                          final pct = (entry.value / total) * 100;
                          return PieChartSectionData(
                            color: cat.color,
                            value: entry.value,
                            radius: 56,
                            title: '${pct.toStringAsFixed(0)}%',
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  );

                  final legend = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: entries.map((entry) {
                      final cat = ExpenseCategories.byName(entry.key);
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: cat.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(entry.key)),
                            Text(
                              CurrencyFormatter.format(entry.value),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );

                  if (constraints.maxWidth >= 600) {
                    return Row(
                      children: [
                        Expanded(child: chart),
                        const SizedBox(width: 24),
                        Expanded(child: legend),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      chart,
                      const SizedBox(height: 16),
                      legend,
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
