import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/export_repository.dart';
import '../../providers/expense_providers.dart';

class CycleArchiveCard extends ConsumerWidget {
  const CycleArchiveCard({
    super.key,
    required this.cycle,
  });

  final Cycle cycle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(cycleExpensesProvider(cycle.id));
    final expenses = expensesAsync.valueOrNull ?? const <Expense>[];
    final totalSpent = expenses.fold<double>(0, (s, e) => s + e.amount);
    final end = cycle.endDate?.toLocal() ?? DateTime.now();
    final durationDays =
        end.difference(cycle.startDate.toLocal()).inDays.clamp(1, 99999);

    String topCategory = 'None';
    if (expenses.isNotEmpty) {
      final byCat = <String, double>{};
      for (final e in expenses) {
        byCat[e.category] = (byCat[e.category] ?? 0) + e.amount;
      }
      final top = byCat.entries.reduce((a, b) => a.value >= b.value ? a : b);
      topCategory = '${top.key} (${CurrencyFormatter.format(top.value)})';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    cycle.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                Chip(
                  label: Text(
                    cycle.status == 'active' ? 'Active' : 'Closed',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${AppDateUtils.shortDate.format(cycle.startDate.toLocal())} → '
              '${cycle.endDate != null ? AppDateUtils.shortDate.format(cycle.endDate!.toLocal()) : 'Present'}'
              ' • $durationDays ${durationDays == 1 ? 'day' : 'days'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                Text('Received: ${CurrencyFormatter.format(cycle.amountReceived)}'),
                Text('Spent: ${CurrencyFormatter.format(totalSpent)}'),
                Text('Top Category: $topCategory'),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final path = await ExportRepository().exportCycleCsv(
                      cycle: cycle,
                      expenses: expenses,
                    );
                    if (context.mounted && path != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Exported CSV: $path')),
                      );
                    }
                  },
                  icon: const Icon(Icons.table_chart_outlined, size: 18),
                  label: const Text('CSV'),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    final path = await ExportRepository().exportCyclePdf(
                      cycle: cycle,
                      expenses: expenses,
                    );
                    if (context.mounted && path != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Exported PDF: $path')),
                      );
                    }
                  },
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('PDF'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
