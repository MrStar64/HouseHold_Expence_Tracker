import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/categories.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../providers/database_provider.dart';
import '../../providers/expense_providers.dart';
import 'expense_tile.dart';
import 'quick_expense_sheet.dart';

class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange(DateTimeRange? current) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: current,
    );
    if (picked != null) {
      final notifier = ref.read(expenseFilterProvider.notifier);
      notifier.state = notifier.state.copyWith(dateRange: picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(expenseFilterProvider);
    final filteredAsync = ref.watch(filteredExpensesProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search item, category, or note...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: filter.searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  final notifier =
                                      ref.read(expenseFilterProvider.notifier);
                                  notifier.state =
                                      notifier.state.copyWith(searchQuery: '');
                                },
                              )
                            : null,
                      ),
                      onChanged: (value) {
                        final notifier =
                            ref.read(expenseFilterProvider.notifier);
                        notifier.state =
                            notifier.state.copyWith(searchQuery: value);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _pickDateRange(filter.dateRange),
                    icon: const Icon(Icons.date_range_outlined, size: 18),
                    label: Text(
                      filter.dateRange == null
                          ? 'Dates'
                          : '${AppDateUtils.shortDate.format(filter.dateRange!.start)} - '
                              '${AppDateUtils.shortDate.format(filter.dateRange!.end)}',
                    ),
                  ),
                  if (filter.dateRange != null ||
                      filter.category != null ||
                      filter.searchQuery.isNotEmpty)
                    IconButton(
                      tooltip: 'Clear all filters',
                      icon: const Icon(Icons.filter_alt_off_outlined),
                      onPressed: () {
                        _searchController.clear();
                        ref.read(expenseFilterProvider.notifier).state =
                            const ExpenseFilter();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('All'),
                        selected: filter.category == null,
                        onSelected: (_) {
                          final notifier =
                              ref.read(expenseFilterProvider.notifier);
                          notifier.state =
                              notifier.state.copyWith(clearCategory: true);
                        },
                      ),
                    ),
                    ...ExpenseCategories.all.map((cat) {
                      final selected = filter.category == cat.name;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          avatar: Icon(cat.icon, size: 16),
                          label: Text(cat.name),
                          selected: selected,
                          onSelected: (_) {
                            final notifier =
                                ref.read(expenseFilterProvider.notifier);
                            notifier.state = selected
                                ? notifier.state.copyWith(clearCategory: true)
                                : notifier.state.copyWith(category: cat.name);
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: filteredAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Error: $err')),
            data: (items) {
              if (items.isEmpty) {
                return const Center(
                  child: Text('No matching expenses found.'),
                );
              }
              final total = items.fold<double>(0, (s, e) => s + e.amount);
              return Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.4),
                    child: Text(
                      '${items.length} ${items.length == 1 ? 'item' : 'items'} • Total: ${CurrencyFormatter.format(total)}',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.only(bottom: 88),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final expense = items[index];
                        return ExpenseTile(
                          expense: expense,
                          onTap: () => showQuickExpenseSheet(
                            context: context,
                            cycleId: expense.cycleId,
                            existing: expense,
                          ),
                          onDelete: () => ref
                              .read(expenseRepositoryProvider)
                              .softDeleteExpense(expense),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
