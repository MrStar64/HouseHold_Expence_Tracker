import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/app_database.dart';
import 'cycle_providers.dart';
import 'database_provider.dart';

class ExpenseFilter {
  const ExpenseFilter({
    this.searchQuery = '',
    this.category,
    this.dateRange,
    this.cycleId,
  });

  final String searchQuery;
  final String? category;
  final DateTimeRange? dateRange;
  final String? cycleId;

  ExpenseFilter copyWith({
    String? searchQuery,
    String? category,
    bool clearCategory = false,
    DateTimeRange? dateRange,
    bool clearDateRange = false,
    String? cycleId,
    bool clearCycleId = false,
  }) {
    return ExpenseFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      category: clearCategory ? null : (category ?? this.category),
      dateRange: clearDateRange ? null : (dateRange ?? this.dateRange),
      cycleId: clearCycleId ? null : (cycleId ?? this.cycleId),
    );
  }
}

final expenseFilterProvider =
    StateProvider<ExpenseFilter>((ref) => const ExpenseFilter());

final activeCycleExpensesProvider = StreamProvider<List<Expense>>((ref) {
  final cycle = ref.watch(activeCycleProvider).valueOrNull;
  if (cycle == null) return Stream.value(const []);
  return ref.watch(expenseRepositoryProvider).watchExpensesForCycle(cycle.id);
});

final allExpensesProvider = StreamProvider<List<Expense>>((ref) {
  return ref.watch(expenseRepositoryProvider).watchAllExpenses();
});

final filteredExpensesProvider = Provider<AsyncValue<List<Expense>>>((ref) {
  final allAsync = ref.watch(allExpensesProvider);
  final filter = ref.watch(expenseFilterProvider);

  return allAsync.whenData((items) {
    final query = filter.searchQuery.trim().toLowerCase();
    return items.where((e) {
      if (filter.cycleId != null && e.cycleId != filter.cycleId) {
        return false;
      }
      if (filter.category != null && e.category != filter.category) {
        return false;
      }
      if (filter.dateRange != null) {
        final localDate = e.date.toLocal();
        final start = DateTime(
          filter.dateRange!.start.year,
          filter.dateRange!.start.month,
          filter.dateRange!.start.day,
        );
        final end = DateTime(
          filter.dateRange!.end.year,
          filter.dateRange!.end.month,
          filter.dateRange!.end.day,
          23,
          59,
          59,
        );
        if (localDate.isBefore(start) || localDate.isAfter(end)) {
          return false;
        }
      }
      if (query.isNotEmpty) {
        final matchesName = e.itemName.toLowerCase().contains(query);
        final matchesNote = (e.note ?? '').toLowerCase().contains(query);
        final matchesCat = e.category.toLowerCase().contains(query);
        if (!matchesName && !matchesNote && !matchesCat) return false;
      }
      return true;
    }).toList();
  });
});

final cycleExpensesProvider =
    StreamProvider.family<List<Expense>, String>((ref, cycleId) {
  return ref.watch(expenseRepositoryProvider).watchExpensesForCycle(cycleId);
});
