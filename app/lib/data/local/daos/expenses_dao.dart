import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/expenses_table.dart';

part 'expenses_dao.g.dart';

@DriftAccessor(tables: [Expenses])
class ExpensesDao extends DatabaseAccessor<AppDatabase>
    with _$ExpensesDaoMixin {
  ExpensesDao(super.db);

  Stream<List<Expense>> watchExpensesForCycle(String cycleId) {
    return (select(expenses)
          ..where((t) => t.cycleId.equals(cycleId) & t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .watch();
  }

  Future<List<Expense>> getExpensesForCycle(String cycleId) {
    return (select(expenses)
          ..where((t) => t.cycleId.equals(cycleId) & t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .get();
  }

  Stream<List<Expense>> watchAllExpenses() {
    return (select(expenses)
          ..where((t) => t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .watch();
  }

  Stream<double> watchTotalSpentForCycle(String cycleId) {
    final sumExp = expenses.amount.sum();
    final query = selectOnly(expenses)
      ..addColumns([sumExp])
      ..where(
        expenses.cycleId.equals(cycleId) & expenses.isDeleted.equals(false),
      );
    return query.watchSingle().map((row) => row.read(sumExp) ?? 0.0);
  }

  Future<double> getTotalSpentForCycle(String cycleId) async {
    final sumExp = expenses.amount.sum();
    final query = selectOnly(expenses)
      ..addColumns([sumExp])
      ..where(
        expenses.cycleId.equals(cycleId) & expenses.isDeleted.equals(false),
      );
    final row = await query.getSingle();
    return row.read(sumExp) ?? 0.0;
  }

  Future<Expense?> getById(String id) {
    return (select(expenses)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Expense>> getPendingExpenses() {
    return (select(expenses)..where((t) => t.syncStatus.isNotValue('synced')))
        .get();
  }

  Stream<int> watchPendingCount() {
    final countExp = expenses.id.count();
    final query = selectOnly(expenses)
      ..addColumns([countExp])
      ..where(expenses.syncStatus.isNotValue('synced'));
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  Future<void> upsertExpense(ExpensesCompanion entry) async {
    await into(expenses).insertOnConflictUpdate(entry);
  }

  Future<void> markSynced(String id, DateTime expectedUpdatedAt) async {
    await (update(expenses)
          ..where(
            (t) => t.id.equals(id) & t.updatedAt.equals(expectedUpdatedAt),
          ))
        .write(const ExpensesCompanion(syncStatus: Value('synced')));
  }
}
