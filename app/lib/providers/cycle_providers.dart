import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/date_utils.dart';
import '../data/local/app_database.dart';
import 'database_provider.dart';

class CycleSummary {
  const CycleSummary({
    required this.cycle,
    required this.totalSpent,
    required this.remainingBalance,
    required this.daysSinceTopUp,
  });

  final Cycle cycle;
  final double totalSpent;
  final double remainingBalance;
  final int daysSinceTopUp;
}

final activeCycleProvider = StreamProvider<Cycle?>((ref) {
  return ref.watch(cycleRepositoryProvider).watchActiveCycle();
});

final pastCyclesProvider = StreamProvider<List<Cycle>>((ref) {
  return ref.watch(cycleRepositoryProvider).watchPastCycles();
});

final activeCycleSpentProvider = StreamProvider<double>((ref) {
  final cycleAsync = ref.watch(activeCycleProvider);
  final cycle = cycleAsync.valueOrNull;
  if (cycle == null) {
    return Stream.value(0.0);
  }
  return ref.watch(expenseRepositoryProvider).watchTotalSpentForCycle(cycle.id);
});

final activeCycleSummaryProvider = Provider<AsyncValue<CycleSummary?>>((ref) {
  final cycleAsync = ref.watch(activeCycleProvider);
  final spentAsync = ref.watch(activeCycleSpentProvider);

  if (cycleAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (cycleAsync.hasError) {
    return AsyncValue.error(cycleAsync.error!, cycleAsync.stackTrace!);
  }
  final cycle = cycleAsync.valueOrNull;
  if (cycle == null) {
    return const AsyncValue.data(null);
  }

  final spent = spentAsync.valueOrNull ?? 0.0;
  return AsyncValue.data(
    CycleSummary(
      cycle: cycle,
      totalSpent: spent,
      remainingBalance: cycle.amountReceived - spent,
      daysSinceTopUp: AppDateUtils.daysSince(cycle.startDate.toLocal()),
    ),
  );
});
